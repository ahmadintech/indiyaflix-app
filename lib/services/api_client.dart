import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'api_constants.dart';
import 'storage_service.dart';

/// Exception thrown when the backend returns a failed JSON response.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.errors,
  });

  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// High-performance API client managing Sanctum Bearer token headers,
/// JSON serialization, timeouts, and error handling.
class ApiClient {
  ApiClient({
    required this.storage,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final StorageService storage;
  final http.Client _client;

  Map<String, String> get _headers {
    final headers = Map<String, String>.from(ApiConstants.defaultHeaders);
    headers['X-Device-Id'] = storage.deviceId;
    final token = storage.sanctumToken;
    if (token != null && token.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _buildUri(String path, [Map<String, dynamic>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final fullUrl = '${ApiConstants.baseUrl}$cleanPath';
    final uri = Uri.parse(fullUrl);
    if (queryParameters == null || queryParameters.isEmpty) return uri;

    final stringQuery = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value != null) {
        stringQuery[key] = value.toString();
      }
    });
    return uri.replace(queryParameters: stringQuery);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final uri = _buildUri(path, queryParameters);
    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      return _processResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
  }) async {
    final uri = _buildUri(path, queryParameters);
    try {
      final response = await _client
          .post(
            uri,
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
      return _processResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Object? body,
  }) async {
    final uri = _buildUri(path);
    try {
      final response = await _client
          .put(
            uri,
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
      return _processResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? body,
  }) async {
    final uri = _buildUri(path);
    try {
      final response = await _client
          .patch(
            uri,
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
      return _processResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final uri = _buildUri(path);
    try {
      final response = await _client
          .delete(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      return _processResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  /// Handles multipart file upload (e.g. Profile Avatar upload).
  Future<Map<String, dynamic>> uploadMultipart(
    String path, {
    required String fileKey,
    required File file,
    Map<String, String>? fields,
  }) async {
    final uri = _buildUri(path);
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(_headers);

      if (fields != null) {
        request.fields.addAll(fields);
      }

      final multipartFile = await http.MultipartFile.fromPath(fileKey, file.path);
      request.files.add(multipartFile);

      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);
      return _processResponse(response);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Map<String, dynamic> _processResponse(http.Response response) {
    Map<String, dynamic> json;
    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        message: 'Invalid server response (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    final success = json['success'] == true;
    if (response.statusCode >= 200 && response.statusCode < 300 && success) {
      return json;
    }

    final message = json['message']?.toString() ?? 'Server error occurred.';
    final errors = json['errors'] is Map ? json['errors'] as Map<String, dynamic> : null;

    throw ApiException(
      message: message,
      statusCode: response.statusCode,
      errors: errors,
    );
  }

  ApiException _handleError(Object error) {
    if (error is ApiException) return error;
    if (error is SocketException) {
      return ApiException(
        message: 'Unable to connect to backend server. Check your connection.',
        statusCode: 503,
      );
    }
    return ApiException(message: error.toString());
  }
}
