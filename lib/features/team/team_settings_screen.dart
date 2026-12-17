import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../main.dart';
import 'team_provider.dart';

class TeamMemberItem {
  final String userId;
  final String displayName;
  final String role; // 'coach' | 'assistant_coach' | 'manager' | 'player'
  final bool canCreateContent;
  final int? uniformNumber;

  const TeamMemberItem({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.canCreateContent,
    this.uniformNumber,
  });

  bool get isHeadCoach => role == 'coach';
  bool get isStaff =>
      role == 'coach' || role == 'assistant_coach' || role == 'manager';
  bool get isPlayer => role == 'player';

  String get shortBadgeLabel {
    switch (role) {
      case 'coach':
        return '監督';
      case 'assistant_coach':
        return 'コーチ';
      case 'manager':
        return 'マネ';
      case 'player':
      default:
        return uniformNumber != null ? '#$uniformNumber' : '--';
    }
  }

  String get roleDescription {
    switch (role) {
      case 'coach':
        return '監督';
      case 'assistant_coach':
        return 'コーチ';
      case 'manager':
        return 'マネージャー';
      case 'player':
      default:
        return 'プレイヤー';
    }
  }
}

final teamMembersListProvider = FutureProvider.family<List<TeamMemberItem>, String>((ref, teamId) async {
  final client = Supabase.instance.client;
  final res = await client
      .from('team_members')
      .select('user_id, role, can_create_content, uniform_number, profiles(display_name)')
      .eq('team_id', teamId)
      .order('joined_at', ascending: true);

  return (res as List).map((row) {
    final profile = row['profiles'] as Map<String, dynamic>?;
    return TeamMemberItem(
      userId: row['user_id'] as String,
      displayName: (profile?['display_name'] as String?) ?? '名称未設定メンバー',
      role: row['role'] as String,
      canCreateContent: (row['can_create_content'] as bool?) ?? false,
      uniformNumber: row['uniform_number'] as int?,
    );
  }).toList();
});

/// SCR-12: チーム設定・メンバー権限・招待コード発行画面
class TeamSettingsScreen extends ConsumerStatefulWidget {
  const TeamSettingsScreen({super.key});

  @override
  ConsumerState<TeamSettingsScreen> createState() => _TeamSettingsScreenState();
}

