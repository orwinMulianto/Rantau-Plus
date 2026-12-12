import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/plans/data/http_reminder_repository.dart';
import 'package:rantau_plus/features/plans/data/reminder_repository.dart';

const _baseUrl = 'http://127.0.0.1:8080';
final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

Map<String, Object?> _item(
  String id, {
  String status = 'PENDING',
  String dueAt = '2026-12-12T02:00:00Z',
}) => {
  'id': id,
  'title': 'Bayar kos $id',
  'category': 'FINANCE',
  'due_at': dueAt,
  'lead_minutes': 1440,
  'status': status,
  'completed_at': status == 'COMPLETED' ? '2026-12-11T01:00:00Z' : null,
  'created_at': '2026-12-10T01:00:00Z',
  'updated_at': '2026-12-10T01:00:00Z',
};

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// Logs in through the mock so private requests carry a bearer token.
Future<(HttpReminderRepository, List<http.Request>)> _repository(
  Future<http.Response> Function(http.Request request) handler, {
  int maxPages = 20,
}) async {
  final requests = <http.Request>[];
  final client = MockClient((request) async {
    if (request.url.path.endsWith('/auth/login')) {
      return _json({
        'data': {'access_token': 'access-1', 'refresh_token': 'refresh-1'},
      });
    }
    requests.add(request);
    return handler(request);
  });
  addTearDown(client.close);
  final api = RantauApi(client: client, baseUrl: Uri.parse(_baseUrl));
  await api.login('ayu@example.test', 'password');
  return (HttpReminderRepository(api, maxPages: maxPages), requests);
}

void main() {
  test('load follows next_cursor across pages and maps status', () async {
    final (repository, requests) = await _repository((request) async {
      final cursor = request.url.queryParameters['cursor'];
      return cursor == null
          ? _json({
              'data': {
                'items': [_item('a')],
                'next_cursor': 'page-2',
              },
            })
          : _json({
              'data': {
                'items': [_item('b', status: 'COMPLETED')],
                'next_cursor': null,
              },
            });
    });

    final reminders = await repository.load();

    expect(repository.available, isTrue);
    expect(reminders.map((r) => r.id), ['a', 'b']);
    expect(reminders[0].completed, isFalse);
    expect(reminders[1].completed, isTrue);
    expect(reminders[0].dueAt.isUtc, isFalse);
    expect(reminders[0].dueAt.toUtc(), DateTime.utc(2026, 12, 12, 2));
    expect(reminders[0].leadMinutes, 1440);
    expect(requests, hasLength(2));
    expect(requests[0].url.path, '/api/v1/reminders');
    expect(requests[0].url.queryParameters, {'limit': '100'});
    expect(requests[1].url.queryParameters, {
      'limit': '100',
      'cursor': 'page-2',
    });
    expect(requests[0].headers['authorization'], 'Bearer access-1');
  });

  test('load stops at the page limit instead of looping forever', () async {
    final (repository, requests) = await _repository(
      (_) async => _json({
        'data': {'items': <Object>[], 'next_cursor': 'again'},
      }),
      maxPages: 3,
    );

    await expectLater(repository.load(), throwsA(isA<ApiFailure>()));
    expect(requests, hasLength(3));
  });

  test('create sends UTC due_at and the idempotency key', () async {
    final (repository, requests) = await _repository(
      (_) async => _json({
        'data': {'reminder': _item('new')},
      }, 201),
    );
    final key = newIdempotencyKey();
    final due = DateTime.utc(2026, 12, 12, 2).toLocal();

    final created = await repository.create(
      ReminderDraft(
        title: 'Bayar kos new',
        category: 'FINANCE',
        dueAt: due,
        leadMinutes: 1440,
        idempotencyKey: key,
      ),
    );

    expect(created.id, 'new');
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/api/v1/reminders');
    expect(request.headers['idempotency-key'], key);
    expect(request.headers['content-type'], startsWith('application/json'));
    expect(jsonDecode(request.body), {
      'title': 'Bayar kos new',
      'category': 'FINANCE',
      'due_at': '2026-12-12T02:00:00.000Z',
      'lead_minutes': 1440,
    });
  });

  test('newIdempotencyKey returns distinct lowercase UUID v4 values', () {
    final keys = List.generate(50, (_) => newIdempotencyKey());
    expect(keys.every(_uuid.hasMatch), isTrue);
    expect(keys.toSet(), hasLength(keys.length));
  });

  test('complete and delete call the item routes', () async {
    final (repository, requests) = await _repository((request) async {
      if (request.method == 'DELETE') return http.Response('', 204);
      return _json({
        'data': {'reminder': _item('r1', status: 'COMPLETED')},
      });
    });

    await repository.complete('r1');
    await repository.delete('r1');

    expect(requests[0].method, 'POST');
    expect(requests[0].url.path, '/api/v1/reminders/r1/complete');
    expect(requests[1].method, 'DELETE');
    expect(requests[1].url.path, '/api/v1/reminders/r1');
  });

  test('server errors surface as ApiFailure with the server code', () async {
    final (repository, _) = await _repository(
      (_) async => _json({
        'error': {
          'code': 'REMINDER_NOT_FOUND',
          'message': 'Pengingat tidak ditemukan.',
        },
      }, 404),
    );

    await expectLater(
      repository.complete('missing'),
      throwsA(
        isA<ApiFailure>()
            .having((e) => e.code, 'code', 'REMINDER_NOT_FOUND')
            .having((e) => e.message, 'message', 'Pengingat tidak ditemukan.'),
      ),
    );
  });

  test('malformed responses are rejected, not shown as data', () async {
    final (repository, _) = await _repository(
      (_) async => _json({
        'data': {
          'items': [
            {..._item('x'), 'status': 'UNKNOWN'},
          ],
          'next_cursor': null,
        },
      }),
    );

    await expectLater(
      repository.load(),
      throwsA(isA<ApiFailure>().having((e) => e.statusCode, 'status', 502)),
    );
  });
}
