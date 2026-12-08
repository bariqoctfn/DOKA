import 'package:flutter/material.dart';
import '../components/doka_components.dart';
import '../components/doka_text_field.dart';
import '../design/tokens.dart';
import '../i18n/strings.dart';
import '../state/app_controller.dart';

class ResetPasswordScreen extends StatefulWidget {
  final AppController controller;
  const ResetPasswordScreen({super.key, required this.controller});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    final err = await widget.controller.submitResetPassword(_passCtrl.text, _confirmCtrl.text);
    if (!mounted) return;
    if (err != null) setState(() => _error = err);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isEn = S.langCode == 'en';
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
                  DAuthHeader(title: isEn ? 'Reset Password' : 'Reset Password', subtitle: isEn ? 'Create a new password for your account' : 'Buat password baru untuk akun kamu'),
                  SizedBox(height: topPad * 0.25),
                  DSheet(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(isEn ? 'New Password' : 'Password Baru', textAlign: TextAlign.center, style: TextStyle(color: DColor.text, fontSize: DFontSize.title, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 18),
                        DTextField(icon: Icons.lock_outline, placeholder: isEn ? 'New password' : 'Password baru', controller: _passCtrl, kind: DFieldKind.password, textInputAction: TextInputAction.next),
                        const SizedBox(height: 10),
                        DTextField(icon: Icons.lock_outline, placeholder: isEn ? 'Confirm password' : 'Konfirmasi password', controller: _confirmCtrl, kind: DFieldKind.password, textInputAction: TextInputAction.done, onSubmitted: (_) => _submit()),
                        const SizedBox(height: 6),
                        DFormError(text: _error),
                        const SizedBox(height: 6),
                        AnimatedBuilder(animation: c, builder: (_, __) => DPrimaryButton(label: isEn ? 'Save Password' : 'Simpan Password', loading: c.loading, onPressed: _submit)),
                        const SizedBox(height: 14),
                        Center(child: InkWell(onTap: c.goToLogin, child: Text(S.langCode == 'en' ? 'Back to login' : 'Kembali ke login', style: const TextStyle(color: DColor.primaryBtn, fontSize: DFontSize.caption, fontWeight: FontWeight.w600)))),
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
