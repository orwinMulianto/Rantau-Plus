import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/rantau_api.dart';
import 'reminder_repository.dart';

/// Adapter `ReminderRepository` untuk `/api/v1/reminders` (modul Go
/// `backend/internal/modules/reminder`).
class HttpReminderRepository implements ReminderRepository {
  const HttpReminderRepository(this.api, {this.maxPages = 20});

  final RantauApi api;

  /// Batas pengaman paginasi: 20 halaman × 100 item.
  final int maxPages;

  static const _path = '/api/v1/reminders';
  static const _pageSize = 100;
  static const _invalid = ApiFailure(
    'Respons pengingat tidak valid. Coba lagi.',
    502,
  );

  @override
  bool get available => true;

  @override
  Future<List<LifeReminder>> load() async {
    final items = <LifeReminder>[];
    String? cursor;
    for (var page = 0; page < maxPages; page++) {
      final query = <String, String>{'limit': '$_pageSize'};
      if (cursor != null) query['cursor'] = cursor;
      final response = await api.request(
        'GET',
        Uri(path: _path, queryParameters: query).toString(),
        private: true,
      );
      final data = _data(response);
      final rawItems = data['items'];
      final next = data['next_cursor'];
      if (rawItems is! List || (next != null && next is! String)) {
        throw _invalid;
      }
      items.addAll(rawItems.map(_parse));
      if (next is! String || next.isEmpty) return items;
      cursor = next;
    }
    throw const ApiFailure(
      'Daftar pengingat terlalu panjang untuk dimuat. Coba lagi nanti.',
      502,
    );
  }

  @override
  Future<LifeReminder> create(ReminderDraft draft) async {
    final response = await api.request(
      'POST',
      _path,
      private: true,
      headers: {'Idempotency-Key': draft.idempotencyKey},
      body: {
        'title': draft.title,
        'category': draft.category,
        'due_at': draft.dueAt.toUtc().toIso8601String(),
        'lead_minutes': draft.leadMinutes,
      },
    );
    return _reminder(response);
  }

  @override
  Future<void> complete(String id) async {
    final response = await api.request(
      'POST',
      '$_path/${Uri.encodeComponent(id)}/complete',
      private: true,
    );
    _reminder(response);
  }

  @override
  Future<void> delete(String id) async {
    final response = await api.request(
      'DELETE',
      '$_path/${Uri.encodeComponent(id)}',
      private: true,
    );
    RantauApi.check(response);
  }

  LifeReminder _reminder(http.Response response) =>
      _parse(_data(response)['reminder']);

  Map<String, dynamic> _data(http.Response response) {
    RantauApi.check(response);
    try {
      final payload = jsonDecode(utf8.decode(response.bodyBytes));
      if (payload case {'data': final Map<String, dynamic> data}) return data;
    } on FormatException {
      // Ditangani sebagai respons tidak valid di bawah.
    }
    throw _invalid;
  }

  LifeReminder _parse(Object? json) {
    if (json case {
      'id': final String id,
      'title': final String title,
      'category': final String category,
      'due_at': final String dueAt,
      'lead_minutes': final int leadMinutes,
      'status': final String status,
    } when id.isNotEmpty &&
        (status == 'PENDING' || status == 'COMPLETED')) {
      final due = DateTime.tryParse(dueAt);
      if (due != null) {
        return LifeReminder(
          id: id,
          title: title,
          category: category,
          dueAt: due.toLocal(),
          leadMinutes: leadMinutes,
          completed: status == 'COMPLETED',
        );
      }
    }
    throw _invalid;
  }
}
