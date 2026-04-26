import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book.dart';

class ApiService {
  // Gunakan 10.0.2.2 untuk Android Emulator default
  // Gunakan localhost jika Anda menjalankan di Web atau Desktop
  static String get baseUrl {
    String url;
    if (kIsWeb) {
      url = 'http://localhost:5000/api';
    } else if (Platform.isAndroid) {
      // Gunakan 10.0.2.2 untuk Emulator, atau IP Laptop (misal: 172.10.10.202) untuk HP Fisik
      url = 'http://172.10.10.202:5000/api'; 
    } else {
      url = 'http://localhost:5000/api';
    }
    if (kDebugMode) {
      print('ApiService: Menggunakan baseUrl $url');
    }
    return url;
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  Future<Map<String, dynamic>> login(String identifier, String password) async {
    try {
      if (kDebugMode) print('ApiService: Mencoba login ke $baseUrl/auth/login');
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': identifier, 'password': password}),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        await saveToken(data['accessToken']);
        return data;
      } else {
        throw Exception(data['message'] ?? 'Login failed');
      }
    } on SocketException {
      throw Exception('Tidak dapat terhubung ke server. Pastikan backend berjalan dan IP benar.');
    } on http.ClientException {
       throw Exception('Kesalahan koneksi HTTP. Periksa jaringan Anda.');
    } catch (e) {
      if (kDebugMode) print('ApiService Error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> register(String username, String email, String password) async {
    try {
      if (kDebugMode) print('ApiService: Mencoba register ke $baseUrl/auth/register');
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);
      if (response.statusCode == 201 || response.statusCode == 200) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Registration failed');
      }
    } on SocketException {
      throw Exception('Tidak dapat terhubung ke server. Pastikan backend berjalan dan IP benar.');
    } catch (e) {
      if (kDebugMode) print('ApiService Error: $e');
      rethrow;
    }
  }

  Future<List<Book>> getBooks() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/books'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      Iterable list = jsonDecode(response.body);
      return list.map((model) => Book.fromJson(model)).toList();
    } else {
      throw Exception('Failed to load books');
    }
  }

  Future<void> createBook(Book book) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/books'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(book.toJson()),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Failed to create book');
    }
  }

  Future<void> updateBook(int id, Book book) async {
    final token = await getToken();
    final response = await http.put(
      Uri.parse('$baseUrl/books/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(book.toJson()),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update book');
    }
  }

  Future<void> deleteBook(int id) async {
    final token = await getToken();
    final response = await http.delete(
      Uri.parse('$baseUrl/books/$id'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete book');
    }
  }
}
