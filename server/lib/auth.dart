import 'dart:convert';

import 'package:http/http.dart' as http;

import 'firestore.dart';

class ApiError implements Exception {
  const ApiError(this.status, this.code, this.message);
  final int status;
  final String code;
  final String message;
}

const denied = ApiError(
  403,
  'forbidden',
  'You do not have access to this action.',
);

class Identity {
  const Identity(this.uid, this.authTime);
  final String uid;
  final DateTime authTime;
}

class FirebaseIdentity {
  FirebaseIdentity(this.client, this.project, this.apiKey, this.emulatorHost);
  final http.Client client;
  final String project;
  final String apiKey;
  final String? emulatorHost;

  Future<Identity> verify(String? authorization) async {
    const invalid = ApiError(401, 'sign_in', 'Sign in again to continue.');
    if (authorization == null || !authorization.startsWith('Bearer ')) {
      throw invalid;
    }
    final token = authorization.substring(7);
    if (token.length > 8192) throw invalid;
    final result = await client
        .post(
          _uri('lookup'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'idToken': token}),
        )
        .timeout(const Duration(seconds: 10));
    if (result.statusCode >= 500 || result.statusCode == 429) {
      throw const ApiError(
        503,
        'auth_unavailable',
        'Sign-in verification is temporarily unavailable.',
      );
    }
    if (result.statusCode != 200) throw invalid;
    final user =
        (jsonDecode(result.body)['users'] as List?)?.singleOrNull as Json?;
    if (user == null ||
        user['disabled'] == true ||
        user['emailVerified'] != true) {
      throw invalid;
    }
    // Firebase validates the token via accounts:lookup before claims are used.
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    ) as Json;
    final uid = user['localId'] as String;
    final authTime = claims['auth_time'] as int;
    if (claims['aud'] != project ||
        claims['iss'] != 'https://securetoken.google.com/$project' ||
        claims['sub'] != uid ||
        authTime < (int.tryParse('${user['validSince']}') ?? 0)) {
      throw invalid;
    }
    return Identity(
      uid,
      DateTime.fromMillisecondsSinceEpoch(authTime * 1000, isUtc: true),
    );
  }

  Future<void> deleteUser(String uid, http.Client adminClient) async {
    final result = await adminClient
        .post(
          _uri('delete', admin: true),
          headers: {
            'Content-Type': 'application/json',
            if (emulatorHost != null) 'Authorization': 'Bearer owner',
          },
          body: jsonEncode({'localId': uid}),
        )
        .timeout(const Duration(seconds: 10));
    if (result.statusCode == 200) return;
    if (result.statusCode == 400 &&
        jsonDecode(result.body)['error']?['message'] == 'USER_NOT_FOUND') {
      return;
    }
    throw const ApiError(
      503,
      'deletion_pending',
      'Account cleanup is pending. Sign in again to retry.',
    );
  }

  Future<String> verifiedUidForEmail(
    Object? email,
    http.Client adminClient,
  ) async {
    if (email is! String ||
        email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      throw const ApiError(400, 'email', 'Enter a valid operator email.');
    }
    final response = await adminClient
        .post(
          _uri('lookup', admin: true),
          headers: {
            'Content-Type': 'application/json',
            if (emulatorHost != null) 'Authorization': 'Bearer owner',
          },
          body: jsonEncode({
            'email': [email],
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw const ApiError(
        503,
        'lookup_unavailable',
        'Operator lookup is temporarily unavailable.',
      );
    }
    final user =
        (jsonDecode(response.body)['users'] as List?)?.singleOrNull as Json?;
    if (user == null ||
        user['emailVerified'] != true ||
        user['disabled'] == true) {
      throw const ApiError(
        404,
        'operator_unavailable',
        'This operator email has no active, verified account.',
      );
    }
    return user['localId'] as String;
  }

  Uri _uri(String action, {bool admin = false}) {
    final base = emulatorHost == null
        ? 'https://identitytoolkit.googleapis.com'
        : 'http://$emulatorHost/identitytoolkit.googleapis.com';
    final path = admin
        ? 'projects/$project/accounts:$action'
        : 'accounts:$action';
    return Uri.parse('$base/v1/$path')
        .replace(queryParameters: admin ? null : {'key': apiKey});
  }
}
