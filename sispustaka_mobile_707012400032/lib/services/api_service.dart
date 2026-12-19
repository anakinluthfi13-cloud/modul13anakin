import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/book.dart';
import '../models/loan.dart';
import '../models/upload_file.dart';
import '../models/user.dart';
import 'local_db.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  const ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client client;
  final LocalDb db;

  ApiService({http.Client? client, LocalDb? db})
    : client = client ?? http.Client(),
      db = db ?? LocalDb.instance;

  Future<String?> getToken() => db.getToken();
  Future<void> removeToken() => db.clearSession();

  Uri _url(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, String>> _headers({bool withToken = false}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (withToken) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const ApiException(
        'Tidak bisa terhubung ke server. Pastikan Laravel berjalan.',
        0,
      );
    }

    dynamic data;
    try {
      data = response.body.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      data = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    String message = 'Terjadi kesalahan (kode ${response.statusCode})';
    if (response.statusCode == 401) {
      message = 'Sesi login habis, silakan login ulang';
    } else if (response.statusCode == 409) {
      message = 'Email sudah terdaftar';
    } else if (data is Map && data['errors'] is Map) {
      final errors = data['errors'] as Map;
      message = errors.values
          .map((value) => value is List ? value.first : value)
          .join('\n');
    } else if (data is Map && data['message'] != null) {
      message = data['message'].toString();
    }
    throw ApiException(message, response.statusCode);
  }

  Future<void> register(String name, String email, String password) async {
    await _send(
      () => client.post(
        _url('/auth/register'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      ),
    );
  }

  Future<User> login(String email, String password) async {
    final data = await _send(
      () => client.post(
        _url('/auth/login'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );
    final userData = data['user'] ?? data;
    final user = User.fromJson(
      Map<String, dynamic>.from(
        userData is Map ? userData : <String, dynamic>{},
      ),
    );
    await db.saveSession(
      (data['access_token'] ?? data['token']).toString(),
      user,
    );
    return user;
  }

  Future<User> getMe() async {
    final data = await _send(
      () async => client.get(
        _url('/auth/me'),
        headers: await _headers(withToken: true),
      ),
    );
    return User.fromJson(Map<String, dynamic>.from(data is Map ? data : {}));
  }

  Future<void> logout() async {
    try {
      await _send(
        () async => client.post(
          _url('/auth/logout'),
          headers: await _headers(withToken: true),
        ),
      );
    } finally {
      await removeToken();
    }
  }

  Future<List<Book>> getBooks() async {
    final data = await _send(
      () async => client.get(_url('/books'), headers: await _headers()),
    );
    final list = data is Map && data['data'] is List
        ? data['data'] as List
        : data as List;
    return list
        .map((item) => Book.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Book> getBook(int id) async {
    final data = await _send(
      () async => client.get(_url('/books/$id'), headers: await _headers()),
    );
    final item = data is Map && data['data'] is Map ? data['data'] : data;
    return Book.fromJson(Map<String, dynamic>.from(item as Map));
  }

  Future<http.Response> _sendMultipart(
    String path,
    Map<String, String> fields,
    UploadFile? cover,
  ) async {
    final request = http.MultipartRequest('POST', _url(path));
    request.headers.addAll(await _headers(withToken: true));
    request.fields.addAll(fields);
    if (cover != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'cover',
          cover.bytes,
          filename: cover.name,
        ),
      );
    }
    final streamed = await client.send(request);
    return http.Response.fromStream(streamed);
  }

  Future<Book> createBook(
    String judul,
    String penulis,
    String penerbit,
    int tahunTerbit,
    int stok, {
    UploadFile? cover,
  }) async {
    final data = await _send(
      () => _sendMultipart('/books', {
        'judul': judul,
        'penulis': penulis,
        'penerbit': penerbit,
        'tahun_terbit': tahunTerbit.toString(),
        'stok': stok.toString(),
      }, cover),
    );
    final item = data is Map && data['data'] is Map ? data['data'] : data;
    return Book.fromJson(Map<String, dynamic>.from(item as Map));
  }

  Future<Book> updateBook(
    int id,
    String judul,
    String penulis,
    String penerbit,
    int tahunTerbit,
    int stok, {
    UploadFile? cover,
  }) async {
    final data = await _send(
      () => _sendMultipart('/books/$id', {
        '_method': 'PATCH',
        'judul': judul,
        'penulis': penulis,
        'penerbit': penerbit,
        'tahun_terbit': tahunTerbit.toString(),
        'stok': stok.toString(),
      }, cover),
    );
    final item = data is Map && data['data'] is Map ? data['data'] : data;
    return Book.fromJson(Map<String, dynamic>.from(item as Map));
  }

  Future<void> deleteBook(int id) async {
    await _send(
      () async => client.delete(
        _url('/books/$id'),
        headers: await _headers(withToken: true),
      ),
    );
  }

  Future<List<Loan>> getLoans() async {
    final data = await _send(
      () async =>
          client.get(_url('/loans'), headers: await _headers(withToken: true)),
    );
    final list = data is Map && data['data'] is List
        ? data['data'] as List
        : data as List;
    return list
        .map((item) => Loan.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Loan> borrowBook(int bookId) async {
    final token = await getToken();
    final data = await _send(
      () async => client.post(
        _url('/loans'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'book_id': bookId}),
      ),
    );
    final item = data is Map && data['data'] is Map ? data['data'] : data;
    return Loan.fromJson(Map<String, dynamic>.from(item as Map));
  }

  Future<Loan> returnLoan(int id) async {
    final token = await getToken();
    final data = await _send(
      () async => client.patch(
        _url('/loans/$id/return'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ),
    );
    final item = data is Map && data['data'] is Map ? data['data'] : data;
    return Loan.fromJson(Map<String, dynamic>.from(item as Map));
  }

  Future<void> deleteLoan(int id) async {
    await _send(
      () async => client.delete(
        _url('/loans/$id'),
        headers: await _headers(withToken: true),
      ),
    );
  }
}
