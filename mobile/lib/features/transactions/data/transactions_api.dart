import 'dart:convert';
import '../../../core/network/rantau_api.dart';
import '../../dashboard/data/finance_summary.dart';

class FinanceCategory {
  const FinanceCategory({
    required this.id,
    required this.name,
    required this.type,
    this.isDefault = false,
  });
  factory FinanceCategory.fromJson(Map<String, dynamic> json) =>
      FinanceCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        isDefault: json['is_default'] == true,
      );
  final String id;
  final String name;
  final String type;
  final bool isDefault;
}

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.title,
    required this.categoryId,
    required this.categoryName,
    this.note,
    this.obligationPayment = false,
    this.categoryIsDefault = false,
  });
  factory FinanceTransaction.fromJson(Map<String, dynamic> json) {
    final category = json['category'] as Map<String, dynamic>;
    return FinanceTransaction(
      id: json['id'] as String,
      type: json['type'] as String,
      amount: json['amount'] as int,
      date: json['date'] as String,
      title: json['title'] as String,
      note: json['note'] as String?,
      categoryId: category['id'] as String,
      categoryName: category['name'] as String,
      categoryIsDefault: category['is_default'] == true,
      obligationPayment: json['obligation_payment'] as bool? ?? false,
    );
  }
  final String id;
  final String type;
  final int amount;
  final String date;
  final String title;
  final String categoryId;
  final String categoryName;
  final String? note;
  final bool obligationPayment;
  final bool categoryIsDefault;
  bool get isIncome => type == 'INCOME';
}

class TransactionsPageData {
  const TransactionsPageData(this.items, this.page, this.hasMore);
  final List<FinanceTransaction> items;
  final int page;
  final bool hasMore;
}

class TransactionMutation {
  const TransactionMutation(this.transaction, this.summary);
  final FinanceTransaction? transaction;
  final FinanceSummary? summary;
}

class TransactionsApi {
  const TransactionsApi(this.api);
  final RantauApi api;
  static const _path = '/api/v1/finance/transactions';

  Future<List<FinanceCategory>> categories() async {
    final response = await api.request(
      'GET',
      '/api/v1/finance/categories',
      private: true,
    );
    RantauApi.check(response);
    final payload =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (payload['data'] as List)
        .map((e) => FinanceCategory.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<TransactionsPageData> list({
    String query = '',
    String? type,
    String? categoryId,
    int page = 1,
  }) async {
    final params = {
      'page': '$page',
      if (query.trim().isNotEmpty) 'q': query.trim(),
      'type': ?type,
      'category_id': ?categoryId,
    };
    final path = Uri(path: _path, queryParameters: params).toString();
    final data = RantauApi.data(await api.request('GET', path, private: true));
    return TransactionsPageData(
      (data['items'] as List)
          .map((e) => FinanceTransaction.fromJson(e as Map<String, dynamic>))
          .toList(),
      data['page'] as int,
      data['has_more'] as bool,
    );
  }

  Future<TransactionMutation> save({
    String? id,
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    required String note,
    bool noteOnly = false,
  }) async {
    final response = await api.request(
      id == null ? 'POST' : 'PATCH',
      id == null ? _path : '$_path/${Uri.encodeComponent(id)}',
      private: true,
      body: {
        if (!noteOnly) ...{
          'type': type,
          'amount': amount,
          'category_id': categoryId,
          'date': date,
        },
        'note': note.trim().isEmpty ? null : note.trim(),
      },
    );
    final data = RantauApi.data(response);
    return TransactionMutation(
      FinanceTransaction.fromJson(data['transaction'] as Map<String, dynamic>),
      data['summary'] == null
          ? null
          : FinanceSummary.fromJson(data['summary'] as Map<String, dynamic>),
    );
  }

  Future<TransactionMutation> delete(String id) async {
    final data = RantauApi.data(
      await api.request(
        'DELETE',
        '$_path/${Uri.encodeComponent(id)}',
        private: true,
      ),
    );
    return TransactionMutation(
      null,
      data['summary'] == null
          ? null
          : FinanceSummary.fromJson(data['summary'] as Map<String, dynamic>),
    );
  }
}
