import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _displayNameController = TextEditingController();

  bool _isSignUp = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final auth = Supabase.instance.client.auth;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (_isSignUp) {
        final res = await auth.signUp(
          email: email,
          password: password,
          data: {'display_name': _displayNameController.text.trim()},
        );
        if (!mounted) return;
        if (res.session == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('確認メールを送信しました。メール内のリンクを開いてからログインしてください。'),
              backgroundColor: AppColors.success,
            ),
          );
          setState(() => _isSignUp = false);
          return;
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }

      if (!mounted) return;
      final user = auth.currentUser;
      final isAdmin = user?.appMetadata['is_admin'] == true;
      context.go(isAdmin ? '/admin' : '/home');
    } on AuthException catch (e) {
      setState(() => _errorMessage = _localizeAuthError(e.message));
    } catch (e) {
      setState(() => _errorMessage = '通信エラーが発生しました。ネットワーク接続を確認してください。');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _localizeAuthError(String msg) {
    if (msg.contains('Invalid login credentials')) {
      return 'メールアドレスまたはパスワードが正しくありません。';
    }
    if (msg.contains('User already registered')) {
      return 'このメールアドレスは既に登録されています。ログインをお試しください。';
    }
    if (msg.contains('Password should be at least')) {
      return 'パスワードは6文字以上で入力してください。';
    }
    return '認証エラー: $msg';
  }

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.of(context).size.width < 400;

    return Scaffold(
      backgroundColor: AppColors.primaryNavy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isNarrow ? 16 : 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: EdgeInsets.all(isNarrow ? 20 : 28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(Icons.sports_basketball, size: isNarrow ? 44 : 52, color: AppColors.accentOrange),
                        const SizedBox(height: 12),
                        Text(
                          _isSignUp ? '新規アカウント登録' : 'チーム管理ログイン',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: isNarrow ? 20 : 22, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                        ),
                        const SizedBox(height: 6),
                        const Text('Court-Side Clarity', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        const SizedBox(height: 24),
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.danger),
                            ),
                            child: Text(_errorMessage!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (_isSignUp) ...[
                          TextFormField(
                            controller: _displayNameController,
                            decoration: const InputDecoration(labelText: '表示名（コートネーム・氏名）', prefixIcon: Icon(Icons.person_outline)),
                            validator: (v) => (_isSignUp && (v == null || v.trim().isEmpty)) ? '表示名を入力してください' : null,
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'メールアドレス', prefixIcon: Icon(Icons.email_outlined)),
                          validator: (v) => (v == null || v.trim().isEmpty || !v.contains('@')) ? '有効なメールアドレスを入力してください' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'パスワード（6文字以上）',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6) ? '6文字以上のパスワードを入力してください' : null,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _submit,
                          child: _isLoading
                              ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : Text(_isSignUp ? 'アカウントを作成して次へ' : 'ログイン'),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: _isLoading ? null : () => setState(() { _isSignUp = !_isSignUp; _errorMessage = null; }),
                          child: Text(
                            _isSignUp ? '既にアカウントをお持ちの方はこちら（ログイン）' : '初めての方はこちら（新規登録）',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.primaryNavy, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
