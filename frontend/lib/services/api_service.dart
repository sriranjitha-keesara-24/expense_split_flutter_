import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _tokenKey = 'auth_token';
  String? _token;

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
  }

  Future<void> setToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  String? get token => _token;
  bool get isAuthenticated => _token != null;

  Map<String, String> get headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Future<ApiResponse> get(
    String url, {
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      Uri uri = Uri.parse(url);
      if (queryParams != null) {
        uri = uri.replace(
          queryParameters: queryParams.map((k, v) => MapEntry(k, v.toString())),
        );
      }

      final response = await http.get(uri, headers: headers);
      return _handleResponse(response);
    } catch (e) {
      return ApiResponse(success: false, message: e.toString());
    }
  }

  // Method to get raw text response (for CSV export)
  Future<String> getRawText(String url) async {
    try {
      Uri uri = Uri.parse(url);
      final response = await http.get(uri, headers: headers);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.body;
      } else {
        throw Exception('Failed to fetch data: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<ApiResponse> post(String url, {dynamic body}) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return _handleResponse(response);
    } catch (e) {
      return ApiResponse(success: false, message: e.toString());
    }
  }

  Future<ApiResponse> put(String url, {dynamic body}) async {
    try {
      final response = await http.put(
        Uri.parse(url),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return _handleResponse(response);
    } catch (e) {
      return ApiResponse(success: false, message: e.toString());
    }
  }

  Future<ApiResponse> delete(String url, {dynamic body}) async {
    try {
      final request = http.Request('DELETE', Uri.parse(url));
      request.headers.addAll(headers);
      if (body != null) {
        request.body = jsonEncode(body);
      }
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return _handleResponse(response);
    } catch (e) {
      return ApiResponse(success: false, message: e.toString());
    }
  }

  ApiResponse _handleResponse(http.Response response) {
    if (response.body.isEmpty) {
      return ApiResponse(success: response.statusCode < 300);
    }

    final data = jsonDecode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return ApiResponse(
        success: true,
        data: data['data'],
        message: data['message'],
        fullData: data,
      );
    } else {
      return ApiResponse(
        success: false,
        message: data['message'] ?? 'An error occurred',
        errors: data['errors'],
        fullData: data,
      );
    }
  }

  Future<ApiResponse> uploadFile(
    String url, {
    required String filePath,
    required String fieldName,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(url));
      // Only add Authorization header for file uploads
      // Do NOT add Content-Type - it will be set automatically for multipart
      if (_token != null) {
        request.headers['Authorization'] = 'Bearer $_token';
      }
      request.files.add(await http.MultipartFile.fromPath(fieldName, filePath));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return _handleResponse(response);
    } catch (e) {
      return ApiResponse(success: false, message: e.toString());
    }
  }
}

class ApiResponse {
  final bool success;
  final dynamic data;
  final String? message;
  final List<dynamic>? errors;
  final Map<String, dynamic>? fullData;

  ApiResponse({
    required this.success,
    this.data,
    this.message,
    this.errors,
    this.fullData,
  });
}
