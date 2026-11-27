import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UploadDocument {
  const UploadDocument({
    required this.name,
    required this.size,
    required this.bytes,
  });

  final String name;
  final int size;
  final Uint8List bytes;
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiService {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
  static const _timeout = Duration(seconds: 15);

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authenticated) {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('token');
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }

    final request = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    try {
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic>
            ? decoded['pesan'] as String? ??
                  'Permintaan gagal (${response.statusCode})'
            : 'Permintaan gagal (${response.statusCode})';
        throw ApiException(message);
      }
      return decoded;
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa jaringan dan alamat API.',
      );
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on FormatException {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await _request(
      'POST',
      '/login',
      authenticated: false,
      body: {'email': email, 'password': password},
    ) as Map<String, dynamic>;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('token', response['token'] as String);
    await preferences.setString('role', response['role'] as String);
    await preferences.setString('nama', response['nama'] as String? ?? '');
    return response;
  }

  static Future<void> register(
    String nama,
    String email,
    String password,
  ) async {
    await _request(
      'POST',
      '/register',
      authenticated: false,
      body: {'nama': nama, 'email': email, 'password': password},
    );
  }

  static Future<void> kirimPendaftaranLengkap({
    required Map<String, String> data,
    required Map<String, UploadDocument> documents,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/pendaftaran'),
    );
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('token');
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields.addAll(data);
    for (final entry in documents.entries) {
      request.files.add(
        http.MultipartFile.fromBytes(
          entry.key,
          entry.value.bytes,
          filename: entry.value.name,
        ),
      );
    }

    try {
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic>
            ? decoded['pesan'] as String? ??
                  'Permintaan gagal (${response.statusCode})'
            : 'Permintaan gagal (${response.statusCode})';
        throw ApiException(message);
      }
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa jaringan dan alamat API.',
      );
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on FormatException {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }

  static Future<Uint8List> unduhBerkas(int id, String jenis) async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('token');
    final headers = <String, String>{};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/admin/pendaftaran/$id/berkas/$jenis'),
            headers: headers,
          )
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final decoded = jsonDecode(response.body);
        final message = decoded is Map<String, dynamic>
            ? decoded['pesan'] as String? ??
                  'Unduhan gagal (${response.statusCode})'
            : 'Unduhan gagal (${response.statusCode})';
        throw ApiException(message);
      }
      return response.bodyBytes;
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa jaringan dan alamat API.',
      );
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on FormatException {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }

  static Future<List<dynamic>> pendaftaranSaya() async {
    return await _request('GET', '/pendaftaran/saya') as List<dynamic>;
  }

  static Future<List<dynamic>> semuaPendaftaran() async {
    return await _request('GET', '/admin/pendaftaran') as List<dynamic>;
  }

  static Future<void> ubahStatus(int id, String status) async {
    await _request('PUT', '/admin/pendaftaran/$id', body: {'status': status});
  }

  static Future<void> logout() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('token');
    await preferences.remove('role');
    await preferences.remove('nama');
  }
}
