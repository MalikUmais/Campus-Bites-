import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

final campusApiProvider = Provider<CampusApi>((ref) {
  final client = http.Client();
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  ref.onDispose(client.close);
  return CampusApi(client, apiBaseUrl, () async {
    if (auth.currentUser?.uid != user?.uid) return null;
    return user?.getIdToken();
  });
});

class ApiException implements Exception {
  const ApiException(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => message;
}

class CampusApi {
  CampusApi(this.client, this.baseUrl, this.idToken);

  final http.Client client;
  final String baseUrl;
  final Future<String?> Function() idToken;

  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, Object?>? body,
    bool authenticated = true,
  }) async {
    final base = Uri.tryParse(baseUrl);
    final local = const [
      'localhost',
      '127.0.0.1',
      '10.0.2.2',
    ].contains(base?.host);
    if (base == null ||
        base.host.isEmpty ||
        (base.scheme != 'https' &&
            !(kDebugMode && local && base.scheme == 'http'))) {
      throw const ApiException(
        'configuration',
        'Set the Campus Bites API URL.',
      );
    }
    try {
      final token = authenticated
          ? await idToken().timeout(const Duration(seconds: 10))
          : null;
      if (authenticated && token == null) {
        throw const ApiException('sign_in', 'Sign in and try again.');
      }
      final uri = base.replace(
        path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}$path',
      );
      final headers = {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json',
      };
      final response =
          await (body == null
                  ? client.get(uri, headers: headers)
                  : client.post(uri, headers: headers, body: jsonEncode(body)))
              .timeout(const Duration(seconds: 12));
      final result = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          result['code'] as String? ?? 'server',
          result['message'] as String? ??
              'The service could not complete the request.',
        );
      }
      return result;
    } on TimeoutException {
      throw const ApiException(
        'offline',
        'The service took too long. Try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'offline',
        'The service is unreachable. Check your connection.',
      );
    } on FormatException {
      throw const ApiException(
        'response',
        'The service sent an unreadable response.',
      );
    }
  }
}
