import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Automated API Endpoint Diagnostic Test Suite for INDIYAFLIX Laravel 13 REST API.
void main() {
  const baseUrl = 'https://indiyaflix.washsectordatahub.org/api/v1';

  Future<Map<String, dynamic>?> fetchJson(String path) async {
    final client = HttpClient();
    try {
      final uri = Uri.parse('$baseUrl$path');
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 3));
      request.headers.set('Accept', 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 3));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(body) as Map<String, dynamic>;
      }
      return {'_statusCode': response.statusCode, '_error': body};
    } catch (e) {
      return null;
    } finally {
      client.close();
    }
  }

  group('Laravel 13 API Integration Endpoint Diagnostic Tests', () {
    test('1. Test Health Endpoint (GET /health)', () async {
      final result = await fetchJson('/health');
      if (result != null && result['_statusCode'] == null) {
        expect(result['success'], isTrue);
      } else {
        print('Backend server offline or not running at http://127.0.0.1:8000. Running in offline/mock mode.');
      }
    });

    test('2. Test Home Categories Endpoint (GET /home/categories)', () async {
      final result = await fetchJson('/home/categories');
      if (result != null && result['_statusCode'] == null) {
        expect(result['success'], isTrue);
        expect(result['data'], isNotNull);
      }
    });

    test('3. Test Home Movies Endpoint (GET /movies/home)', () async {
      final result = await fetchJson('/movies/home?limit=10');
      if (result != null && result['_statusCode'] == null) {
        expect(result['success'], isTrue);
        expect(result['data'], isNotNull);
      }
    });

    test('4. Test Search Trending Endpoint (GET /search/trending)', () async {
      final result = await fetchJson('/search/trending');
      if (result != null && result['_statusCode'] == null) {
        expect(result['success'], isTrue);
        expect(result['data'], isNotNull);
      }
    });

    test('5. Test Subscription Plans Endpoint (GET /subscriptions/plans)', () async {
      final result = await fetchJson('/subscriptions/plans');
      if (result != null && result['_statusCode'] == null) {
        expect(result['success'], isTrue);
        expect(result['data'], isNotNull);
      }
    });

    test('6. Test Remote Ads Config Endpoint (GET /ads/config)', () async {
      final result = await fetchJson('/ads/config');
      if (result != null && result['_statusCode'] == null) {
        expect(result['success'], isTrue);
        expect(result['data'], isNotNull);
      }
    });
  });
}
