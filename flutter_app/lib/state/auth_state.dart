import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../services/auth_service.dart';

enum ScreenId {
  splash,
  login,
  register,
  pinAsk,
  pinSet,
  pinConfirm,
  pinLogin,
  forgotEmail,
  forgotOtp,
  resetPassword,
  home,
}

enum PinMode { login, create, confirm }

PinMode pinModeOf(ScreenId id) {
  switch (id) {
    case ScreenId.pinLogin:
      return PinMode.login;
    case ScreenId.pinSet:
      return PinMode.create;
    case ScreenId.pinConfirm:
      return PinMode.confirm;
    default:
      return PinMode.login;
  }
}

class PinState {
  final bool enabled;
  final String? hash;
  const PinState({this.enabled = false, this.hash});

  PinState copyWith({bool? enabled, String? hash, bool clearHash = false}) {
    return PinState(
      enabled: enabled ?? this.enabled,
      hash: clearHash ? null : (hash ?? this.hash),
    );
  }

  Map<String, dynamic> toJson() => {'enabled': enabled, 'hash': hash};
  factory PinState.fromJson(Map<String, dynamic> json) => PinState(
        enabled: json['enabled'] as bool? ?? false,
        hash: json['hash'] as String?,
      );
}

class AuthState {
  final User? user;
  final PinState pin;
  final String session; // 'loggedOut' | 'active'
  final String? pinDraft;
  final String? pinOrigin; // 'register' | 'home' | 'forgot'
  final String? message;

  const AuthState({
    this.user,
    this.pin = const PinState(),
    this.session = 'loggedOut',
    this.pinDraft,
    this.pinOrigin,
    this.message,
  });

  AuthState copyWith({
    User? user,
    bool clearUser = false,
    PinState? pin,
    String? session,
    String? pinDraft,
    bool clearPinDraft = false,
    String? pinOrigin,
    bool clearPinOrigin = false,
    String? message,
    bool clearMessage = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      pin: pin ?? this.pin,
      session: session ?? this.session,
      pinDraft: clearPinDraft ? null : (pinDraft ?? this.pinDraft),
      pinOrigin: clearPinOrigin ? null : (pinOrigin ?? this.pinOrigin),
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}

String hashPin(String pin) {
  // Prototype hash (spec notes PBKDF2/Argon2 for production).
  const salt = 'doka_pin_salt_v1';
  final bytes = utf8.encode('$salt:$pin');
  return sha256.convert(bytes).toString();
}

bool verifyPinHash(String pin, String? storedHash) {
  if (storedHash == null || storedHash.isEmpty) return false;
  return hashPin(pin) == storedHash;
}
