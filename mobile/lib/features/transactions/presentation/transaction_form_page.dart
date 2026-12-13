import '../../../core/localization/category_labels.dart';
import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../financial_setup/data/financial_setup_api.dart';
import '../data/transactions_api.dart';

class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({
    super.key,
    required this.api,
    required this.onSaved,
    required this.onSetup,
    this.initial,
    this.periodStart,
  });
  final RantauApi api;
  final FinanceTransaction? initial;
  final String? periodStart;
  final ValueChanged<TransactionMutation> onSaved;
  final Future<void> Function() onSetup;
  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _categoryText = TextEditingController();
  final _note = TextEditingController();
  final _dateText = TextEditingController();
  List<FinanceCategory> _categories = [];
  FinanceCategory? _category;
  String _type = 'EXPENSE';
  DateTime? _today;
  DateTime? _date;
  bool _loading = true,
      _busy = false,
      _submitted = false,
      _setupRequired = false;
  bool _dirty = false;
  bool _confirmingLeave = false;

  void _markDirty(String _) {
    if (!_dirty) setState(() => _dirty = true);
  }

  String? _error;
  bool get _locked => widget.initial?.obligationPayment ?? false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _type = initial.type;
      _amount.text = '${initial.amount}';
      _note.text = initial.note ?? '';
      _date = DateTime.parse(initial.date);
      _dateText.text = financeDate(initial.date);
    }
    unawaited(_load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Localizations.maybeLocaleOf(context);
    if (_date != null) _dateText.text = financeDate(dateKey(_date!));
    if (_category != null) {
      _categoryText.text = categoryLabel(
        _category!.name,
        isDefault: _category!.isDefault,
      );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _categoryText.dispose();
    _note.dispose();
    _dateText.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _setupRequired = false;
    });
    try {
      final results = await Future.wait<Object>([
        TransactionsApi(widget.api).categories(),
        FinancialSetupApi(widget.api).load(),
      ]);
      if (!mounted) return;
      final setup = results[1] as ({DateTime today, SetupDraft? setup});
      if (setup.setup == null) {
        setState(() {
          _setupRequired = true;
          _loading = false;
          _error =
              'Atur keuangan periode ini terlebih dahulu sebelum mencatat transaksi.';
        });
        return;
      }
      setState(() {
        _categories = results[0] as List<FinanceCategory>;
        _today = setup.today;
        _date ??= setup.today;
        _dateText.text = financeDate(dateKey(_date!));
        final id = _category?.id ?? widget.initial?.categoryId;
        final matches = _categories.where((e) => e.id == id && e.type == _type);
        _category = matches.isEmpty ? null : matches.first;
        _categoryText.text = _category == null
            ? (_locked ? widget.initial!.categoryName : '')
            : categoryLabel(_category!.name, isDefault: _category!.isDefault);
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = authErrorMessage(e);
        });
      }
    }
  }

  Future<void> _pickCategory() async {
    if (_busy || _locked) return;
    final categories = _categories.where((e) => e.type == _type).toList();
    final result = await showModalBottomSheet<FinanceCategory>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .5,
        minChildSize: .3,
        maxChildSize: .85,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Text(
              _type == 'INCOME'
                  ? tr("Pilih sumber pemasukan")
                  : tr("Pilih kategori"),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (categories.isEmpty)
              Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  tr("Belum ada kategori untuk jenis transaksi ini."),
                ),
              ),
            for (final category in categories)
              ListTile(
                title: Text(
                  categoryLabel(category.name, isDefault: category.isDefault),
                ),
                selected: category.id == _category?.id,
                onTap: () => Navigator.pop(context, category),
              ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _category = result;
        _categoryText.text = categoryLabel(
          result.name,
          isDefault: result.isDefault,
        );
        _dirty = true;
      });
    }
  }

  Future<void> _pickDate() async {
    if (_busy || _locked || _today == null) return;
    final first =
        DateTime.tryParse(widget.periodStart ?? '') ??
        DateTime(_today!.year - 10, _today!.month, _today!.day);
    final initial = _date!.isBefore(first)
        ? first
        : _date!.isAfter(_today!)
        ? _today!
        : _date!;
    final result = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: _today!,
      helpText: tr("Tanggal transaksi"),
      cancelText: tr("Batal"),
      confirmText: tr("Pilih"),
    );
    if (result != null && mounted) {
      setState(() {
        _date = result;
        _dateText.text = financeDate(dateKey(result));
        _dirty = true;
      });
    }
  }

  Future<bool> _confirmLeave() async {
    if (_busy || _confirmingLeave) return false;
    if (!_dirty) return true;
    _confirmingLeave = true;
    final leave =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr("Tinggalkan isian?")),
            content: Text(tr("Perubahan transaksi belum disimpan.")),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr("Lanjutkan Mengisi")),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr("Tinggalkan")),
              ),
            ],
          ),
        ) ??
        false;
    _confirmingLeave = false;
    return leave;
  }

  Future<void> _back() async {
    if (await _confirmLeave() && mounted) {
      setState(() => _dirty = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  Future<void> _save() async {
    if (_busy || _loading || _setupRequired || _today == null) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final mutation = await TransactionsApi(widget.api).save(
        id: widget.initial?.id,
        type: _type,
        amount: int.parse(_amount.text),
        categoryId: _category?.id ?? widget.initial!.categoryId,
        date: dateKey(_date!),
        note: _note.text,
        noteOnly: _locked,
      );
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _busy = false;
      });
      widget.onSaved(mutation);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = authErrorMessage(e);
        _setupRequired = e is ApiFailure && e.code == 'SETUP_REQUIRED';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PopScope<Object?>(
      canPop: !_busy && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Form(
        key: _form,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: FinancePage(
          children: [
            FinanceHeader(
              widget.initial == null
                  ? tr("Catat Transaksi")
                  : tr("Edit Transaksi"),
              tr("Nominal dan kategori akan diperhitungkan otomatis."),
              onBack: _back,
            ),
            if (_loading)
              Center(
                child: CircularProgressIndicator(
                  semanticsLabel: tr("Memuat form"),
                ),
              )
            else if (_today == null || _setupRequired) ...[
              FinanceError(
                _error ?? tr("Form belum tersedia."),
                onRetry: _load,
              ),
              if (_setupRequired)
                FinanceAction(
                  label: tr("Atur Keuangan"),
                  onPressed: () async {
                    await widget.onSetup();
                    if (mounted) await _load();
                  },
                ),
            ] else ...[
              FinanceSegments(
                labels: [tr("Pengeluaran"), tr("Pemasukan")],
                selected: _type == 'EXPENSE' ? 0 : 1,
                enabled: !_busy && !_locked,
                onSelected: (i) => setState(() {
                  final type = i == 0 ? 'EXPENSE' : 'INCOME';
                  if (_type == type) return;
                  _type = type;
                  _category = null;
                  _categoryText.clear();
                  _dirty = true;
                }),
              ),
              if (_locked)
                Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: RantauNotice(
                    tr(
                      "Transaksi pelunasan tagihan hanya dapat diubah catatannya.",
                    ),
                  ),
                ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('transaction-amount'),
                label: tr("Nominal"),
                controller: _amount,
                enabled: !_busy && !_locked,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                prefixText: 'Rp ',
                hint: tr("Masukkan nominal"),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                  LengthLimitingTextInputFormatter(15),
                ],
                onChanged: _markDirty,
                validator: (value) => (int.tryParse(value ?? '') ?? 0) <= 0
                    ? 'Nominal harus berupa rupiah bulat lebih dari 0.'
                    : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('transaction-category'),
                label: _type == 'INCOME'
                    ? tr("Sumber Pemasukan")
                    : tr("Kategori"),
                controller: _categoryText,
                enabled: !_busy && !_locked,
                readOnly: true,
                onTap: _pickCategory,
                suffixIcon: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SvgPicture.asset(
                    'assets/finance/dropdown.svg',
                    width: 14,
                    height: 14,
                    excludeFromSemantics: true,
                  ),
                ),
                hint: tr("Pilih kategori"),
                validator: (_) => _category == null && !_locked
                    ? 'Pilih kategori terlebih dahulu.'
                    : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('transaction-note'),
                label: tr("Catatan (opsional)"),
                controller: _note,
                enabled: !_busy,
                hint: tr("Contoh: makan siang di kantin"),
                helperText: tr("Maksimal 200 karakter."),
                onChanged: _markDirty,
                validator: (value) =>
                    (value ?? '').runes.length > 200 ||
                        (value ?? '').contains('\u0000')
                    ? 'Catatan maksimal 200 karakter tanpa karakter kosong.'
                    : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('transaction-date'),
                label: tr("Tanggal"),
                controller: _dateText,
                enabled: !_busy && !_locked,
                readOnly: true,
                onTap: _pickDate,
                textInputAction: TextInputAction.done,
                validator: (_) => _date == null || _date!.isAfter(_today!)
                    ? 'Tanggal tidak boleh di masa depan.'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 20),
                FinanceError(_error!),
              ],
              const SizedBox(height: 44),
              FinanceAction(label: tr("Simpan"), busy: _busy, onPressed: _save),
            ],
          ],
        ),
      ),
    );
  }
}
