import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');

Future<int?> extractTotalFromReceipt(Uint8List bytes, String mimeType) async {
  if (geminiApiKey.isEmpty) {
    return null; // fallback aman: tanpa API key, user isi manual
  }
  final base64Data = base64Encode(bytes);
  final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$geminiApiKey');
  final body = {
    'contents': [
      {
        'parts': [
          {
            'text': 'Ekstrak total belanja dari struk ini. Jawab HANYA angka total akhir tanpa titik/koma/simbol. Jika tidak yakin, jawab 0.'
          },
          {
            'inline_data': {'mime_type': mimeType, 'data': base64Data}
          }
        ]
      }
    ]
  };
  final res = await http.post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 20));
  if (res.statusCode != 200) return null;
  final json = jsonDecode(res.body) as Map<String, dynamic>;
  final candidates = json['candidates'] as List<dynamic>?;
  if (candidates == null || candidates.isEmpty) return null;
  final content = (candidates.first as Map<String, dynamic>)['content'] as Map<String, dynamic>?;
  final parts = content?['parts'] as List<dynamic>?;
  if (parts == null || parts.isEmpty) return null;
  final text = ((parts.first as Map<String, dynamic>)['text'] ?? '').toString();
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  final value = int.tryParse(digits);
  if (value == null || value <= 0) return null;
  return value;
}
