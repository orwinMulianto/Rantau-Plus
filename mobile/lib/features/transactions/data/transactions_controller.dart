import 'package:flutter/foundation.dart';
import '../../../core/widgets/auth_widgets.dart';
import 'transactions_api.dart';

class TransactionsController extends ChangeNotifier {
  TransactionsController(this.api);
  final TransactionsApi api;
  List<FinanceTransaction> items = [];
  String query = '';
  String? type;
  String? categoryId;
  String? error;
  bool busy = false;
  bool loaded = false;
  bool loadingMore = false;
  bool hasMore = false;
  int _page = 0;
  int _generation = 0;
  bool _disposed = false;

  Future<void> reload({
    String? search,
    String? kind,
    bool changeKind = false,
    String? category,
    bool changeCategory = false,
  }) async {
    if (search != null) query = search;
    if (changeKind) {
      type = kind;
      categoryId = null;
    }
    if (changeCategory) categoryId = category;
    final version = ++_generation;
    busy = true;
    loadingMore = false;
    error = null;
    notifyListeners();
    try {
      final result = await api.list(
        query: query,
        type: type,
        categoryId: categoryId,
      );
      if (_disposed || version != _generation) return;
      loaded = true;
      items = result.items;
      _page = result.page;
      hasMore = result.hasMore;
    } catch (e) {
      if (_disposed || version != _generation) return;
      error = authErrorMessage(e);
    } finally {
      if (!_disposed && version == _generation) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (busy || loadingMore || !hasMore) return;
    final version = _generation;
    loadingMore = true;
    error = null;
    notifyListeners();
    try {
      final result = await api.list(
        query: query,
        type: type,
        categoryId: categoryId,
        page: _page + 1,
      );
      if (_disposed || version != _generation) return;
      final ids = items.map((e) => e.id).toSet();
      items = [...items, ...result.items.where((e) => !ids.contains(e.id))];
      _page = result.page;
      hasMore = result.hasMore;
    } catch (e) {
      if (_disposed || version != _generation) return;
      error = authErrorMessage(e);
    } finally {
      if (!_disposed && version == _generation) {
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
