import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

// Di HP, alamat ini sampai ke laptop lewat: adb reverse tcp:8000 tcp:8000
const String apiBase = 'http://127.0.0.1:8000';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

ApiException _connectionError(Object e) => ApiException(
      'Tidak bisa terhubung ke server. Pastikan backend berjalan dan '
      '"adb reverse tcp:8000 tcp:8000" sudah dijalankan.\n($e)',
    );

String _detailFrom(String body, int status) {
  try {
    final data = jsonDecode(body);
    if (data is Map && data['detail'] != null) return data['detail'].toString();
  } catch (_) {}
  return 'Terjadi kesalahan ($status).';
}

/// Kirim file (multipart) dan terima JSON.
Future<Map<String, dynamic>> postFile(
  String path,
  Uint8List bytes,
  String filename,
  Map<String, String> fields,
) async {
  try {
    final request = http.MultipartRequest('POST', Uri.parse('$apiBase$path'));
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    request.fields.addAll(fields);
    final streamed = await request.send().timeout(const Duration(minutes: 3));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode != 200) {
      throw ApiException(_detailFrom(body, streamed.statusCode));
    }
    return jsonDecode(body) as Map<String, dynamic>;
  } on ApiException {
    rethrow;
  } catch (e) {
    throw _connectionError(e);
  }
}

/// Kirim JSON dan terima file (misalnya PDF) sebagai bytes.
Future<Uint8List> postJsonForBytes(
  String path,
  Map<String, dynamic> body,
) async {
  try {
    final response = await http
        .post(
          Uri.parse('$apiBase$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(minutes: 1));
    if (response.statusCode != 200) {
      throw ApiException(
        _detailFrom(utf8.decode(response.bodyBytes), response.statusCode),
      );
    }
    return response.bodyBytes;
  } on ApiException {
    rethrow;
  } catch (e) {
    throw _connectionError(e);
  }
}
