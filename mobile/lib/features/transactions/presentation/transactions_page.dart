import '../../../core/localization/category_labels.dart';
import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../../core/widgets/finance_list_page.dart';
import '../data/transactions_api.dart';
import 'transaction_row.dart';
import '../data/transactions_controller.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({
    super.key,
    required this.controller,
    required this.onRecord,
    required this.onOpen,
  });
  final TransactionsController controller;
  final VoidCallback onRecord;
  final ValueChanged<FinanceTransaction> onOpen;
  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  @override
  void initState() {
    super.initState();
    if (!widget.controller.loaded) unawaited(widget.controller.reload());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _searchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(widget.controller.reload(search: value));
    });
  }

  Future<void> _chooseCategory() async {
    try {
      final categories = await widget.controller.api.categories();
      if (!mounted) return;
      final result = await showModalBottomSheet<String>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: .5,
          maxChildSize: .85,
          minChildSize: .3,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Text(
                tr("Filter kategori"),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ListTile(
                title: Text(tr("Semua kategori")),
                onTap: () => Navigator.pop(context, ''),
              ),
              for (final category in categories.where(
                (e) =>
                    widget.controller.type == null ||
                    e.type == widget.controller.type,
              ))
                ListTile(
                  title: Text(
                    categoryLabel(category.name, isDefault: category.isDefault),
                  ),
                  subtitle: Text(
                    category.type == 'INCOME'
                        ? tr("Pemasukan")
                        : tr("Pengeluaran"),
                  ),
                  selected: category.id == widget.controller.categoryId,
                  onTap: () => Navigator.pop(context, category.id),
                ),
            ],
          ),
        ),
      );
      if (result != null && mounted) {
        await widget.controller.reload(
          category: result.isEmpty ? null : result,
          changeCategory: true,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr("Kategori belum dapat dimuat. Coba lagi.")),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller;
        final filtered =
            state.query.isNotEmpty ||
            state.type != null ||
            state.categoryId != null;
        return FinanceListPage(
          onRefresh: () => state.reload(),
          header: [
            FinanceHeader(
              tr("Riwayat Transaksi"),
              tr("Cari, filter, dan pantau aktivitas uangmu."),
              back: false,
            ),
            TextField(
              controller: _search,
              maxLength: 100,
              onChanged: _searchChanged,
              onSubmitted: (value) {
                _debounce?.cancel();
                unawaited(state.reload(search: value));
              },
              decoration: InputDecoration(
                hintText: tr("Cari transaksi atau nominal…"),
                hintStyle: const TextStyle(fontSize: 12),
                counterText: '',
                prefixIcon: const FinanceIcon(
                  'search',
                  background: Colors.white,
                ),
                suffixIcon: IconButton(
                  tooltip: tr("Filter kategori"),
                  onPressed: _chooseCategory,
                  icon: Icon(
                    Icons.tune,
                    color: state.categoryId == null
                        ? AppColors.textSecondary
                        : AppColors.primary,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.lightBlue),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FinanceSegments(
              labels: [tr("Semua"), tr("Pengeluaran"), tr("Pemasukan")],
              selected: state.type == null
                  ? 0
                  : state.type == 'EXPENSE'
                  ? 1
                  : 2,
              onSelected: (index) {
                _debounce?.cancel();
                unawaited(
                  state.reload(
                    search: _search.text,
                    kind: index == 0
                        ? null
                        : index == 1
                        ? 'EXPENSE'
                        : 'INCOME',
                    changeKind: true,
                  ),
                );
              },
            ),
            if (state.categoryId != null)
              Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  label: Text(tr("Kategori dipilih")),
                  onDeleted: () => state.reload(changeCategory: true),
                ),
              ),
            const SizedBox(height: 24),
            if (state.busy)
              Padding(
                padding: EdgeInsets.all(48),
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: tr("Memuat transaksi"),
                  ),
                ),
              )
            else ...[
              if (state.error != null)
                FinanceError(state.error!, onRetry: () => state.reload()),
              if (state.items.isEmpty && state.error == null)
                FinanceEmpty(
                  title: filtered
                      ? tr("Transaksi tidak ditemukan")
                      : tr("Belum ada transaksi, nih!"),
                  message: filtered
                      ? tr("Coba kata pencarian atau filter lainnya.")
                      : tr(
                          "Catat pengeluaran pertamamu supaya laporan dan estimasi semakin akurat.",
                        ),
                  actionLabel: filtered
                      ? tr("Hapus Filter")
                      : tr("Catat Transaksi"),
                  onAction: filtered
                      ? () {
                          _search.clear();
                          unawaited(
                            state.reload(
                              search: '',
                              changeKind: true,
                              changeCategory: true,
                            ),
                          );
                        }
                      : widget.onRecord,
                ),
            ],
          ],
          itemCount: state.busy ? 0 : state.items.length,
          itemBuilder: (context, i) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (i == 0 ||
                  financeMonth(state.items[i].date) !=
                      financeMonth(state.items[i - 1].date))
                Padding(
                  padding: const EdgeInsets.only(bottom: 16, top: 8),
                  child: Text(
                    financeMonth(state.items[i].date),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              TransactionRow(
                item: state.items[i],
                onTap: () => widget.onOpen(state.items[i]),
              ),
              const SizedBox(height: 16),
            ],
          ),
          footer: [
            if (!state.busy && state.hasMore)
              TextButton(
                onPressed: state.loadingMore ? null : state.loadMore,
                child: Text(
                  state.loadingMore
                      ? tr("Memuat…")
                      : tr("Muat transaksi berikutnya"),
                ),
              ),
          ],
        );
      },
    );
  }
}
