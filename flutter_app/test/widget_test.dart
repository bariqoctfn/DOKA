import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/design/tokens.dart';
import 'package:flutter_app/state/auth_state.dart';

void main() {
  test('PIN hash verifies correctly', () {
    final h = hashPin('123456');
    expect(verifyPinHash('123456', h), isTrue);
    expect(verifyPinHash('000000', h), isFalse);
  });

  test('ScreenId maps to PinMode correctly', () {
    expect(pinModeOf(ScreenId.pinLogin), PinMode.login);
    expect(pinModeOf(ScreenId.pinSet), PinMode.create);
    expect(pinModeOf(ScreenId.pinConfirm), PinMode.confirm);
  });

  test('Design tokens are consistent', () {
    expect(DColor.bg.value, 0xFF4B3684);
    expect(DSize.minTouch >= 48, isTrue);
  });
}
