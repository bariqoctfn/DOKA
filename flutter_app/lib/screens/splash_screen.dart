import 'package:flutter/material.dart';
import '../components/doka_components.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DScreen(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DLogo(),
            SizedBox(height: 24),
            DSpinner(),
          ],
        ),
      ),
    );
  }
}
