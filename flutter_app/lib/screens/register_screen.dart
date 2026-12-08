import 'package:flutter/material.dart';
import '../components/doka_components.dart';
import '../components/doka_text_field.dart';
import '../design/tokens.dart';
import '../i18n/strings.dart';
import '../state/app_controller.dart';

class RegisterScreen extends StatefulWidget {
  final AppController controller;
  const RegisterScreen({super.key, required this.controller});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _userCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    final err = await widget.controller.register(
      fullName: _nameCtrl.text,
      username: _userCtrl.text,
      email: _emailCtrl.text,
      password: _passCtrl.text,
    );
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
                  SizedBox(height: topPad * 0.25),
                  DAuthHeader(title: S.authWelcome, subtitle: S.authTagline),
                  SizedBox(height: topPad * 0.15),
                  DSheet(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DSegmentedTabs(
                          active: 'signup',
                          onChange: (v) {
                            if (v == 'signin') c.goToLogin();
                          },
                        ),
                        const SizedBox(height: 18),
                        Text(
                          S.registerTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.text, fontSize: DFontSize.title, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          S.loginSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.textMuted, fontSize: DFontSize.caption),
                        ),
                        const SizedBox(height: 16),
                        DTextField(
                          icon: Icons.person_outline,
                          placeholder: S.fieldFullName,
                          controller: _nameCtrl,
                          clearable: true,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 10),
                        DTextField(
                          icon: Icons.person_outline,
                          placeholder: S.fieldUser,
                          controller: _userCtrl,
                          clearable: true,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 10),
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
                          placeholder: S.fieldPasswordMin,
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
                            label: S.registerCta,
                            loading: c.loading,
                            onPressed: _submit,
                          ),
                        ),
                        const SizedBox(height: 14),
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

