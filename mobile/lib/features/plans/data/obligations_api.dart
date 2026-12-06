import '../../../core/network/rantau_api.dart';
import '../../dashboard/data/finance_summary.dart';

class Bill {
  const Bill({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.note,
    this.frequency,
    this.fromSetup = false,
    this.paidTransactionId,
  });
  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
    id: json['id'] as String,
    name: json['name'] as String,
    amount: json['amount'] as int,
    dueDate: json['due_date'] as String,
    status: json['status'] as String,
    note: json['note'] as String?,
    frequency: json['frequency'] as String?,
    fromSetup: json['from_setup'] as bool? ?? false,
    paidTransactionId: json['paid_transaction_id'] as String?,
  );
  final String id, name, dueDate, status;
  final int amount;
  final String? note, frequency, paidTransactionId;
  final bool fromSetup;
  bool get paid => status == 'PAID';
}

class BillDraft {
  const BillDraft({
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.note,
    this.frequency,
  });
  final String name, dueDate, note;
  final int amount;
  final String? frequency;
  Map<String, Object?> toJson() => {
    'name': name,
    'amount': amount,
    'due_date': dueDate,
    'note': note.trim().isEmpty ? null : note.trim(),
    'frequency': frequency,
  };
}

class BillList {
  const BillList(this.items, this.totalPending);
  final List<Bill> items;
  final int totalPending;
}

class BillMutation {
  const BillMutation(this.bill, this.summary);
  final Bill? bill;
  final FinanceSummary? summary;
  factory BillMutation.fromJson(Map<String, dynamic> json) => BillMutation(
    json['obligation'] == null
        ? null
        : Bill.fromJson(json['obligation'] as Map<String, dynamic>),
    json['summary'] == null
        ? null
        : FinanceSummary.fromJson(json['summary'] as Map<String, dynamic>),
  );
}

class ObligationsApi {
  const ObligationsApi(this.api);
  final RantauApi api;
  static const _path = '/api/v1/finance/obligations';

  Future<BillList> load() async {
    final data = RantauApi.data(await api.request('GET', _path, private: true));
    return BillList(
      (data['items'] as List)
          .map((item) => Bill.fromJson(item as Map<String, dynamic>))
          .toList(),
      data['total_pending'] as int,
    );
  }

  Future<BillMutation> create(BillDraft draft) async => BillMutation.fromJson(
    RantauApi.data(
      await api.request('POST', _path, private: true, body: draft.toJson()),
    ),
  );
  Future<BillMutation> pay(String id) async => BillMutation.fromJson(
    RantauApi.data(
      await api.request(
        'POST',
        '$_path/${Uri.encodeComponent(id)}/pay',
        private: true,
      ),
    ),
  );
  Future<BillMutation> delete(String id) async => BillMutation.fromJson(
    RantauApi.data(
      await api.request(
        'DELETE',
        '$_path/${Uri.encodeComponent(id)}',
        private: true,
      ),
    ),
  );
}