class _TeamSettingsScreenState extends ConsumerState<TeamSettingsScreen> {
  String? _activeInviteCode;
  DateTime? _inviteExpiresAt;
  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;
  bool _isGeneratingCode = false;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown(DateTime expiresAt) {
    _countdownTimer?.cancel();
    _inviteExpiresAt = expiresAt;
    _remaining = expiresAt.difference(DateTime.now());
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final diff = expiresAt.difference(DateTime.now());
      setState(() {
        if (diff.isNegative) {
          _remaining = Duration.zero;
          _activeInviteCode = null;
          _countdownTimer?.cancel();
        } else {
          _remaining = diff;
        }
      });
    });
  }

  Future<void> _openAccountEditDialog({
    required String teamId,
    required String currentDisplayName,
    required String currentEmail,
  }) async {
    final nameCtrl = TextEditingController(text: currentDisplayName);
    final emailCtrl = TextEditingController(text: currentEmail);
    final currentPassCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final passConfirmCtrl = TextEditingController();
    bool obscureCurrentPass = true;
    bool obscurePass = true;
    bool isSaving = false;
    String? errorMsg;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.manage_accounts, color: AppColors.primaryNavy),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'アカウント情報の編集',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: '閉じる',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 22),
                onPressed: isSaving ? null : () => Navigator.pop(ctx, false),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: '表示名 *',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    enabled: false,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'メールアドレス（変更不可）',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  const Divider(height: 24),
                  const Text(
                    'パスワード変更（変更する場合のみ入力）',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: currentPassCtrl,
                    obscureText: obscureCurrentPass,
                    decoration: InputDecoration(
                      labelText: '現在のパスワード（パスワード変更時は必須）',
                      prefixIcon: const Icon(Icons.lock_person_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(obscureCurrentPass ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setDialogState(() => obscureCurrentPass = !obscureCurrentPass),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    obscureText: obscurePass,
                    decoration: InputDecoration(
                      labelText: '新しいパスワード（6文字以上）',
                      prefixIcon: const Icon(Icons.vpn_key_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(obscurePass ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setDialogState(() => obscurePass = !obscurePass),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passConfirmCtrl,
                    obscureText: obscurePass,
                    decoration: const InputDecoration(
                      labelText: '新しいパスワード（確認用）',
                      prefixIcon: Icon(Icons.check_circle_outline),
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(errorMsg!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final newName = nameCtrl.text.trim();
                      final currentPass = currentPassCtrl.text;
                      final newPass = passCtrl.text;
                      final confirmPass = passConfirmCtrl.text;
                      final isChangingPassword = newPass.isNotEmpty || confirmPass.isNotEmpty;

                      if (newName.isEmpty) {
                        setDialogState(() => errorMsg = '表示名を入力してください。');
                        return;
                      }
                      if (isChangingPassword) {
                        if (currentPass.isEmpty) {
                          setDialogState(() => errorMsg = '現在のパスワードを入力してください。');
                          return;
                        }
                        if (newPass.length < 6) {
                          setDialogState(() => errorMsg = '新しいパスワードは6文字以上で入力してください。');
                          return;
                        }
                        if (newPass != confirmPass) {
                          setDialogState(() => errorMsg = '新しいパスワードと確認用パスワードが一致しません。');
                          return;
                        }
                        if (currentPass == newPass) {
                          setDialogState(() => errorMsg = '現在とは異なる新しいパスワードを設定してください。');
                          return;
                        }
                      }

                      setDialogState(() {
                        isSaving = true;
                        errorMsg = null;
                      });

                      try {
                        final client = Supabase.instance.client;
                        final uid = client.auth.currentUser!.id;

                        if (isChangingPassword) {
                          try {
                            await client.auth.signInWithPassword(
                              email: currentEmail,
                              password: currentPass,
                            );
                          } on AuthException {
                            setDialogState(() {
                              isSaving = false;
                              errorMsg = '現在のパスワードが正しくありません。';
                            });
                            return;
                          }
                        }

                        await client.from('profiles').update({'display_name': newName}).eq('id', uid);
                        await client.auth.updateUser(
                          UserAttributes(
                            data: {'display_name': newName},
                            password: isChangingPassword ? newPass : null,
                          ),
                        );

                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDialogState(() {
                          isSaving = false;
                          errorMsg = '更新に失敗しました: $e';
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('保存する'),
            ),
          ],
        ),
      ),
    );

    if (updated == true) {
      ref.invalidate(teamMembersListProvider(teamId));
      setState(() {});
      _showSnack('アカウント情報を更新しました');
    }
  }

  Future<void> _generateInviteCode(String teamId) async {
    setState(() => _isGeneratingCode = true);
    try {
      const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      final rand = Random.secure();
      final code = List.generate(8, (_) => chars[rand.nextInt(chars.length)]).join();
      final expiresAt = DateTime.now().toUtc().add(const Duration(minutes: 10));

      final nowUtc = DateTime.now().toUtc();
      // 既存の未使用・有効な招待コードを即時失効させ、最新コードのみ有効にする
      await Supabase.instance.client
          .from('team_invites')
          .update({'expires_at': nowUtc.subtract(const Duration(seconds: 1)).toIso8601String()})
          .eq('team_id', teamId)
          .gt('expires_at', nowUtc.toIso8601String());

      await Supabase.instance.client.from('team_invites').insert({
        'team_id': teamId,
        'invite_code': code,
        'expires_at': expiresAt.toIso8601String(),
        'created_by': Supabase.instance.client.auth.currentUser!.id,
      });

      if (!mounted) return;
      setState(() {
        _activeInviteCode = code;
      });
      _startCountdown(expiresAt.toLocal());
      _showSnack('10分間有効な招待コードを発行しました');
    } catch (e) {
      _showSnack('招待コードの発行に失敗しました: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isGeneratingCode = false);
    }
  }

  Future<void> _changeMemberRole(String teamId, TeamMemberItem member, String newRole) async {
    if (member.isHeadCoach || member.role == newRole) return;
    try {
      final bool isStaffRole = newRole == 'assistant_coach' || newRole == 'manager';
      await Supabase.instance.client
          .from('team_members')
          .update({
            'role': newRole,
            'can_create_content': isStaffRole ? true : false,
            if (isStaffRole) 'uniform_number': null,
          })
          .eq('team_id', teamId)
          .eq('user_id', member.userId);

      ref.invalidate(teamMembersListProvider(teamId));
      ref.invalidate(userTeamsProvider);
      final label = newRole == 'assistant_coach'
          ? 'コーチ'
          : (newRole == 'manager' ? 'マネージャー' : 'プレイヤー');
      _showSnack('${member.displayName} の役割を「$label」に変更しました');
    } catch (e) {
      _showSnack('役割の更新に失敗しました: $e', isError: true);
    }
  }

  Future<void> _toggleCreatePermission(String teamId, TeamMemberItem member, bool value) async {
    try {
      await Supabase.instance.client
          .from('team_members')
          .update({'can_create_content': value})
          .eq('team_id', teamId)
          .eq('user_id', member.userId);
      ref.invalidate(teamMembersListProvider(teamId));
      _showSnack('${member.displayName} の作成権限を${value ? "付与" : "解除"}しました');
    } catch (e) {
      _showSnack('権限の更新に失敗しました: $e', isError: true);
    }
  }

  /// 背番号設定（対象はプレイヤーのみ、設定権限者は監督・コーチのみ）
  Future<void> _editUniformNumber(String teamId, TeamMemberItem member) async {
    if (!member.isPlayer) return;
    final controller = TextEditingController(text: member.uniformNumber?.toString() ?? '');
    final result = await showDialog<int?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Expanded(
              child: Text(
                '${member.displayName} の背番号設定',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: '閉じる',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 22),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: '背番号（0〜99 / 空欄で解除）'),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              final raw = controller.text.trim();
              if (raw.isEmpty) {
                Navigator.pop(ctx, -1);
              } else {
                final numVal = int.tryParse(raw);
                if (numVal != null && numVal >= 0 && numVal <= 99) {
                  Navigator.pop(ctx, numVal);
                }
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (result == null) return;
    try {
      await Supabase.instance.client
          .from('team_members')
          .update({'uniform_number': result == -1 ? null : result})
          .eq('team_id', teamId)
          .eq('user_id', member.userId);
      ref.invalidate(teamMembersListProvider(teamId));
      ref.invalidate(userTeamsProvider);
      _showSnack('背番号を更新しました');
    } catch (e) {
      _showSnack('背番号の更新に失敗しました: $e', isError: true);
    }
  }

  /// スマホ幅用：メンバーの背番号・作成権限・役割・除名をまとめて操作するモーダル
  Future<void> _openMemberManageModal({
    required TeamMembership currentTeam,
    required TeamMemberItem member,
  }) async {
    String selectedRole = member.role;
    bool canCreate = member.canCreateContent;
    final uniformCtrl = TextEditingController(text: member.uniformNumber?.toString() ?? '');
    bool isSaving = false;
    String? errorMsg;

    final canEditRole = !member.isHeadCoach && currentTeam.canManageRoster;
    final canRemove = currentTeam.isHeadCoach && !member.isHeadCoach;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isPlayerRole = selectedRole == 'player';
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.manage_accounts, color: AppColors.primaryNavy),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: '閉じる',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 22),
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                ),
              ],
            ),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (canEditRole) ...[
                      const Text(
                        '役割設定',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                      ),
                      const SizedBox(height: 6),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const roleLabels = <String, String>{
                            'assistant_coach': 'コーチ（作成・管理）',
                            'manager': 'マネージャー（作成・支援）',
                            'player': 'プレイヤー（閲覧・投稿）',
                          };
                          final fieldWidth = constraints.maxWidth;
                          return PopupMenuButton<String>(
                            enabled: !isSaving,
                            initialValue: selectedRole,
                            position: PopupMenuPosition.under,
                            offset: const Offset(0, -1),
                            menuPadding: EdgeInsets.zero,
                            elevation: 3,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            constraints: BoxConstraints(
                              minWidth: fieldWidth,
                              maxWidth: fieldWidth,
                            ),
                            onSelected: (val) {
                              setDialogState(() {
                                selectedRole = val;
                                if (val != 'player') {
                                  canCreate = true;
                                }
                              });
                            },
                            itemBuilder: (context) => roleLabels.entries.map((entry) {
                              final isSelected = entry.key == selectedRole;
                              return PopupMenuItem<String>(
                                value: entry.key,
                                height: 42,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  entry.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color: isSelected ? AppColors.primaryNavy : AppColors.textDark,
                                  ),
                                ),
                              );
                            }).toList(),
                            child: Container(
                              width: fieldWidth,
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      roleLabels[selectedRole] ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13.5, color: AppColors.textDark),
                                    ),
                                  ),
                                  const Icon(Icons.arrow_drop_down, color: AppColors.textMuted),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (isPlayerRole && currentTeam.canManageRoster) ...[
                      const Text(
                        '背番号設定（0〜99）',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: uniformCtrl,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '空欄で背番号を解除',
                          prefixIcon: const Icon(Icons.tag, size: 18),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: AppColors.primaryNavy, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '作戦・練習の作成権限',
                                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '戦術・練習の作成が可能',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: canCreate,
                              activeThumbColor: const Color(0xFF4F46E5),
                              onChanged: isSaving
                                  ? null
                                  : (val) => setDialogState(() => canCreate = val),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(errorMsg!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
                    ],
                    if (canRemove) ...[
                      const Divider(height: 28),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: isSaving
                            ? null
                            : () async {
                                final removed = await _removeMember(currentTeam.teamId, member);
                                if (removed && ctx.mounted) {
                                  Navigator.pop(ctx);
                                }
                              },
                        icon: const Icon(Icons.person_remove_outlined, size: 18),
                        label: const Text('チームから除名する', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        int? parsedUniform;
                        if (isPlayerRole) {
                          final raw = uniformCtrl.text.trim();
                          if (raw.isNotEmpty) {
                            final numVal = int.tryParse(raw);
                            if (numVal == null || numVal < 0 || numVal > 99) {
                              setDialogState(() => errorMsg = '背番号は0〜99の数字で入力してください。');
                              return;
                            }
                            parsedUniform = numVal;
                          }
                        }

                        setDialogState(() {
                          isSaving = true;
                          errorMsg = null;
                        });

                        try {
                          final isStaffRole = selectedRole == 'assistant_coach' || selectedRole == 'manager';
                          await Supabase.instance.client
                              .from('team_members')
                              .update({
                                'role': selectedRole,
                                'can_create_content': isStaffRole ? true : canCreate,
                                'uniform_number': isPlayerRole ? parsedUniform : null,
                              })
                              .eq('team_id', currentTeam.teamId)
                              .eq('user_id', member.userId);

                          ref.invalidate(teamMembersListProvider(currentTeam.teamId));
                          ref.invalidate(userTeamsProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showSnack('${member.displayName} の設定を更新しました');
                        } catch (e) {
                          setDialogState(() {
                            isSaving = false;
                            errorMsg = '更新に失敗しました: $e';
                          });
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('保存する', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _renameTeam(String teamId, String currentName) async {
    final controller = TextEditingController(text: currentName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Expanded(
              child: Text('チーム名の変更', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            IconButton(
              tooltip: '閉じる',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 22),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: '新しいチーム名'),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            child: const Text('変更する'),
          ),
        ],
      ),
    );

    if (newName == null || newName == currentName) return;
    try {
      await Supabase.instance.client.from('teams').update({'name': newName}).eq('id', teamId);
      ref.invalidate(userTeamsProvider);
      _showSnack('チーム名を「$newName」に変更しました');
    } catch (e) {
      _showSnack('チーム名の変更に失敗しました: $e', isError: true);
    }
  }

  Future<bool> _removeMember(String teamId, TeamMemberItem member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Expanded(
              child: Text('メンバーの除名確認', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            IconButton(
              tooltip: '閉じる',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 22),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
        content: Text('${member.displayName} をチームから除名しますか？'),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('除名する'),
          ),
        ],
      ),
    );

    if (confirmed != true) return false;
    try {
      await Supabase.instance.client
          .from('team_members')
          .delete()
          .eq('team_id', teamId)
          .eq('user_id', member.userId);
      ref.invalidate(teamMembersListProvider(teamId));
      _showSnack('${member.displayName} を除名しました');
      return true;
    } catch (e) {
      _showSnack('除名処理に失敗しました: $e', isError: true);
      return false;
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? AppColors.danger : AppColors.success),
    );
  }

  Future<void> _deleteCurrentTeam(TeamMembership team) async {
    final confirmCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isMatch = confirmCtrl.text.trim() == team.teamName.trim();
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('チームの完全削除', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  tooltip: '閉じる',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 22),
                  onPressed: () => Navigator.pop(ctx, false),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '「${team.teamName}」を削除すると、登録された作戦板・練習メニュー・動画・試合記録・メンバー情報がすべて完全に削除され、元に戻せません。',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 14),
                Text(
                  '確認のため、チーム名「${team.teamName}」を入力してください：',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: confirmCtrl,
                  decoration: InputDecoration(
                    hintText: team.teamName,
                    isDense: true,
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                ),
                onPressed: isMatch ? () => Navigator.pop(ctx, true) : null,
                child: const Text('完全に削除する'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;

    try {
      final client = Supabase.instance.client;
      final db = ref.read(appDatabaseProvider);

      try {
        final files = await client.storage.from('team-videos').list(path: team.teamId);
        if (files.isNotEmpty) {
          final paths = files.map((f) => '${team.teamId}/${f.name}').toList();
          await client.storage.from('team-videos').remove(paths);
        }
      } catch (_) {}

      await client.from('teams').delete().eq('id', team.teamId);

      await (db.delete(db.localTactics)..where((t) => t.teamId.equals(team.teamId))).go();
      await (db.delete(db.localPracticeMenus)..where((t) => t.teamId.equals(team.teamId))).go();
      await (db.delete(db.localPracticeSchedules)..where((t) => t.teamId.equals(team.teamId))).go();
      await (db.delete(db.localVideos)..where((t) => t.teamId.equals(team.teamId))).go();
      await (db.delete(db.localGames)..where((t) => t.teamId.equals(team.teamId))).go();

      ref.read(selectedTeamIdProvider.notifier).state = null;
      final remaining = await ref.refresh(userTeamsProvider.future);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('チーム「${team.teamName}」を削除しました'), backgroundColor: AppColors.success),
      );

      if (remaining.isNotEmpty) {
        ref.read(selectedTeamIdProvider.notifier).state = remaining.first.teamId;
        context.go('/home');
      } else {
        context.go('/team-setup');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('チームの削除に失敗しました: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _leaveCurrentTeam(TeamMembership team) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Expanded(
              child: Text('チームからの脱退確認', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            IconButton(
              tooltip: '閉じる',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 22),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
        content: Text('「${team.teamName}」から脱退しますか？\n再参加するには監督からの新しい招待コードが必要になります。'),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('脱退する'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client
          .from('team_members')
          .delete()
          .eq('team_id', team.teamId)
          .eq('user_id', userId);

      ref.read(selectedTeamIdProvider.notifier).state = null;
      final remaining = await ref.refresh(userTeamsProvider.future);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('「${team.teamName}」から脱退しました'), backgroundColor: AppColors.success),
      );

      if (remaining.isNotEmpty) {
        ref.read(selectedTeamIdProvider.notifier).state = remaining.first.teamId;
        context.go('/home');
      } else {
        context.go('/team-setup');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('脱退処理に失敗しました: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTeam = ref.watch(currentTeamProvider);
    if (currentTeam == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final membersAsync = ref.watch(teamMembersListProvider(currentTeam.teamId));
    final currentUser = Supabase.instance.client.auth.currentUser;
    final currentUserId = currentUser?.id;
    final currentEmail = currentUser?.email ?? 'メールアドレス未設定';
    final isMobileWidth = MediaQuery.of(context).size.width < 600;

    final mm = _remaining.inMinutes.toString().padLeft(2, '0');
    final ss = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: const Text('チーム設定・メンバー管理'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isMobileWidth ? 12 : 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 0. ログイン中アカウント情報カード
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isMobileWidth ? 14 : 18),
                    child: membersAsync.when(
                      loading: () => Text('メール: $currentEmail', style: const TextStyle(fontSize: 14)),
                      error: (_, __) => Text('メール: $currentEmail', style: const TextStyle(fontSize: 14)),
                      data: (members) {
                        final me = members.where((m) => m.userId == currentUserId).firstOrNull;
                        final displayName = me?.displayName ?? (currentUser?.userMetadata?['display_name'] as String?) ?? '名称未設定';
                        final roleLabel = currentTeam.roleDisplayLabel;
                        final uniformLabel = currentTeam.uniformNumber != null ? '#${currentTeam.uniformNumber}' : '未設定';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.account_circle, color: AppColors.primaryNavy, size: 22),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    isMobileWidth ? 'アカウント情報' : 'ログイン中のアカウント情報',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  ),
                                  onPressed: () => _openAccountEditDialog(
                                    teamId: currentTeam.teamId,
                                    currentDisplayName: displayName,
                                    currentEmail: currentEmail,
                                  ),
                                  icon: const Icon(Icons.edit, size: 15),
                                  label: const Text(
                                    '編集',
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Row(
                              children: [
                                const SizedBox(width: 88, child: Text('表示名', style: TextStyle(fontSize: 13, color: AppColors.textMuted))),
                                Expanded(child: Text(displayName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const SizedBox(width: 88, child: Text('メール', style: TextStyle(fontSize: 13, color: AppColors.textMuted))),
                                Expanded(child: Text(currentEmail, style: const TextStyle(fontSize: 14))),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                SizedBox(
                                  width: 88,
                                  child: Text(
                                    currentTeam.isStaff ? '役割' : '役割 / 背番号',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    currentTeam.isStaff ? roleLabel : '$roleLabel  /  背番号: $uniformLabel',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 1. チーム基本情報カード
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isMobileWidth ? 14 : 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('チーム名', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                  const SizedBox(height: 4),
                                  Text(
                                    currentTeam.teamName,
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            if (currentTeam.isHeadCoach) ...[
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                onPressed: () => _renameTeam(currentTeam.teamId, currentTeam.teamName),
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text(
                                  '名前変更',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const Divider(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('クラウド動画ストレージ使用量', style: TextStyle(fontSize: 13.5)),
                            Text(
                              '${currentTeam.storageUsedMb.toStringAsFixed(1)} / 200.0 MB',
                              style: AppTheme.tabularNumber(
                                fontSize: 14.5,
                                color: currentTeam.storageUsedMb >= 160 ? AppColors.warning : AppColors.primaryNavy,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (currentTeam.storageUsedMb / 200.0).clamp(0.0, 1.0),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                          backgroundColor: AppColors.border,
                          color: currentTeam.storageUsedMb >= 180 ? AppColors.danger : AppColors.accentOrange,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. 監督専用：10分有効招待コード発行カード
                if (currentTeam.isHeadCoach) ...[
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(isMobileWidth ? 14 : 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.vpn_key, color: AppColors.accentOrange, size: 20),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isMobileWidth ? 'メンバー招待コード発行' : 'メンバー招待コード発行（監督専用）',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '発行から10分間のみ有効な8桁の参加コードを生成します。参加後は「プレイヤー」として登録され、監督・コーチが役割を変更できます。',
                            style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 14),
                          if (_activeInviteCode != null && _inviteExpiresAt != null)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.primaryNavy.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.primaryNavy),
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _activeInviteCode!,
                                        style: AppTheme.tabularNumber(
                                          fontSize: 22,
                                          color: AppColors.primaryNavy,
                                        ).copyWith(letterSpacing: 3),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '残り有効時間: $mm:$ss',
                                        style: AppTheme.tabularNumber(fontSize: 12.5, color: AppColors.danger),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        ),
                                        onPressed: _isGeneratingCode ? null : () => _generateInviteCode(currentTeam.teamId),
                                        icon: _isGeneratingCode
                                            ? const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2))
                                            : const Icon(Icons.refresh, size: 16),
                                        label: const Text('再発行', maxLines: 1, softWrap: false),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        ),
                                        onPressed: () {
                                          Clipboard.setData(ClipboardData(text: _activeInviteCode!));
                                          _showSnack('招待コードをクリップボードにコピーしました');
                                        },
                                        icon: const Icon(Icons.copy, size: 16),
                                        label: const Text('コピー', maxLines: 1, softWrap: false),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          else
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              ),
                              onPressed: _isGeneratingCode ? null : () => _generateInviteCode(currentTeam.teamId),
                              icon: const Icon(Icons.qr_code_2, size: 20),
                              label: _isGeneratingCode
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        isMobileWidth ? '招待コード発行（10分間有効）' : '招待コードを発行する（10分間有効）',
                                        maxLines: 1,
                                        softWrap: false,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 3. 所属メンバー一覧＆権限管理
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isMobileWidth ? 14 : 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isMobileWidth) ...[
                          const Text('所属メンバー一覧', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ('監督', '全権限', AppColors.accentOrange),
                              ('コーチ', '作成・メンバー管理', AppColors.secondaryBlue),
                              ('マネージャー', '作成・運営支援', AppColors.success),
                              ('プレイヤー', '閲覧・動画投稿', AppColors.textMuted),
                            ].map((item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 5),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: item.$3.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: item.$3.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      '${item.$1}：${item.$2}',
                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: item.$3),
                                    ),
                                  ),
                                )).toList(),
                          ),
                        ] else
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('所属メンバー一覧', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              ...[
                                ('監督', '全権限', AppColors.accentOrange),
                                ('コーチ', '作成・メンバー管理', AppColors.secondaryBlue),
                                ('マネージャー', '作成・運営支援', AppColors.success),
                                ('プレイヤー', '閲覧・動画投稿', AppColors.textMuted),
                              ].map((item) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: item.$3.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: item.$3.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      '${item.$1}: ${item.$2}',
                                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: item.$3),
                                    ),
                                  )),
                            ],
                          ),
                        const SizedBox(height: 12),
                        membersAsync.when(
                          loading: () => const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
                          error: (e, _) => Text('メンバー読み込みエラー: $e', style: const TextStyle(color: AppColors.danger)),
                          data: (members) {
                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: members.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final m = members[index];
                                final isMe = m.userId == currentUserId;
                                final canEditUniform = m.isPlayer && currentTeam.canManageRoster;
                                final canEditRole = !m.isHeadCoach && currentTeam.canManageRoster;
                                final canOpenManageModal = !m.isHeadCoach && (currentTeam.canManageRoster || currentTeam.isHeadCoach);

                                Color badgeColor = AppColors.primaryNavy;
                                if (m.isHeadCoach) {
                                  badgeColor = AppColors.accentOrange;
                                } else if (m.role == 'assistant_coach') {
                                  badgeColor = AppColors.secondaryBlue;
                                } else if (m.role == 'manager') {
                                  badgeColor = AppColors.success;
                                }

                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    children: [
                                      InkWell(
                                        onTap: (!isMobileWidth && canEditUniform)
                                            ? () => _editUniformNumber(currentTeam.teamId, m)
                                            : null,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          width: 48,
                                          height: 46,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: badgeColor,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            m.shortBadgeLabel,
                                            style: AppTheme.tabularNumber(fontSize: 13, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    m.displayName,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                                  ),
                                                ),
                                                if (isMe)
                                                  Container(
                                                    margin: const EdgeInsets.only(left: 6),
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.primaryNavy.withValues(alpha: 0.1),
                                                      borderRadius: BorderRadius.circular(4),
                                                      border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.3)),
                                                    ),
                                                    child: const Text(
                                                      '自分',
                                                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  m.roleDescription,
                                                  style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                                                ),
                                                if (m.isPlayer && m.canCreateContent)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFF4F46E5).withValues(alpha: 0.12),
                                                      borderRadius: BorderRadius.circular(4),
                                                      border: Border.all(color: const Color(0xFF4F46E5).withValues(alpha: 0.4)),
                                                    ),
                                                    child: const Text(
                                                      '作戦・練習作成可',
                                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),

                                      // スマホ幅：プレイヤー・コーチ・マネージャー共通でモーダル管理ボタンを表示
                                      if (isMobileWidth) ...[
                                        if (canOpenManageModal)
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              visualDensity: VisualDensity.compact,
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                              side: const BorderSide(color: AppColors.primaryNavy),
                                            ),
                                            onPressed: () => _openMemberManageModal(
                                              currentTeam: currentTeam,
                                              member: m,
                                            ),
                                            icon: const Icon(Icons.tune, size: 15, color: AppColors.primaryNavy),
                                            label: const Text(
                                              '管理',
                                              maxLines: 1,
                                              softWrap: false,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primaryNavy,
                                              ),
                                            ),
                                          ),
                                      ] else ...[
                                        // PC・タブレット幅：従来の行内操作UI
                                        if (canEditUniform)
                                          IconButton(
                                            tooltip: '背番号設定（監督・コーチ専用）',
                                            icon: const Icon(Icons.tag, color: AppColors.textMuted),
                                            onPressed: () => _editUniformNumber(currentTeam.teamId, m),
                                          ),
                                        if (currentTeam.canManageRoster && m.isPlayer)
                                          Column(
                                            children: [
                                              const Text('作成権限', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                                              Switch(
                                                value: m.canCreateContent,
                                                activeThumbColor: const Color(0xFF4F46E5),
                                                onChanged: (val) => _toggleCreatePermission(currentTeam.teamId, m, val),
                                              ),
                                            ],
                                          ),
                                        if (canEditRole) ...[
                                          const SizedBox(width: 6),
                                          Builder(
                                            builder: (context) {
                                              const pcRoleLabels = <String, String>{
                                                'assistant_coach': 'コーチ',
                                                'manager': 'マネージャー',
                                                'player': 'プレイヤー',
                                              };
                                              const double menuWidth = 128;
                                              return PopupMenuButton<String>(
                                                initialValue: m.role,
                                                position: PopupMenuPosition.under,
                                                offset: const Offset(0, -1),
                                                menuPadding: EdgeInsets.zero,
                                                elevation: 3,
                                                color: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(10),
                                                  side: const BorderSide(color: AppColors.border),
                                                ),
                                                constraints: const BoxConstraints(
                                                  minWidth: menuWidth,
                                                  maxWidth: menuWidth,
                                                ),
                                                onSelected: (val) => _changeMemberRole(currentTeam.teamId, m, val),
                                                itemBuilder: (context) => pcRoleLabels.entries.map((entry) {
                                                  final isSelected = entry.key == m.role;
                                                  return PopupMenuItem<String>(
                                                    value: entry.key,
                                                    height: 40,
                                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                                    child: Text(
                                                      entry.value,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                        color: isSelected ? AppColors.primaryNavy : AppColors.textDark,
                                                      ),
                                                    ),
                                                  );
                                                }).toList(),
                                                child: Container(
                                                  width: menuWidth,
                                                  height: 36,
                                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius: BorderRadius.circular(10),
                                                    border: Border.all(color: AppColors.border),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          pcRoleLabels[m.role] ?? '',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(
                                                            fontSize: 12.5,
                                                            color: AppColors.primaryNavy,
                                                            fontWeight: FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                      const Icon(Icons.arrow_drop_down, size: 18, color: AppColors.textMuted),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                        if (currentTeam.isHeadCoach && !m.isHeadCoach)
                                          IconButton(
                                            tooltip: '除名',
                                            icon: const Icon(Icons.person_remove_outlined, color: AppColors.danger),
                                            onPressed: () => _removeMember(currentTeam.teamId, m),
                                          ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  onPressed: () => context.push('/team-setup'),
                  icon: const Icon(Icons.add_circle_outline, size: 19),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isMobileWidth ? '別チーム作成・招待コードで参加' : '別のチームを作成・招待コードで追加参加する',
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
                          SizedBox(width: 6),
                          Text(
                            '危険な操作（Danger Zone）',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.danger),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        currentTeam.isHeadCoach
                            ? '監督権限でチームを削除すると、チーム内の全データ（作戦・練習・動画・試合記録）が完全に消去されます。'
                            : 'このチームから脱退し、自分の所属チーム一覧から解除します。',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                        ),
                        onPressed: () => currentTeam.isHeadCoach
                            ? _deleteCurrentTeam(currentTeam)
                            : _leaveCurrentTeam(currentTeam),
                        icon: Icon(currentTeam.isHeadCoach ? Icons.delete_forever : Icons.exit_to_app),
                        label: Text(
                          currentTeam.isHeadCoach ? 'このチームを削除する' : 'このチームから脱退する',
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
