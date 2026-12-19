import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class FirestoreError implements Exception {
  FirestoreError(this.status);
  final String status;
}

class Document {
  const Document(this.path, this.data, this.updateTime);
  final String path;
  final Json data;
  final String updateTime;
  String get id => path.split('/').last;
}

class Firestore {
  Firestore(this.client, String project, String? emulatorHost)
    : root = 'projects/$project/databases/(default)/documents',
      endpoint = emulatorHost == null
          ? 'https://firestore.googleapis.com'
          : 'http://$emulatorHost',
      emulator = emulatorHost != null;

  final http.Client client;
  final String root;
  final String endpoint;
  final bool emulator;

  Future<Json?> _request(
    String path, {
    Json? body,
    bool missingOk = false,
  }) async {
    final uri = Uri.parse('$endpoint/v1/$root$path');
    final headers = {
      if (emulator) 'Authorization': 'Bearer owner',
      'Content-Type': 'application/json',
    };
    final result =
        await (body == null
                ? client.get(uri, headers: headers)
                : client.post(uri, headers: headers, body: jsonEncode(body)))
            .timeout(const Duration(seconds: 20));
    if (missingOk && result.statusCode == 404) return null;
    final data = result.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(result.body);
    if (result.statusCode >= 300) {
      throw FirestoreError(data['error']?['status'] as String? ?? 'UNKNOWN');
    }
    // The streaming endpoints return response entries in a JSON array.
    return data is List ? {'results': data} : data as Json;
  }

  Future<Document?> get(String path, {String? transaction}) async {
    if (transaction != null) {
      final response = await _request(
        ':batchGet',
        body: {
          'documents': ['$root/$path'],
          'transaction': transaction,
        },
      );
      final entry = (response!['results'] as List).single as Json;
      final found = entry['found'] as Json?;
      return found == null ? null : _document(found);
    }
    final result = await _request('/$path', missingOk: true);
    return result == null ? null : _document(result);
  }

  Future<List<Document>> query(
    String collection, {
    String parent = '',
    String? field,
    Object? equals,
    String operation = 'EQUAL',
    int? limit,
  }) async {
    final response = await _request(
      '${parent.isEmpty ? '' : '/$parent'}:runQuery',
      body: {
        'structuredQuery': {
          'from': [
            {'collectionId': collection},
          ],
          if (field != null)
            'where': {
              'fieldFilter': {
                'field': {'fieldPath': field},
                'op': operation,
                'value': _encode(equals),
              },
            },
          'limit': ?limit,
        },
      },
    );
    return [
      for (final entry in response!['results'] as List)
        if (entry['document'] != null) _document(entry['document'] as Json),
    ];
  }

  Json put(String path, Json data, {bool merge = false}) => {
    'update': {
      'name': '$root/$path',
      'fields': data.map((k, v) => MapEntry(k, _encode(v))),
    },
    if (merge) 'updateMask': {'fieldPaths': data.keys.toList()},
  };

  Json delete(String path) => {'delete': '$root/$path'};

  Future<void> commit(List<Json> writes, {String? transaction}) async {
    await _request(
      ':commit',
      body: {'writes': writes, 'transaction': ?transaction},
    );
  }

  Future<T> transaction<T>(Future<T> Function(Transaction) run) async {
    String? previous;
    final jitter = Random();
    for (var attempt = 0; ; attempt++) {
      Transaction? tx;
      try {
        final begin = await _request(
          ':beginTransaction',
          body: {
            if (previous != null)
              'options': {
                'readWrite': {'retryTransaction': previous},
              },
          },
        );
        tx = Transaction(this, begin!['transaction'] as String);
        final result = await run(tx);
        await commit(tx.writes, transaction: tx.id);
        return result;
      } catch (error) {
        if (tx != null) {
          try {
            await _request(':rollback', body: {'transaction': tx.id});
          } catch (_) {
            // A failed commit may already have closed the transaction.
          }
        }
        if (error is! FirestoreError ||
            error.status != 'ABORTED' ||
            attempt >= 5) {
          rethrow;
        }
        previous = tx?.id;
        final delay = 50 * (1 << attempt);
        await Future<void>.delayed(
          Duration(milliseconds: delay + jitter.nextInt(delay)),
        );
      }
    }
  }

  static Document _document(Json json) => Document(
    (json['name'] as String).split('/documents/').last,
    ((json['fields'] as Json?) ?? {}).map(
      (k, v) => MapEntry(k, _decode(v as Json)),
    ),
    json['updateTime'] as String? ?? '',
  );

  static Json _encode(Object? value) => switch (value) {
    null => {'nullValue': null},
    String v => {'stringValue': v},
    bool v => {'booleanValue': v},
    int v => {'integerValue': v.toString()},
    DateTime v => {'timestampValue': v.toUtc().toIso8601String()},
    List v => {
      'arrayValue': {'values': v.map(_encode).toList()},
    },
    Map<String, dynamic> v => {
      'mapValue': {'fields': v.map((k, v) => MapEntry(k, _encode(v)))},
    },
    _ => throw ArgumentError('Unsupported Firestore value.'),
  };

  static Object? _decode(Json value) {
    if (value.containsKey('integerValue')) {
      return int.parse(value['integerValue'] as String);
    }
    if (value.containsKey('timestampValue')) {
      return DateTime.parse(value['timestampValue'] as String);
    }
    if (value.containsKey('arrayValue')) {
      return [
        for (final v in value['arrayValue']['values'] as List? ?? [])
          _decode(v as Json),
      ];
    }
    if (value.containsKey('mapValue')) {
      return (value['mapValue']['fields'] as Json? ?? {}).map(
        (k, v) => MapEntry(k, _decode(v as Json)),
      );
    }
    return value.values.firstOrNull;
  }
}

class Transaction {
  Transaction(this.db, this.id);
  final Firestore db;
  final String id;
  final writes = <Json>[];

  Future<Document?> get(String path) => db.get(path, transaction: id);
  void put(String path, Json data, {bool merge = false}) =>
      writes.add(db.put(path, data, merge: merge));
  void delete(String path) => writes.add(db.delete(path));
}
