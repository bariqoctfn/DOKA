import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'secure_store.dart';

class User {
  final String fullName;
  final String username;
  final String email;
  const User({required this.fullName, required this.username, required this.email});

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : fullName;
  }

  Map<String, dynamic> toJson() => {'fullName': fullName, 'username': username, 'email': email};

  factory User.fromJson(Map<String, dynamic> json) => User(
        fullName: json['fullName'] as String? ?? '',
        username: json['username'] as String? ?? '',
        email: json['email'] as String? ?? '',
      );
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

abstract class AuthService {
  Future<User> register({required String fullName, required String username, required String email, required String password});
  Future<User> login(String identifier, String password);
  Future<void> requestPinReset(String email);
  Future<bool> verifyOtp(String email, String otp);
  Future<void> changePassword({required String email, required String oldPassword, required String newPassword});
  Future<void> resetPassword({required String email, required String newPassword});
  Future<void> deleteAccount(String email);
}

class MockAuthService implements AuthService {
  final SecureStore store;
  final String baseUrl;
  final Map<String, _Account> _accounts = {}; // local fallback cache
  final Map<String, String> _otps = {};
  bool _loaded = false;

  MockAuthService(this.store, {this.baseUrl = const String.fromEnvironment('DOKA_API_BASE', defaultValue: 'http://localhost:3000')});

  static const _accountsKey = 'doka_accounts';
  Uri _u(String path) => Uri.parse('$baseUrl$path');

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final raw = await store.get(_accountsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final item in list) {
          final acc = _Account.fromJson(item as Map<String, dynamic>);
          _accounts[acc.user.email.toLowerCase()] = acc;
        }
      } catch (_) {}
    }
    _loaded = true;
  }

  Future<void> _persist() async {
    final list = _accounts.values.map((a) => a.toJson()).toList();
    await store.set(_accountsKey, jsonEncode(list));
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  @override
  Future<User> register({required String fullName, required String username, required String email, required String password}) async {
    final res = await http
        .post(_u('/api/register'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({
          'fullName': fullName.trim(),
          'username': username.trim(),
          'email': email.trim(),
          'password': password,
        }))
        .timeout(const Duration(seconds: 8));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 201) {
      return User.fromJson(body['user'] as Map<String, dynamic>);
    }
    throw AuthException((body['message'] as String?) ?? 'Gagal mendaftar.');
  }

  @override
  Future<User> login(String identifier, String password) async {
    final res = await http
        .post(_u('/api/login'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'identifier': identifier.trim(), 'password': password}))
        .timeout(const Duration(seconds: 8));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200) {
      return User.fromJson(body['user'] as Map<String, dynamic>);
    }
    throw AuthException((body['message'] as String?) ?? 'Gagal masuk.');
  }

  @override
  Future<void> requestPinReset(String email) async {
    await _ensureLoaded();
    try {
      await http.post(_u('/api/pin-reset/request'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'email': email.trim()})).timeout(const Duration(seconds: 8));
    } catch (_) {
      final key = email.trim().toLowerCase();
      final otp = (1000 + Random().nextInt(9000)).toString();
      _otps[key] = otp;
      // ignore: avoid_print
      print('[DOKA MOCK] OTP for $key: $otp');
    }
  }

  @override
  Future<bool> verifyOtp(String email, String otp) async {
    try {
      final res = await http.post(_u('/api/pin-reset/verify'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'email': email.trim(), 'otp': otp.trim()})).timeout(const Duration(seconds: 8));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return body['ok'] == true;
    } catch (_) {
      final isNumeric = RegExp(r'^\d{4,6}$').hasMatch(otp.trim());
      return isNumeric;
    }
  }

  @override
  Future<void> changePassword({required String email, required String oldPassword, required String newPassword}) async {
    await _ensureLoaded();
    final key = email.trim().toLowerCase();
    // Try backend
    try {
      final res = await http
          .post(_u('/api/change-password'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({
            'email': email.trim(),
            'oldPassword': oldPassword,
            'newPassword': newPassword,
          }))
          .timeout(const Duration(seconds: 8));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && body['ok'] == true) {
        // also update local cache if present
        final acc = _accounts[key];
        if (acc != null) {
          final salt = '';
          _accounts[key] = _Account(user: acc.user, passwordHash: _hashPassword(newPassword, salt), salt: salt);
          await _persist();
        }
        return;
      }
      throw AuthException((body['message'] as String?) ?? 'Gagal mengubah password.');
    } on AuthException {
      rethrow;
    } catch (_) {
      // fallback local
      final acc = _accounts[key];
      if (acc == null) throw AuthException('Akun tidak ditemukan.');
      final oldHash = _hashPassword(oldPassword, acc.salt);
      if (oldHash != acc.passwordHash) throw AuthException('Password saat ini salah.');
      final salt = '';
      _accounts[key] = _Account(user: acc.user, passwordHash: _hashPassword(newPassword, salt), salt: salt);
      await _persist();
      return;
    }
  }

  @override
  Future<void> resetPassword({required String email, required String newPassword}) async {
    final res = await http
        .post(_u('/api/reset-password'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({
          'email': email.trim(),
          'newPassword': newPassword,
        }))
        .timeout(const Duration(seconds: 8));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw AuthException((body['message'] as String?) ?? 'Gagal mereset password.');
    }
  }

  @override
  Future<void> deleteAccount(String email) async {
    final res = await http
        .post(_u('/api/delete-account'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'email': email.trim()}))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw AuthException((body['message'] as String?) ?? 'Gagal menghapus akun.');
    }
  }
}

class _Account {
  final User user;
  final String passwordHash;
  final String salt;
  _Account({required this.user, required this.passwordHash, required this.salt});
  Map<String, dynamic> toJson() => {'user': user.toJson(), 'passwordHash': passwordHash, 'salt': salt};
  factory _Account.fromJson(Map<String, dynamic> json) => _Account(user: User.fromJson(json['user'] as Map<String, dynamic>), passwordHash: json['passwordHash'] as String? ?? '', salt: json['salt'] as String? ?? '');
}
