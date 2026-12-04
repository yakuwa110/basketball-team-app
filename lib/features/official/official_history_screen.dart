import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import 'official_models.dart';

/// SCR-11: 試合スコア履歴・個人ボックススコア・公式風PDF/CSV出力画面
class OfficialHistoryScreen extends ConsumerStatefulWidget {
  const OfficialHistoryScreen({super.key});

  @override
  ConsumerState<OfficialHistoryScreen> createState() => _OfficialHistoryScreenState();
}

class _OfficialHistoryScreenState extends ConsumerState<OfficialHistoryScreen> {
  final Set<String> _syncingGameIds = {};
  bool _isSyncingAll = false;

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/official/setup');
    }
  }

  Future<void> _syncSingleGameToCloud(LocalGame game) async {
    if (_syncingGameIds.contains(game.id)) return;
    setState(() => _syncingGameIds.add(game.id));

    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) {
        throw Exception('ログインセッションが見つかりません。再ログインしてください。');
      }

      final payload = <String, dynamic>{
        'id': game.id,
        'team_id': game.teamId,
        'opponent_name': game.opponentName,
        'home_score': game.homeScore,
        'away_score': game.awayScore,
        'game_log_json': game.gameLogJson,
        'rule_config_json': game.ruleConfigJson,
        'played_at': game.playedAt.toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      try {
        await client.from('games').upsert(payload, onConflict: 'id');
      } on PostgrestException catch (e) {
        // rule_config_json カラムが未追加のスキーマ向けフォールバック
        if (e.code == '42703' || e.message.contains('rule_config_json')) {
          final fallbackPayload = Map<String, dynamic>.from(payload)..remove('rule_config_json');
          await client.from('games').upsert(fallbackPayload, onConflict: 'id');
        } else {
          rethrow;
        }
      }

      final db = ref.read(appDatabaseProvider);
      await (db.update(db.localGames)..where((g) => g.id.equals(game.id))).write(
        LocalGamesCompanion(
          isDirty: const drift.Value(false),
          updatedAt: drift.Value(DateTime.now().toUtc()),
        ),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('「vs ${game.opponentName}」をクラウドに保存しました'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('クラウド保存に失敗しました: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _syncingGameIds.remove(game.id));
      }
    }
  }

  Future<void> _syncAllDirtyGames(List<LocalGame> dirtyGames) async {
    if (_isSyncingAll || dirtyGames.isEmpty) return;
    setState(() => _isSyncingAll = true);

    int successCount = 0;
    String? lastError;

    for (final game in dirtyGames) {
      try {
        final client = Supabase.instance.client;
        final payload = <String, dynamic>{
          'id': game.id,
          'team_id': game.teamId,
          'opponent_name': game.opponentName,
          'home_score': game.homeScore,
          'away_score': game.awayScore,
          'game_log_json': game.gameLogJson,
          'rule_config_json': game.ruleConfigJson,
          'played_at': game.playedAt.toUtc().toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };

        try {
          await client.from('games').upsert(payload, onConflict: 'id');
        } on PostgrestException catch (e) {
          if (e.code == '42703' || e.message.contains('rule_config_json')) {
            final fallbackPayload = Map<String, dynamic>.from(payload)..remove('rule_config_json');
            await client.from('games').upsert(fallbackPayload, onConflict: 'id');
          } else {
            rethrow;
          }
        }

        final db = ref.read(appDatabaseProvider);
        await (db.update(db.localGames)..where((g) => g.id.equals(game.id))).write(
          LocalGamesCompanion(
            isDirty: const drift.Value(false),
            updatedAt: drift.Value(DateTime.now().toUtc()),
          ),
        );
        successCount++;
      } catch (e) {
        lastError = '$e';
      }
    }

    if (!mounted) return;
    setState(() => _isSyncingAll = false);

    if (lastError == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$successCount件の試合記録をクラウドに保存しました'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$successCount件保存しました（一部エラー: $lastError）'),
          backgroundColor: AppColors.warning,
        ),
      );
    }
  }

  Future<Uint8List> _buildOfficialStylePdf(LocalGame game, String teamName, ParsedGameLog log) async {
    final font = await PdfGoogleFonts.notoSansJPRegular();
    final fontBold = await PdfGoogleFonts.notoSansJPBold();

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: fontBold),
    );

    final dateStr = DateFormat('yyyy/MM/dd HH:mm').format(game.playedAt.toLocal());
    final rule = GameRuleConfig.fromJson(jsonDecode(game.ruleConfigJson) as Map<String, dynamic>);

    int totPts = 0, tot2M = 0, tot2A = 0, tot3M = 0, tot3A = 0, totFtM = 0, totFtA = 0;
    int totOreb = 0, totDreb = 0, totStl = 0, totTo = 0, totPf = 0;
    for (final p in log.playerStats) {
      totPts += p.points;
      tot2M += p.fg2Made;
      tot2A += p.fg2Attempted;
      tot3M += p.fg3Made;
      tot3A += p.fg3Attempted;
      totFtM += p.ftMade;
      totFtA += p.ftAttempted;
      totOreb += p.oreb;
      totDreb += p.dreb;
      totStl += p.stl;
      totTo += p.to;
      totPf += p.pf;
    }
    final totFgM = tot2M + tot3M;
    final totFgA = tot2A + tot3A;
    String pctStr(int m, int a) => a == 0 ? '-' : '${((m / a) * 100).toStringAsFixed(1)}%';

    final qHeaders = ['チーム名', ...List.generate(log.homeQuarterScores.length, (i) => i < rule.quarterCount ? '${i + 1}Q' : 'OT${i - rule.quarterCount + 1}'), '合計'];
    final homeQRow = [teamName, ...log.homeQuarterScores.map((e) => '$e'), '${game.homeScore}'];
    final awayQRow = [game.opponentName, ...log.awayQuarterScores.map((e) => '$e'), '${game.awayScore}'];

    final scoringEvents = log.playByPlay.where((e) => e.points > 0).toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1E3A5F'),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('CourtSide ゲームレポート（公式風スコアシート ＆ 個人ボックススコア）', style: pw.TextStyle(color: PdfColors.white, fontSize: 13, fontWeight: pw.FontWeight.bold)),
                pw.Text('日時: $dateStr  |  ルール: ${rule.ruleLabel}', style: const pw.TextStyle(color: PdfColors.white, fontSize: 9)),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('1. クォーター別スコア推移', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.TableHelper.fromTextArray(
                      headers: qHeaders,
                      data: [homeQRow, awayQRow],
                      headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                      headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#1E3A5F')),
                      cellStyle: const pw.TextStyle(fontSize: 8.5),
                      cellAlignment: pw.Alignment.center,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 14),
              pw.Expanded(
                flex: 2,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('2. チームファウル・タイムアウト', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.TableHelper.fromTextArray(
                      headers: ['チーム', 'クォーター別ファウル', 'TO使用数'],
                      data: [
                        [teamName, log.homeTeamFouls.join(' / '), '${log.homeTimeoutsUsed}'],
                        [game.opponentName, log.awayTeamFouls.join(' / '), '${log.awayTimeoutsUsed}'],
                      ],
                      headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                      headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#334155')),
                      cellStyle: const pw.TextStyle(fontSize: 8.5),
                      cellAlignment: pw.Alignment.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text('3. 個人スタッツ・ボックススコア（$teamName）', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.TableHelper.fromTextArray(
            headers: ['No.', '選手名', '先発', 'PTS', 'FG (M/A)', 'FG%', '2P (M/A)', '2P%', '3P (M/A)', '3P%', 'FT (M/A)', 'FT%', 'REB (O/D)', 'STL', 'TO', 'PF'],
            data: [
              ...log.playerStats.map((p) => [
                    '#${p.uniformNumber}',
                    p.playerName,
                    p.isStarter ? '○' : '',
                    '${p.points}',
                    '${p.fgMade}/${p.fgAttempted}',
                    pctStr(p.fgMade, p.fgAttempted),
                    '${p.fg2Made}/${p.fg2Attempted}',
                    pctStr(p.fg2Made, p.fg2Attempted),
                    '${p.fg3Made}/${p.fg3Attempted}',
                    pctStr(p.fg3Made, p.fg3Attempted),
                    '${p.ftMade}/${p.ftAttempted}',
                    pctStr(p.ftMade, p.ftAttempted),
                    '${p.totalRebounds} (${p.oreb}/${p.dreb})',
                    '${p.stl}',
                    '${p.to}',
                    '${p.pf}',
                  ]),
              [
                '計',
                'TEAM TOTAL',
                '',
                '$totPts',
                '$totFgM/$totFgA',
                pctStr(totFgM, totFgA),
                '$tot2M/$tot2A',
                pctStr(tot2M, tot2A),
                '$tot3M/$tot3A',
                pctStr(tot3M, tot3A),
                '$totFtM/$totFtA',
                pctStr(totFtM, totFtA),
                '${totOreb + totDreb} ($totOreb/$totDreb)',
                '$totStl',
                '$totTo',
                '$totPf',
              ],
            ],
            headerStyle: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#1E3A5F')),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            cellAlignment: pw.Alignment.center,
          ),
          if (scoringEvents.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('4. ランニングスコア推移（得点ログ）', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Wrap(
              spacing: 6,
              runSpacing: 4,
              children: scoringEvents.map((e) {
                final actor = e.team == 'home' ? '#${e.uniformNumber}' : '相手';
                return pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400),
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.Text(
                    '${e.quarter}Q $actor (+${e.points}) → ${e.homeScoreAfter}-${e.awayScoreAfter}',
                    style: const pw.TextStyle(fontSize: 7.5),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  Future<void> _exportCsv(BuildContext context, LocalGame game, String teamName, ParsedGameLog log) async {
    final rows = <List<dynamic>>[
      ['試合日時', DateFormat('yyyy/MM/dd HH:mm').format(game.playedAt.toLocal()), '対戦カード', '$teamName vs ${game.opponentName}', '最終スコア', '${game.homeScore}-${game.awayScore}'],
      [],
      ['背番号', '選手名', '先発', 'PTS', 'FGM', 'FGA', 'FG%', '2PM', '2PA', '2P%', '3PM', '3PA', '3P%', 'FTM', 'FTA', 'FT%', 'OREB', 'DREB', 'REB', 'STL', 'TO', 'PF'],
      ...log.playerStats.map((p) => [
            p.uniformNumber,
            p.playerName,
            p.isStarter ? '先発' : 'ベンチ',
            p.points,
            p.fgMade,
            p.fgAttempted,
            p.fgPct.toStringAsFixed(1),
            p.fg2Made,
            p.fg2Attempted,
            p.fg2Pct.toStringAsFixed(1),
            p.fg3Made,
            p.fg3Attempted,
            p.fg3Pct.toStringAsFixed(1),
            p.ftMade,
            p.ftAttempted,
            p.ftPct.toStringAsFixed(1),
            p.oreb,
            p.dreb,
            p.totalRebounds,
            p.stl,
            p.to,
            p.pf,
          ]),
    ];

    final csvStr = const ListToCsvConverter().convert(rows);
    final bytes = Uint8List.fromList(utf8.encode('\uFEFF$csvStr'));
    final fileName = 'CourtSide_Stats_${DateFormat('yyyyMMdd_HHmm').format(game.playedAt.toLocal())}.csv';

    await Share.shareXFiles([XFile.fromData(bytes, name: fileName, mimeType: 'text/csv')], text: '$teamName vs ${game.opponentName} スタッツCSV');
  }

  @override
  Widget build(BuildContext context) {
    final gamesAsync = ref.watch(teamGamesProvider);
    final currentTeam = ref.watch(currentTeamProvider);
    final teamName = currentTeam?.teamName ?? '自チーム';
    final canEdit = currentTeam?.hasCreatePermission ?? false;
    final dirtyGames = gamesAsync.valueOrNull?.where((g) => g.isDirty).toList() ?? const <LocalGame>[];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '戻る',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _navigateBack(context),
        ),
        title: const Text('試合スコア履歴・個人スタッツ'),
        actions: [
          if (dirtyGames.isNotEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: _isSyncingAll ? null : () => _syncAllDirtyGames(dirtyGames),
              icon: _isSyncingAll
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_upload, color: AppColors.accentOrange, size: 20),
              label: Text(
                _isSyncingAll ? '保存中...' : 'クラウド保存 (${dirtyGames.length})',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: gamesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Text('試合履歴の読み込みに失敗しました: $e', textAlign: TextAlign.center),
            ),
          ),
          data: (games) {
            if (games.isEmpty) {
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.scoreboard_outlined, size: 64, color: AppColors.textMuted),
                      const SizedBox(height: 12),
                      const Text('まだ保存された試合記録がありません', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      const Text(
                        'オフィシャル計測画面から試合を記録・保存するとここに表示されます。',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: () => _navigateBack(context),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('オフィシャル設定に戻る'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: games.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final game = games[index];
                    final log = ParsedGameLog.fromJsonString(game.gameLogJson);
                    final dateStr = DateFormat('yyyy/MM/dd HH:mm').format(game.playedAt.toLocal());
                    final isWin = game.homeScore > game.awayScore;
                    final isSyncingThis = _syncingGameIds.contains(game.id);

                    return Card(
                      child: ExpansionTile(
                        initiallyExpanded: index == 0,
                        leading: CircleAvatar(
                          backgroundColor: isWin ? AppColors.success : (game.homeScore == game.awayScore ? AppColors.secondaryBlue : AppColors.textMuted),
                          child: Text(isWin ? 'WIN' : (game.homeScore == game.awayScore ? 'TIE' : 'LOSE'), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$teamName  ${game.homeScore} - ${game.awayScore}  ${game.opponentName}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5),
                              ),
                            ),
                            if (game.isDirty)
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: isSyncingThis
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : IconButton(
                                        tooltip: 'タップしてクラウドに保存',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(4),
                                        icon: const Icon(Icons.cloud_upload_outlined, size: 20, color: AppColors.warning),
                                        onPressed: () => _syncSingleGameToCloud(game),
                                      ),
                              ),
                          ],
                        ),
                        subtitle: Text('$dateStr  |  出場 ${log.playerStats.length}名', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        trailing: canEdit
                            ? IconButton(
                                tooltip: '削除',
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                onPressed: () => deleteGameRecord(ref.read(appDatabaseProvider), game.id),
                              )
                            : null,
                        children: [
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    if (game.isDirty)
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.accentOrange,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: isSyncingThis ? null : () => _syncSingleGameToCloud(game),
                                        icon: isSyncingThis
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                              )
                                            : const Icon(Icons.cloud_upload, size: 18),
                                        label: Text(isSyncingThis ? 'クラウド保存中...' : 'クラウドに保存'),
                                      ),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryNavy, foregroundColor: Colors.white),
                                      onPressed: () async {
                                        await Printing.layoutPdf(
                                          onLayout: (_) => _buildOfficialStylePdf(game, teamName, log),
                                          name: 'CourtSide_ScoreReport_${DateFormat('yyyyMMdd').format(game.playedAt.toLocal())}.pdf',
                                        );
                                      },
                                      icon: const Icon(Icons.picture_as_pdf, size: 18),
                                      label: const Text('公式風スコアシート＆スタッツ PDF出力'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => _exportCsv(context, game, teamName, log),
                                      icon: const Icon(Icons.table_view, size: 18),
                                      label: const Text('個人スタッツ CSV出力'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: DataTable(
                                    columnSpacing: 14,
                                    headingRowColor: WidgetStateProperty.all(AppColors.surfaceLight),
                                    columns: const [
                                      DataColumn(label: Text('No.')),
                                      DataColumn(label: Text('選手名')),
                                      DataColumn(label: Text('PTS'), numeric: true),
                                      DataColumn(label: Text('FG (M/A)'), numeric: true),
                                      DataColumn(label: Text('FG%'), numeric: true),
                                      DataColumn(label: Text('2P (M/A)'), numeric: true),
                                      DataColumn(label: Text('2P%'), numeric: true),
                                      DataColumn(label: Text('3P (M/A)'), numeric: true),
                                      DataColumn(label: Text('3P%'), numeric: true),
                                      DataColumn(label: Text('FT (M/A)'), numeric: true),
                                      DataColumn(label: Text('REB (O/D)'), numeric: true),
                                      DataColumn(label: Text('STL'), numeric: true),
                                      DataColumn(label: Text('TO'), numeric: true),
                                      DataColumn(label: Text('PF'), numeric: true),
                                    ],
                                    rows: log.playerStats.map((p) {
                                      return DataRow(cells: [
                                        DataCell(Text('#${p.uniformNumber}', style: AppTheme.tabularNumber(fontSize: 12))),
                                        DataCell(Text(p.playerName, style: const TextStyle(fontWeight: FontWeight.bold))),
                                        DataCell(Text('${p.points}', style: AppTheme.tabularNumber(fontSize: 13, color: AppColors.primaryNavy))),
                                        DataCell(Text('${p.fgMade}/${p.fgAttempted}')),
                                        DataCell(Text('${p.fgPct.toStringAsFixed(0)}%')),
                                        DataCell(Text('${p.fg2Made}/${p.fg2Attempted}')),
                                        DataCell(Text('${p.fg2Pct.toStringAsFixed(0)}%')),
                                        DataCell(Text('${p.fg3Made}/${p.fg3Attempted}')),
                                        DataCell(Text('${p.fg3Pct.toStringAsFixed(0)}%')),
                                        DataCell(Text('${p.ftMade}/${p.ftAttempted}')),
                                        DataCell(Text('${p.totalRebounds} (${p.oreb}/${p.dreb})')),
                                        DataCell(Text('${p.stl}')),
                                        DataCell(Text('${p.to}')),
                                        DataCell(Text('${p.pf}')),
                                      ]);
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
