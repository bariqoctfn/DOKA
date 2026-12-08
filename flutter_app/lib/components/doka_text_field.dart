import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

enum DFieldKind { text, email, password, otp }

class DTextField extends StatefulWidget {
  final IconData icon;
  final String placeholder;
  final TextEditingController controller;
  final DFieldKind kind;
  final bool clearable;
  final bool invalid;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final String? semanticsLabel;

  const DTextField({
    super.key,
    required this.icon,
    required this.placeholder,
    required this.controller,
    this.kind = DFieldKind.text,
    this.clearable = false,
    this.invalid = false,
    this.textInputAction,
    this.onSubmitted,
    this.focusNode,
    this.semanticsLabel,
  });

  @override
  State<DTextField> createState() => _DTextFieldState();
}

class _DTextFieldState extends State<DTextField> {
  late FocusNode _focusNode;
  bool _obscure = true;
  bool _ownFocus = false;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _ownFocus = true;
    }
    _focusNode.addListener(() => setState(() {}));
    widget.controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    if (_ownFocus) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPassword = widget.kind == DFieldKind.password;
    final isOtp = widget.kind == DFieldKind.otp;
    final showClear = widget.clearable && widget.controller.text.isNotEmpty && !isPassword;
    final focused = _focusNode.hasFocus;

    return Container(
      height: DSize.fieldH,
      decoration: BoxDecoration(
        color: DColor.field,
        borderRadius: BorderRadius.circular(DRadius.field),
        border: Border.all(
          color: focused ? Colors.white : (widget.invalid ? DColor.dangerAccent : Colors.transparent),
          width: focused ? 2 : (widget.invalid ? 1 : 0),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Icon(widget.icon, color: DColor.text, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              obscureText: isPassword ? _obscure : false,
              obscuringCharacter: '●',
              keyboardType: isOtp
                  ? TextInputType.number
                  : (widget.kind == DFieldKind.email ? TextInputType.emailAddress : TextInputType.text),
              textInputAction: widget.textInputAction ?? TextInputAction.next,
              onSubmitted: widget.onSubmitted,
              autofillHints: _autofillHints(),
              inputFormatters: isOtp ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)] : null,
              style: const TextStyle(color: DColor.text, fontSize: DFontSize.body),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: widget.placeholder,
                hintStyle: const TextStyle(color: DColor.placeholder, fontSize: DFontSize.body),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          if (showClear)
            _IconBtn(
              icon: Icons.close,
              label: 'Hapus ${widget.placeholder}',
              onTap: () {
                widget.controller.clear();
                _focusNode.requestFocus();
              },
            ),
          if (isPassword)
            _IconBtn(
              icon: _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              label: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
              onTap: () => setState(() => _obscure = !_obscure),
            ),
        ],
      ),
    );
  }

  List<String>? _autofillHints() {
    switch (widget.kind) {
      case DFieldKind.email:
        return const [AutofillHints.email];
      case DFieldKind.password:
        return const [AutofillHints.password];
      case DFieldKind.otp:
        return const [AutofillHints.oneTimeCode];
      case DFieldKind.text:
        final p = widget.placeholder.toLowerCase();
        if (p.contains('user')) return const [AutofillHints.username];
        if (p.contains('name')) return const [AutofillHints.name];
        return null;
    }
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, color: DColor.text, size: 18),
        ),
      ),
    );
  }
}
