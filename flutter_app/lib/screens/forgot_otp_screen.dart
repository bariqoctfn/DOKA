import 'package:flutter/material.dart';
import '../components/doka_components.dart';
import '../components/doka_text_field.dart';
import '../design/tokens.dart';
import '../i18n/strings.dart';
import '../state/app_controller.dart';

class ForgotOtpScreen extends StatefulWidget {
  final AppController controller;
  const ForgotOtpScreen({super.key, required this.controller});

  @override
  State<ForgotOtpScreen> createState() => _ForgotOtpScreenState();
}

class _ForgotOtpScreenState extends State<ForgotOtpScreen> {
  late final TextEditingController _emailCtrl;
  final _otpCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.controller.resetEmail ?? '');
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    final err = await widget.controller.verifyOtp(_emailCtrl.text, _otpCtrl.text);
    if (!mounted) return;
    if (err != null) setState(() => _error = err);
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
                        const SizedBox(height: 8),
                        Text(
                          S.otpTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.text, fontSize: DFontSize.title, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          S.otpSub,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.textMuted, fontSize: DFontSize.caption),
                        ),
                        const SizedBox(height: 20),
                        DTextField(
                          icon: Icons.mail_outline,
                          placeholder: S.fieldEmail,
                          controller: _emailCtrl,
                          kind: DFieldKind.email,
                          clearable: true,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 10),
                        DTextField(
                          icon: Icons.lock_outline,
                          placeholder: S.fieldOtp,
                          controller: _otpCtrl,
                          kind: DFieldKind.otp,
                          clearable: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 6),
                        DFormError(text: _error),
                        const SizedBox(height: 10),
                        AnimatedBuilder(
                          animation: c,
                          builder: (_, __) => DPrimaryButton(
                            label: S.commonNext,
                            loading: c.loading,
                            onPressed: _submit,
                          ),
                        ),
                        const SizedBox(height: 16),
                        DLinkRow(
                          lead: S.registerHaveAccount,
                          linkLabel: S.registerSignIn,
                          onPressed: c.goToLogin,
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

