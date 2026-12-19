import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:campus_bites_server/account_deletion.dart';
import 'package:campus_bites_server/auth.dart';
import 'package:campus_bites_server/firestore.dart';
import 'package:campus_bites_server/ordering.dart';
import 'package:campus_bites_server/ready_alerts.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final project = env['FIREBASE_PROJECT_ID'];
  final authHost = env['FIREBASE_AUTH_EMULATOR_HOST'];
  final firestoreHost = env['FIRESTORE_EMULATOR_HOST'];
  final apiKey = env['FIREBASE_API_KEY'];
  if (project == null ||
      (authHost == null && (apiKey == null || apiKey.isEmpty))) {
    throw StateError('Set FIREBASE_PROJECT_ID and FIREBASE_API_KEY.');
  }
  if ((authHost == null) != (firestoreHost == null)) {
    throw StateError('Configure both Firebase emulators together.');
  }
  final client = http.Client();
  final admin = firestoreHost != null
      ? http.Client()
      : await clientViaApplicationDefaultCredentials(
          scopes: ['https://www.googleapis.com/auth/cloud-platform'],
        );
  final db = Firestore(admin, project, firestoreHost);
  final ordering = Ordering(db);
  final auth = FirebaseIdentity(
    client,
    project,
    apiKey ?? 'emulator',
    authHost,
  );
  final alerts = ReadyAlerts(
    db,
    ordering,
    admin,
    project,
    enabled: firestoreHost == null && env['ENABLE_FCM'] != 'false',
  );
  final deletion = AccountDeletion(db, auth, admin);
  if (args.contains('--maintenance')) {
    try {
      await deletion.drain();
      await alerts.drain();
    } finally {
      client.close();
      admin.close();
    }
    return;
  }
  final origins = (env['CORS_ORIGINS'] ?? 'http://localhost:7358')
      .split(',')
      .map((origin) => origin.trim())
      .toSet();

  Future<Response> handle(Request request) async {
    final origin = request.headers['origin'];
    final cors = {
      'Vary': 'Origin',
      if (origins.contains(origin)) 'Access-Control-Allow-Origin': origin!,
      'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Authorization, Content-Type',
    };
    if (request.method == 'OPTIONS') return Response(204, headers: cors);
    Response json(int status, Json body) => Response(
      status,
      body: jsonEncode(body),
      headers: {
        ...cors,
        'Content-Type': 'application/json; charset=utf-8',
        'Cache-Control': 'no-store',
      },
    );
    try {
      final segments = request.url.pathSegments;
      if (request.method == 'GET') {
        if (request.url.path == 'healthz') return json(200, {'status': 'ok'});
        if (segments case ['v1', 'cafes', final cafe, 'menu']) {
          return json(200, await ordering.menu(documentId(cafe)));
        }
      }
      if (request.method == 'POST') {
        final user = await auth.verify(request.headers['authorization']);
        final bytes = <int>[];
        await for (final chunk in request.read()) {
          if (bytes.length + chunk.length > 32768) throw badInput;
          bytes.addAll(chunk);
        }
        final body = jsonDecode(utf8.decode(bytes));
        if (body is! Json) throw badInput;
        switch (segments) {
          case ['v1', 'orders']:
            return json(200, await ordering.checkout(user.uid, body));
          case ['v1', 'orders', final order, 'status']:
            await ordering.advance(user.uid, documentId(order), body['status']);
            if (body['status'] == 'ready') {
              try {
                await alerts.deliver(order);
              } catch (error) {
                stderr.writeln(
                  'Ready alert queued for retry: ${error.runtimeType}',
                );
              }
            }
            return json(200, {});
          case ['v1', 'orders', final order, 'pickup-code']:
            return json(
              200,
              await ordering.pickupCode(user.uid, documentId(order)),
            );
          case ['v1', 'orders', final order, 'collect']:
            await ordering.collect(user.uid, documentId(order), body['code']);
            return json(200, {});
          case ['v1', 'devices']:
            await alerts.register(user.uid, body);
            return json(200, {});
          case ['v1', 'account', 'delete']:
            await deletion.request(user);
            return json(200, {});
          case ['v1', 'admin', 'operator-lookup']:
            final access = await db.get('system/access');
            if (access?.data['superAdminUid'] != user.uid ||
                await db.get('deletions/${user.uid}') != null) {
              throw denied;
            }
            final uid = await auth.verifiedUidForEmail(body['email'], admin);
            return json(200, {'uid': uid});
        }
      }
      return json(404, {
        'code': 'route',
        'message': 'This endpoint is unavailable.',
      });
    } on ApiError catch (e) {
      return json(e.status, {'code': e.code, 'message': e.message});
    } on FormatException {
      return json(400, {
        'code': 'invalid',
        'message': 'The request could not be read.',
      });
    } catch (e) {
      stderr.writeln(
        'API error: ${e.runtimeType}${e is FirestoreError ? ' (${e.status})' : ''}',
      );
      return json(503, {
        'code': 'unavailable',
        'message': 'The service is temporarily unavailable. Try again.',
      });
    }
  }

  final host = firestoreHost == null
      ? InternetAddress.anyIPv4
      : InternetAddress.loopbackIPv4;
  final server = await shelf_io.serve(
    handle,
    host,
    int.parse(env['PORT'] ?? '8080'),
  );
  stdout.writeln('Campus Bites API listening on port ${server.port}');
}
