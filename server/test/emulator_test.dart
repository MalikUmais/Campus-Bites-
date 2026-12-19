import 'dart:convert';
import 'dart:io';

import 'package:campus_bites_server/firestore.dart';
import 'package:campus_bites_server/ordering.dart';
import 'package:campus_bites_server/ready_alerts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

void main() {
  final env = Platform.environment;
  final host = env['FIRESTORE_EMULATOR_HOST'];
  final auth = env['FIREBASE_AUTH_EMULATOR_HOST'];
  final api = env['TEST_API_BASE_URL'];
  final project = env['FIREBASE_PROJECT_ID'] ?? 'demo-campus-bites';
  final enabled =
      host != null &&
      auth != null &&
      api != null &&
      project.startsWith('demo-');

  test(
    'menu, checkout, role boundaries, pickup, alerts and deletion',
    () async {
      final client = http.Client();
      addTearDown(client.close);
      final db = Firestore(client, project, host);
      final authBase = 'http://$auth/identitytoolkit.googleapis.com/v1';
      final config = {'Content-Type': 'application/json'};
      final run = const Uuid().v4();
      final cafe = 'hut-$run';
      final otherCafe = 'other-$run';

      Future<({String uid, String token})> user(String id) async {
        final email = '$id-$run@example.test';
        final credentials = jsonEncode({
          'email': email,
          'password': 'Emulator-only-Password-23',
          'returnSecureToken': true,
        });
        final signup = await client.post(
          Uri.parse('$authBase/accounts:signUp?key=demo'),
          headers: config,
          body: credentials,
        );
        expect(signup.statusCode, 200, reason: 'emulator signup');
        final uid = jsonDecode(signup.body)['localId'] as String;
        final verify = await client.post(
          Uri.parse('$authBase/projects/$project/accounts:update'),
          headers: {...config, 'Authorization': 'Bearer owner'},
          body: jsonEncode({'localId': uid, 'emailVerified': true}),
        );
        expect(verify.statusCode, 200, reason: 'emulator verify');
        final signin = await client.post(
          Uri.parse('$authBase/accounts:signInWithPassword?key=demo'),
          headers: config,
          body: credentials,
        );
        expect(signin.statusCode, 200);
        return (uid: uid, token: jsonDecode(signin.body)['idToken'] as String);
      }

      Future<http.Response> post(String path, String token, Json body) =>
          client.post(
            Uri.parse('$api/v1/$path'),
            headers: {...config, 'Authorization': 'Bearer $token'},
            body: jsonEncode(body),
          );
      Future<http.Response> read(String path, String token) => client.get(
        Uri.parse('http://$host/v1/${db.root}/$path'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final customer = await user('customer');
      final visitor = await user('visitor');
      final operator = await user('operator');
      final otherOperator = await user('other-operator');
      final admin = await user('admin');
      final hut = {
        'name': 'Garden Hut',
        'location': 'Main quad',
        'open': true,
        'minutes': 15,
        'published': true,
        'createdAt': DateTime.now(),
      };
      final item = {
        'name': 'Tea',
        'category': 'Drinks',
        'description': '',
        'available': true,
        'published': true,
        'portions': [
          {'name': 'Regular', 'priceMinor': 10000},
        ],
      };
      await db.commit([
        db.put('system/access', {'superAdminUid': admin.uid}),
        db.put('roles/${operator.uid}', {'role': 'operator', 'hutId': cafe}),
        db.put('roles/${otherOperator.uid}', {
          'role': 'operator',
          'hutId': otherCafe,
        }),
        db.put('huts/$cafe', hut),
        db.put('huts/$otherCafe', {...hut, 'published': false}),
        db.put('huts/$cafe/menu/tea', item),
        db.put('huts/$cafe/menu/draft', {...item, 'published': false}),
        db.put('users/${customer.uid}/settings/preferences', {
          'notifications': true,
        }),
      ]);
      expect((await read('system/access', customer.token)).statusCode, 403);
      expect((await read('system/access', operator.token)).statusCode, 403);
      expect((await read('system/access', admin.token)).statusCode, 200);
      final operatorEmail = 'operator-$run@example.test';
      final lookup = await post('admin/operator-lookup', admin.token, {
        'email': operatorEmail,
      });
      expect(lookup.statusCode, 200, reason: lookup.body);
      expect(jsonDecode(lookup.body)['uid'], operator.uid);
      expect(
        (await post('admin/operator-lookup', customer.token, {
          'email': operatorEmail,
        })).statusCode,
        403,
      );
      final menu = await client.get(Uri.parse('$api/v1/cafes/$cafe/menu'));
      expect(menu.statusCode, 200, reason: menu.body);
      expect((jsonDecode(menu.body)['items'] as List).single['id'], 'tea');
      expect(
        (await client.get(Uri.parse('$api/v1/cafes/$otherCafe/menu')))
            .statusCode,
        404,
      );

      final requestId = const Uuid().v4();
      final line = {
        'itemId': 'tea',
        'portion': 'Regular',
        'quantity': 2,
        'notes': 'No sugar',
        'priceMinor': 10000,
      };
      final checkout = {
        'cafeId': cafe,
        'requestId': requestId,
        'pickupDelay': 0,
        'lines': [line],
      };
      final changed = await post('orders', customer.token, {
        ...checkout,
        'lines': [
          {...line, 'priceMinor': 1},
        ],
      });
      expect(jsonDecode(changed.body)['code'], 'price_changed');
      final placed = await post('orders', customer.token, checkout);
      expect(placed.statusCode, 200, reason: placed.body);
      expect(
        (await post('orders', customer.token, checkout)).body,
        placed.body,
      );
      final orderId = jsonDecode(placed.body)['orderId'] as String;
      expect(orderId, requestId);
      expect((await read('orders/$orderId', customer.token)).statusCode, 200);
      expect((await read('orders/$orderId', visitor.token)).statusCode, 403);
      expect((await read('orders/$orderId', operator.token)).statusCode, 200);
      expect(
        (await read('orders/$orderId', otherOperator.token)).statusCode,
        403,
      );
      await db.commit([
        db.put('huts/$cafe', {'open': false}, merge: true),
        db.put('huts/$cafe/menu/tea', {
          'portions': [
            {'name': 'Regular', 'priceMinor': 12000},
          ],
        }, merge: true),
      ]);
      final closed = await post('orders', customer.token, {
        ...checkout,
        'requestId': const Uuid().v4(),
      });
      expect(jsonDecode(closed.body)['code'], 'cafe_closed');
      expect((await db.get('orders/$orderId'))?.data['totalMinor'], 20000);
      expect(
        (await post('orders/$orderId/status', operator.token, {
          'status': 'ready',
        })).statusCode,
        409,
      );
      expect(
        (await post('orders/$orderId/status', otherOperator.token, {
          'status': 'preparing',
        })).statusCode,
        403,
      );
      expect(
        (await post('orders/$orderId/status', operator.token, {
          'status': 'preparing',
        })).statusCode,
        200,
      );
      expect(
        (await post('orders/$orderId/status', operator.token, {
          'status': 'ready',
        })).statusCode,
        200,
      );
      expect(
        (await post('orders/$orderId/status', operator.token, {
          'status': 'ready',
        })).statusCode,
        200,
      );

      final installation = const Uuid().v4();
      const fid = 'c123456789012345678901';
      expect(
        (await post('devices', visitor.token, {
          'installation': installation,
          'fid': fid,
        })).statusCode,
        403,
      );
      expect(
        (await post('devices', customer.token, {
          'installation': installation,
          'fid': fid,
        })).statusCode,
        200,
      );
      var sends = 0;
      final mockPush = MockClient((request) async {
        sends++;
        expect(jsonDecode(request.body)['message']['fid'], fid);
        expect(jsonDecode(request.body)['message']['data']['orderId'], orderId);
        return http.Response('{}', 200);
      });
      final alerts = ReadyAlerts(
        db,
        Ordering(db),
        mockPush,
        project,
        enabled: true,
      );
      await alerts.deliver(orderId);
      await alerts.deliver(orderId);
      expect(sends, 1);

      final pickup = await post(
        'orders/$orderId/pickup-code',
        operator.token,
        {},
      );
      expect(pickup.statusCode, 200, reason: pickup.body);
      final code = jsonDecode(pickup.body)['code'];
      expect(
        (await read('pickupCodes/$orderId', operator.token)).statusCode,
        403,
      );
      expect(
        (await post('orders/$orderId/collect', visitor.token, {
          'code': code,
        })).statusCode,
        403,
      );
      expect(
        (await post('orders/$orderId/collect', customer.token, {
          'code': 'wrong',
        })).statusCode,
        409,
      );
      await db.commit([
        db.put('pickupCodes/$orderId', {
          'expiresAt': DateTime.now().subtract(const Duration(seconds: 1)),
        }, merge: true),
      ]);
      expect(
        (await post('orders/$orderId/collect', customer.token, {
          'code': code,
        })).statusCode,
        409,
      );
      final fresh = await post(
        'orders/$orderId/pickup-code',
        operator.token,
        {},
      );
      final replacement = jsonDecode(fresh.body)['code'];
      expect(replacement, isNot(code));
      final shared = await Future.wait([
        post('orders/$orderId/collect', customer.token, {'code': replacement}),
        post('orders/$orderId/collect', customer.token, {'code': replacement}),
      ]);
      expect(
        shared.map((response) => response.statusCode),
        unorderedEquals([200, 409]),
      );
      expect((await db.get('orders/$orderId'))?.data['status'], 'collected');
      final deletion = await post('account/delete', customer.token, {});
      expect(deletion.statusCode, 200, reason: deletion.body);
      expect(await db.get('orders/$orderId'), isNull);
      expect(await db.get('pickupAudit/$orderId'), isNull);
      expect(await db.get('pushDevices/$installation'), isNull);
      expect((await post('orders', customer.token, checkout)).statusCode, 401);
    },
    skip: enabled
        ? false
        : 'Start the isolated demo emulators and Dart API to run this test.',
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
