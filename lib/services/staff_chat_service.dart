import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class StaffChatService {
  StaffChatService({required this.authService, http.Client? client})
    : _client = client ?? http.Client();

  final AuthService authService;
  final http.Client _client;
  static const baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://127.0.0.1:8000');
  String? _session;
  bool _closed = false;

  static String newToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<Map<String, String>> _headers() async {
    final token = await authService.getToken();
    if (_closed || token == null || token.isEmpty || (_session != null && token != _session)) {
      throw const AuthException('Chat session ended.', statusCode: 401);
    }
    _session = token;
    return {'Authorization': 'Bearer $token', 'Accept': 'application/json', 'Content-Type': 'application/json'};
  }

  Future<http.Response> _request(String method, String path, {Map<String, dynamic>? body, Map<String, String>? query}) async {
    final headers = await _headers();
    final uri = Uri.parse('$baseUrl/api/v1/staff-chat/$path').replace(queryParameters: query);
    final request = http.Request(method, uri)..headers.addAll(headers);
    request.followRedirects = false;
    if (body != null) request.body = jsonEncode(body);
    final response = await http.Response.fromStream(await _client.send(request).timeout(const Duration(seconds: 12))).timeout(const Duration(seconds: 12));
    if (_closed || await authService.getToken() != _session) throw const AuthException('Chat session ended.', statusCode: 401);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException('Chat request failed (${response.statusCode}).', statusCode: response.statusCode);
    }
    return response;
  }

  Future<Map<String, dynamic>> _json(String method, String path, {Map<String, dynamic>? body, Map<String, String>? query}) async {
    final response = await _request(method, path, body: body, query: query);
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(response.bodyBytes)) as Map);
  }

  Future<Map<String, dynamic>> contacts() => _json('GET', 'contacts');
  Future<Map<String, dynamic>> messages(int peer, {int? before}) => _json('GET', '$peer/messages', query: before == null ? null : {'before': '$before'});
  Future<Map<String, dynamic>> send(int peer, String body, String token) => _json('POST', '$peer/messages', body: {'body': body, 'client_token': token});
  Future<Map<String, dynamic>> read(int peer, int first, int last) => _json('POST', '$peer/read', body: {'first_id': first, 'last_id': last});
  Future<Map<String, dynamic>> typing(int peer, bool value) => _json('POST', '$peer/typing', body: {'typing': value});
  Future<Map<String, dynamic>> clear(int peer) => _json('DELETE', '$peer/conversation');
  Future<Uint8List> avatar(int peer) async {
    final response = await _request('GET', '$peer/avatar');
    if (!const ['image/jpeg', 'image/png', 'image/webp'].contains(response.headers['content-type']?.split(';').first)) throw const AuthException('Photo unavailable.');
    return response.bodyBytes;
  }
  void close() { _closed = true; _session = null; _client.close(); }
}
