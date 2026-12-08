import 'package:flutter/material.dart';
import '../components/doka_components.dart';
import '../components/doka_text_field.dart';
import '../design/tokens.dart';
import '../i18n/strings.dart';
import '../state/app_controller.dart';

class LoginScreen extends StatefulWidget {
  final AppController controller;
  const LoginScreen({super.key, required this.controller});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    final err = await widget.controller.login(_userCtrl.text, _passCtrl.text);
    if (!mounted) return;
    if (err != null) setState(() => _error = err);
  }

  void _showForgotUser(BuildContext context) {
    final isEn = S.langCode == 'en';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEn ? 'Forgot email/username?' : 'Lupa email/user?'),
        content: Text(isEn
            ? 'Use the email or username you registered with. If you still can\'t remember, check your email inbox for DOKA registration messages or create a new account.'
            : 'Gunakan email atau username yang kamu daftarkan. Jika masih lupa, cek inbox email untuk pesan pendaftaran DOKA atau buat akun baru.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return DScreen(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final topPad = constraints.maxHeight * DSize.sheetTopRatio;
          return SingleChildScrollView(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                children: [
                  SizedBox(height: topPad * 0.35),
                  DAuthHeader(title: S.authWelcome, subtitle: S.authTagline),
                  SizedBox(height: topPad * 0.25),
                  DSheet(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DSegmentedTabs(
                          active: 'signin',
                          onChange: (v) {
                            if (v == 'signup') c.goToRegister();
                          },
                        ),
                        const SizedBox(height: 18),
                        Text(
                          S.loginTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.text, fontSize: DFontSize.title, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          S.loginSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.textMuted, fontSize: DFontSize.caption),
                        ),
                        const SizedBox(height: 18),
                        DTextField(
                          icon: Icons.person_outline,
                          placeholder: S.fieldUserOrEmail,
                          controller: _userCtrl,
                          clearable: true,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 10),
                        DTextField(
                          icon: Icons.lock_outline,
                          placeholder: S.fieldPassword,
                          controller: _passCtrl,
                          kind: DFieldKind.password,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 6),
                        DFormError(text: _error),
                        const SizedBox(height: 6),
                        AnimatedBuilder(
                          animation: c,
                          builder: (_, __) => DPrimaryButton(
                            label: S.loginCta,
                            loading: c.loading,
                            onPressed: _submit,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            InkWell(
                              onTap: () => c.goToForgotEmail(mode: 'password'),
                              child: Text(S.langCode == 'en' ? 'Forgot password?' : 'Lupa password?', style: const TextStyle(color: DColor.primaryBtn, fontSize: DFontSize.caption, fontWeight: FontWeight.w600)),
                            ),
                            const SizedBox(width: 16),
                            InkWell(
                              onTap: () => _showForgotUser(context),
                              child: Text(S.langCode == 'en' ? 'Forgot email/username?' : 'Lupa email/user?', style: const TextStyle(color: DColor.primaryBtn, fontSize: DFontSize.caption, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        DLinkRow(
                          lead: S.loginNoAccount,
                          linkLabel: S.loginCreateOne,
                          onPressed: c.goToRegister,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

