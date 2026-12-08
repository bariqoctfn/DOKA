import 'package:flutter/material.dart';
import '../components/doka_components.dart';
import '../design/tokens.dart';
import '../i18n/strings.dart';
import '../state/app_controller.dart';

class PinAskScreen extends StatelessWidget {
  final AppController controller;
  const PinAskScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return DScreen(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final topPad = constraints.maxHeight * DSize.sheetTopRatio;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                children: [
                  SizedBox(height: topPad * 0.35),
                  DAuthHeader(title: S.pinAskHeader, subtitle: S.pinAskSub),
                  SizedBox(height: topPad * 0.25),
                  DSheet(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          S.pinAskTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.text, fontSize: DFontSize.title, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          S.pinAskBody,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: DColor.textMuted, fontSize: DFontSize.body, height: 1.4),
                        ),
                        const SizedBox(height: 24),
                        DPrimaryButton(
                          label: S.pinAskEnable,
                          onPressed: () => controller.goToPinSet(origin: 'register'),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: InkWell(
                            onTap: controller.skipPin,
                            borderRadius: BorderRadius.circular(4),
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                              child: Text(
                                S.pinAskSkip,
                                style: TextStyle(
                                  color: DColor.text,
                                  fontSize: DFontSize.caption,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                  decorationColor: DColor.text,
                                ),
                              ),
                            ),
                          ),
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

