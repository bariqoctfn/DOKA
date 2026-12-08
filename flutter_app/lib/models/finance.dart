import 'dart:convert';

class Wallet {
  final String id;
  final String name;
  final String type; // bank, ewallet, cash, other
  final int balance; // in rupiah
  final String colorKey; // for styling

  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.colorKey,
  });

  Wallet copyWith({String? name, String? type, int? balance, String? colorKey}) => Wallet(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        balance: balance ?? this.balance,
        colorKey: colorKey ?? this.colorKey,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'balance': balance,
        'colorKey': colorKey,
      };

  factory Wallet.fromJson(Map<String, dynamic> json) => Wallet(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        type: json['type'] as String? ?? 'other',
        balance: (json['balance'] as num?)?.toInt() ?? 0,
        colorKey: json['colorKey'] as String? ?? 'purple',
      );
}

class Txn {
  final String id;
  final String title;
  final int amount; // positive
  final String kind; // 'income' | 'expense'
  final String category;
  final String walletId;
  final DateTime date;
  final String? note;

  const Txn({
    required this.id,
    required this.title,
    required this.amount,
    required this.kind,
    required this.category,
    required this.walletId,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'kind': kind,
        'category': category,
        'walletId': walletId,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory Txn.fromJson(Map<String, dynamic> json) => Txn(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        kind: json['kind'] as String? ?? 'expense',
        category: json['category'] as String? ?? 'Lainnya',
        walletId: json['walletId'] as String? ?? '',
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        note: json['note'] as String?,
      );
}

class FinanceData {
  final List<Wallet> wallets;
  final List<Txn> txns;
  const FinanceData({this.wallets = const [], this.txns = const []});

  int get totalBalance => wallets.fold(0, (s, w) => s + w.balance);

  Map<String, dynamic> toJson() => {
        'wallets': wallets.map((w) => w.toJson()).toList(),
        'txns': txns.map((t) => t.toJson()).toList(),
      };

  factory FinanceData.fromJson(Map<String, dynamic> json) => FinanceData(
        wallets: (json['wallets'] as List<dynamic>? ?? [])
            .map((e) => Wallet.fromJson(e as Map<String, dynamic>))
            .toList(),
        txns: (json['txns'] as List<dynamic>? ?? [])
            .map((e) => Txn.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static FinanceData seeded() {
    return FinanceData(
      wallets: const [
        Wallet(id: 'w1', name: 'wondr by BNI', type: 'bank', balance: 0, colorKey: 'bni'),
        Wallet(id: 'w2', name: 'BCA', type: 'bank', balance: 0, colorKey: 'bca'),
        Wallet(id: 'w3', name: 'ShopeePay', type: 'ewallet', balance: 0, colorKey: 'shopee'),
        Wallet(id: 'w4', name: 'gopay', type: 'ewallet', balance: 0, colorKey: 'gopay'),
        Wallet(id: 'w5', name: 'BRImo', type: 'bank', balance: 0, colorKey: 'bri'),
        Wallet(id: 'w6', name: 'DANA', type: 'ewallet', balance: 0, colorKey: 'dana'),
        Wallet(id: 'w7', name: 'OVO', type: 'ewallet', balance: 0, colorKey: 'ovo'),
      ],
      txns: const [],
    );
  }

  String encode() => jsonEncode(toJson());
  static FinanceData decode(String raw) => FinanceData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
