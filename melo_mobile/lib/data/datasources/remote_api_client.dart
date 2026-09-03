import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

/// Exception thrown when remote sync HTTP request fails.
class RemoteApiException implements Exception {
  final String message;
  final int? statusCode;

  RemoteApiException(this.message, {this.statusCode});

  @override
  String toString() => 'RemoteApiException: $message (status: $statusCode)';
}

/// HTTP REST client communicating with MELO FastAPI backend with robust timeout and error handling.
class RemoteApiClient {
  final http.Client _httpClient;
  final Duration timeoutDuration;

  RemoteApiClient({
    http.Client? httpClient,
    this.timeoutDuration = const Duration(seconds: 5),
  }) : _httpClient = httpClient ?? http.Client();

  String _cleanUrl(String baseUrl, String path) {
    var base = baseUrl.trim();
    if (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return '$base$cleanPath';
  }

  /// Pings the backend sync status endpoint.
  Future<Map<String, dynamic>> getSyncStatus(String baseUrl) async {
    final uri = Uri.parse(_cleanUrl(baseUrl, '/api/v1/sync/status'));
    try {
      final response = await _httpClient.get(uri).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw RemoteApiException(
          'Server returned HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }
    } on SocketException catch (e) {
      throw RemoteApiException('Network connection failed: ${e.message}');
    } on TimeoutException {
      throw RemoteApiException('Connection timed out after ${timeoutDuration.inSeconds}s');
    } on FormatException {
      throw RemoteApiException('Invalid response format from server');
    } catch (e) {
      throw RemoteApiException('Network connection error: $e');
    }
  }

  /// Pushes local playlist and library metadata snapshot to backend.
  Future<Map<String, dynamic>> pushSync(String baseUrl, Map<String, dynamic> payload) async {
    final uri = Uri.parse(_cleanUrl(baseUrl, '/api/v1/sync/push'));
    try {
      final response = await _httpClient
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(timeoutDuration);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw RemoteApiException(
          'Push sync failed with HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }
    } on SocketException catch (e) {
      throw RemoteApiException('Network connection failed: ${e.message}');
    } on TimeoutException {
      throw RemoteApiException('Push sync timed out after ${timeoutDuration.inSeconds}s');
    } on FormatException {
      throw RemoteApiException('Invalid response format from server');
    } catch (e) {
      throw RemoteApiException('Push sync failed: $e');
    }
  }

  /// Pulls backed-up playlists and metadata from backend.
  Future<Map<String, dynamic>> pullSync(String baseUrl) async {
    final uri = Uri.parse(_cleanUrl(baseUrl, '/api/v1/sync/pull'));
    try {
      final response = await _httpClient.get(uri).timeout(timeoutDuration);
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw RemoteApiException(
          'Pull sync failed with HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }
    } on SocketException catch (e) {
      throw RemoteApiException('Network connection failed: ${e.message}');
    } on TimeoutException {
      throw RemoteApiException('Pull sync timed out after ${timeoutDuration.inSeconds}s');
    } on FormatException {
      throw RemoteApiException('Invalid response format from server');
    } catch (e) {
      throw RemoteApiException('Pull sync failed: $e');
    }
  }

  void close() {
    _httpClient.close();
  }
}
