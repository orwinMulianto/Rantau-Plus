import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../financial_setup/presentation/obligation_editor.dart';
import '../data/obligations_api.dart';
import 'plan_widgets.dart';

class BillFormPage extends StatefulWidget {
  const BillFormPage({
    super.key,
    required this.api,
    required this.today,
    required this.onSaved,
  });
  final ObligationsApi api;
  final DateTime today;
  final ValueChanged<BillMutation> onSaved;
  @override
  State<BillFormPage> createState() => _BillFormPageState();
}

class _BillFormPageState extends State<BillFormPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(),
      _amount = TextEditingController(),
      _note = TextEditingController();
  final _dateText = TextEditingController(),
      _repeatText = TextEditingController(text: 'Sekali Bayar');
  DateTime? _due;
  String? _frequency, _error;
  bool _busy = false, _submitted = false, _dirty = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Localizations.maybeLocaleOf(context);
    if (_due != null) _dateText.text = financeDate(dateKey(_due!));
    _repeatText.text = _frequency == 'WEEKLY'
        ? tr('Setiap Minggu')
        : _frequency == 'MONTHLY'
        ? tr('Setiap Bulan')
        : tr('Sekali Bayar');
  }

  @override
  void dispose() {
    for (final c in [_title, _amount, _note, _dateText, _repeatText]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed(String _) {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _date() async {
    if (_busy) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? widget.today,
      firstDate: DateTime(2000),
      lastDate: widget.today.add(const Duration(days: 366)),
      helpText: tr("Jatuh tempo tagihan"),
      cancelText: tr("Batal"),
      confirmText: tr("Pilih"),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _due = picked;
      _dateText.text = financeDate(dateKey(picked));
      _dirty = true;
    });
  }

  Future<void> _repeat() async {
    if (_busy) return;
    final picked = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in [
            ('', tr("Sekali Bayar")),
            ('WEEKLY', tr("Setiap Minggu")),
            ('MONTHLY', tr("Setiap Bulan")),
          ])
            ListTile(
              title: Text(option.$2),
              selected: (_frequency ?? '') == option.$1,
              onTap: () => Navigator.pop(context, option.$1),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _frequency = picked.isEmpty ? null : picked;
      _repeatText.text = picked == 'WEEKLY'
          ? tr("Setiap Minggu")
          : picked == 'MONTHLY'
          ? tr("Setiap Bulan")
          : tr("Sekali Bayar");
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final result = await widget.api.create(
        BillDraft(
          name: _title.text.trim(),
          amount: int.parse(_amount.text),
          dueDate: dateKey(_due!),
          note: _note.text,
          frequency: _frequency,
        ),
      );
      if (!mounted) return;
      setState(() => _dirty = false);
      widget.onSaved(result);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = authErrorMessage(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PlanFormLayout(
      title: tr("Tambah Tagihan"),
      subtitle: tr("Catat tagihan agar tidak kelewat."),
      busy: _busy,
      dirty: _dirty,
      children: [
        Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RantauLabeledField(
                fieldKey: const Key('bill-title'),
                label: tr("Judul"),
                controller: _title,
                enabled: !_busy,
                hint: tr("Contoh: Tagihan Kos"),
                onChanged: _changed,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ||
                        (v ?? '').trim().runes.length > 100 ||
                        (v ?? '').contains('\u0000')
                    ? 'Isi judul tagihan, maksimal 100 karakter.'
                    : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('bill-amount'),
                label: tr("Nominal"),
                controller: _amount,
                enabled: !_busy,
                prefixText: 'Rp ',
                hint: tr("Masukkan nominal"),
                onChanged: _changed,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                inputFormatters: setupMoneyFormatters(),
                validator: (v) => setupMoneyError(v, allowZero: false),
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('bill-note'),
                label: tr("Catatan (opsional)"),
                controller: _note,
                enabled: !_busy,
                hint: tr("Contoh: Pembayaran via transfer bank"),
                onChanged: _changed,
                validator: (v) =>
                    (v ?? '').runes.length > 200 || (v ?? '').contains('\u0000')
                    ? 'Catatan maksimal 200 karakter.'
                    : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('bill-due-date'),
                label: tr("Jatuh Tempo"),
                controller: _dateText,
                enabled: !_busy,
                readOnly: true,
                onTap: _date,
                hint: tr("Pilih tanggal jatuh tempo"),
                validator: (_) =>
                    _due == null ? 'Pilih tanggal jatuh tempo.' : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('bill-frequency'),
                label: tr("Pengulangan"),
                controller: _repeatText,
                enabled: !_busy,
                readOnly: true,
                onTap: _repeat,
                suffixIcon: const Icon(Icons.expand_more, size: 20),
              ),
              if (_error != null) ...[
                const SizedBox(height: 20),
                FinanceError(_error!),
              ],
              const SizedBox(height: 44),
              FinanceAction(
                key: const Key('bill-save'),
                label: tr("Simpan"),
                busy: _busy,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
