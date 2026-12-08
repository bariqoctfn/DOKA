import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design/tokens.dart';

// -------------------- Screen --------------------
class DScreen extends StatelessWidget {
  final Widget child;
  final bool scroll;
  final EdgeInsets? padding;
  const DScreen({super.key, required this.child, this.scroll = false, this.padding});

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: DColor.bg,
        body: SafeArea(
          child: scroll ? SingleChildScrollView(child: content) : content,
        ),
      ),
    );
  }
}

// -------------------- Logo --------------------
class DLogo extends StatelessWidget {
  final double size;
  const DLogo({super.key, this.size = 46});

  @override
  Widget build(BuildContext context) {
    // Use provided app logo asset.
    return Image.asset(
      'assets/logos/logo aplikasi.png',
      height: size * 1.6,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) {
        final textStyle = TextStyle(
          fontFamily: DFont.logoFamily,
          fontSize: size,
          fontWeight: FontWeight.w800,
          color: DColor.text,
          letterSpacing: 2,
          height: 1,
        );
        return Text('DOKA', style: textStyle);
      },
    );
  }
}

// -------------------- Spinner --------------------
class DSpinner extends StatefulWidget {
  final double size;
  const DSpinner({super.key, this.size = DSize.spinner});

  @override
  State<DSpinner> createState() => _DSpinnerState();
}

class _DSpinnerState extends State<DSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: DMotion.spinnerMs))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) {
      // slow/static indicator for reduced motion
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(DColor.text.withOpacity(0.9)),
        ),
      );
    }
    return RotationTransition(
      turns: _c,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(painter: _SpinnerPainter()),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [Colors.white.withOpacity(0.0), Colors.white.withOpacity(0.9)],
      ).createShader(rect);
    canvas.drawArc(rect.deflate(2), 0, 5.2, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// -------------------- Auth Header --------------------
class DAuthHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  const DAuthHeader({super.key, this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const DLogo(),
        const SizedBox(height: 18),
        Text(
          title ?? 'Welcome',
          style: const TextStyle(
            color: DColor.text,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          subtitle ?? 'Sign in to manage your money',
          style: const TextStyle(
            color: DColor.textMuted,
            fontSize: DFontSize.caption,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// -------------------- Sheet --------------------
class DSheet extends StatelessWidget {
  final Widget child;
  const DSheet({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: DColor.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(DRadius.sheet)),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: DSize.sheetPaddingV,
        horizontal: DSize.sheetPaddingH,
      ),
      child: child,
    );
  }
}

// -------------------- Segmented Tabs --------------------
class DSegmentedTabs extends StatelessWidget {
  final String active; // 'signin' | 'signup'
  final ValueChanged<String> onChange;
  const DSegmentedTabs({super.key, required this.active, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: DSize.tabsW,
        height: DSize.tabH,
        decoration: BoxDecoration(
          color: DColor.tabTrack,
          borderRadius: BorderRadius.circular(DRadius.tabTrack),
        ),
        padding: const EdgeInsets.all(2),
        child: Row(
          children: [
            _tab(context, label: 'Sign in', value: 'signin'),
            _tab(context, label: 'Create Account', value: 'signup'),
          ],
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, {required String label, required String value}) {
    final isActive = active == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(DRadius.tabTrack),
          onTap: () => onChange(value),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isActive ? DColor.tabActive : Colors.transparent,
              borderRadius: BorderRadius.circular(DRadius.tabTrack),
              border: isActive ? Border.all(color: DColor.tabActiveRing, width: 1) : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: DColor.text,
                fontSize: 9,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------- Primary Button --------------------
class DPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  const DPrimaryButton({super.key, required this.label, this.onPressed, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    return Center(
      child: SizedBox(
        width: DSize.buttonW,
        height: DSize.buttonH,
        child: ElevatedButton(
          onPressed: disabled ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: DColor.primaryBtn,
            disabledBackgroundColor: DColor.primaryBtn.withOpacity(0.7),
            foregroundColor: DColor.text,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DRadius.button),
            ),
            elevation: 0,
            padding: EdgeInsets.zero,
          ),
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(
                  label,
                  style: const TextStyle(fontSize: DFontSize.body, fontWeight: FontWeight.w700),
                ),
        ),
      ),
    );
  }
}

// -------------------- Link Row --------------------
class DLinkRow extends StatelessWidget {
  final String lead;
  final String linkLabel;
  final VoidCallback onPressed;
  const DLinkRow({super.key, required this.lead, required this.linkLabel, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '$lead ',
          style: const TextStyle(color: DColor.text, fontSize: DFontSize.caption, fontWeight: FontWeight.w700),
        ),
        InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Text(
              linkLabel,
              style: const TextStyle(
                color: DColor.text,
                fontSize: DFontSize.caption,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: DColor.text,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// -------------------- Form Error --------------------
class DFormError extends StatelessWidget {
  final String? text;
  const DFormError({super.key, this.text});

  @override
  Widget build(BuildContext context) {
    final hasText = text != null && text!.trim().isNotEmpty;
    return Container(
      constraints: const BoxConstraints(minHeight: 18),
      padding: const EdgeInsets.symmetric(vertical: 2),
      alignment: Alignment.center,
      child: Text(
        hasText ? text! : '',
        style: const TextStyle(color: DColor.danger, fontSize: DFontSize.caption, fontWeight: FontWeight.w600),
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

