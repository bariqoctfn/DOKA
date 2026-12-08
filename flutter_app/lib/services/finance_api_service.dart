import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/finance.dart';

class FinanceApiService {
  final String baseUrl;
  String? csrfToken;
  String? userEmail;
  FinanceApiService({this.baseUrl = const String.fromEnvironment('DOKA_API_BASE', defaultValue: 'http://localhost:3000')});

  Uri _u(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: {...uri.queryParameters, ...query});
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (csrfToken != null && csrfToken!.isNotEmpty) 'X-CSRF-TOKEN': csrfToken!,
      };

  Map<String, dynamic> _withUser(Map<String, dynamic> body) {
    final email = userEmail?.trim();
    if (email != null && email.isNotEmpty) body['email'] = email;
    return body;
  }

  Future<FinanceData?> bootstrap() async {
    try {
      final email = userEmail?.trim();
      if (email == null || email.isEmpty) return null; // per-user backend requires identity
      final res = await http.get(_u('/api/bootstrap', {'email': email})).timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      csrfToken = body['csrf'] as String? ?? csrfToken;
      final data = body['data'] as Map<String, dynamic>?;
      if (data == null) return null;
      return FinanceData.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<Wallet?> saveWallet(Wallet wallet) async {
    try {
      final res = await http
          .post(_u('/dompet/simpan'), headers: _headers, body: jsonEncode(_withUser(wallet.toJson())))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      csrfToken = body['csrf'] as String? ?? csrfToken;
      if (body['ok'] != true) return null;
      return Wallet.fromJson(body['wallet'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> saveTxn(Txn txn) async {
    try {
      final res = await http
          .post(_u('/transaksi/simpan'), headers: _headers, body: jsonEncode(_withUser(txn.toJson())))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      csrfToken = body['csrf'] as String? ?? csrfToken;
      if (body['ok'] != true) return null;
      return {
        'txn': Txn.fromJson(body['txn'] as Map<String, dynamic>),
        'wallet': Wallet.fromJson(body['wallet'] as Map<String, dynamic>),
      };
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateTxn(Txn txn) async {
    try {
      final res = await http
          .post(_u('/transaksi/update'), headers: _headers, body: jsonEncode(_withUser(txn.toJson())))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      csrfToken = body['csrf'] as String? ?? csrfToken;
      if (body['ok'] != true) return null;
      return {
        'txn': Txn.fromJson(body['txn'] as Map<String, dynamic>),
        'wallet': Wallet.fromJson(body['wallet'] as Map<String, dynamic>),
      };
    } catch (_) {
      return null;
    }
  }

  Future<bool> deleteTxn(String id) async {
    try {
      final res = await http
          .post(_u('/transaksi/hapus'), headers: _headers, body: jsonEncode(_withUser({'id': id})))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return false;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      csrfToken = body['csrf'] as String? ?? csrfToken;
      return body['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchPlan() async {
    try {
      final email = userEmail?.trim();
      if (email == null || email.isEmpty) return null;
      final res = await http.get(_u('/api/plan', {'email': email})).timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['ok'] != true) return null;
      return (body['plan'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    } catch (_) {
      return null;
    }
  }

  Future<bool> savePlan({required int monthlyBudget, required bool notifEnabled, required Map<String, dynamic> savings, String? budgetStartDate}) async {
    try {
      final res = await http
          .post(_u('/api/plan/simpan'), headers: _headers, body: jsonEncode(_withUser({
            'monthlyBudget': monthlyBudget,
            'notifEnabled': notifEnabled,
            'budgetStartDate': budgetStartDate,
            'savings': savings,
          })))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return false;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return body['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<FinanceData?> resetData() async {
    try {
      final res = await http
          .post(_u('/api/reset-data'), headers: _headers, body: jsonEncode(_withUser({})))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['ok'] != true) return null;
      return FinanceData.fromJson((body['data'] as Map<String, dynamic>? ?? {}));
    } catch (_) {
      return null;
    }
  }

  Future<bool> deleteWallet(String id) async {
    try {
      final res = await http
          .post(_u('/dompet/hapus'), headers: _headers, body: jsonEncode(_withUser({'id': id})))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return false;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return body['ok'] == true;
    } catch (_) {
      return false;
    }
  }
}

