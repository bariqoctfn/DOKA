import 'package:flutter/material.dart';
import '../design/tokens.dart';

class DPinDots extends StatelessWidget {
  final int filled; // 0..6
  const DPinDots({super.key, required this.filled});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'PIN, ${filled.clamp(0, 6)} dari 6 digit terisi',
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(6, (i) {
          final isFilled = i < filled;
          return Container(
            width: DSize.dot,
            height: DSize.dot,
            margin: EdgeInsets.symmetric(horizontal: DSize.dotGap / 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled ? DColor.text : Colors.transparent,
              border: Border.all(color: DColor.text, width: 1.2),
            ),
          );
        }),
      ),
    );
  }
}

class DPinKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onBiometric;
  final bool biometricEnabled;
  const DPinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.onBiometric,
    required this.biometricEnabled,
  });

  @override
  Widget build(BuildContext context) {
    Widget key(String label, {VoidCallback? onTap, Widget? child, String? semantics, bool dim = false}) {
      return Semantics(
        button: true,
        label: semantics ?? label,
        enabled: onTap != null && !dim,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DSize.keyGapX / 2, vertical: DSize.keyGapY / 2),
          child: InkResponse(
            onTap: (onTap != null && !dim) ? onTap : null,
            radius: DSize.keyD / 2 + 4,
            child: Container(
              width: DSize.keyD,
              height: DSize.keyD,
              decoration: BoxDecoration(
                color: DColor.key.withOpacity(dim ? 0.35 : 1),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: child ??
                  Text(
                    label,
                    style: TextStyle(
                      color: DColor.text.withOpacity(dim ? 0.5 : 1),
                      fontSize: DFontSize.key,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
            ),
          ),
        ),
      );
    }

    Row row(List<Widget> children) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row([for (final n in ['1', '2', '3']) key(n, onTap: () => onDigit(n))]),
        row([for (final n in ['4', '5', '6']) key(n, onTap: () => onDigit(n))]),
        row([for (final n in ['7', '8', '9']) key(n, onTap: () => onDigit(n))]),
        row([
          key(
            'bio',
            semantics: 'Masuk dengan sidik jari',
            onTap: onBiometric,
            dim: !biometricEnabled,
            child: Icon(
              Icons.fingerprint,
              color: DColor.text.withOpacity(biometricEnabled ? 1 : 0.4),
              size: 28,
            ),
          ),
          key('0', onTap: () => onDigit('0')),
          key(
            'back',
            semantics: 'Hapus digit',
            onTap: onBackspace,
            child: const Icon(Icons.close, color: DColor.text, size: 24),
          ),
        ]),
      ],
    );
  }
}

class DPillActions extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  const DPillActions({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.onLeft,
    required this.onRight,
  });

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, VoidCallback onTap, {Color? color}) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DRadius.pill),
          child: Container(
            height: DSize.minTouch,
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: color ?? DColor.text,
                fontSize: DFontSize.caption,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 34, left: 24, right: 24),
      decoration: BoxDecoration(
        border: Border.all(color: DColor.sheet.withOpacity(0.9)),
        borderRadius: BorderRadius.circular(DRadius.pill),
        color: Colors.transparent,
      ),
      child: Row(
        children: [
          btn(leftLabel, onLeft),
          Container(width: 1, height: 24, color: DColor.sheet.withOpacity(0.9)),
          btn(rightLabel, onRight, color: DColor.dangerAccent),
        ],
      ),
    );
  }
}
