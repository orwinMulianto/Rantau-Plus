import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rantau_plus/core/format/finance_format.dart';
import 'package:rantau_plus/core/widgets/auth_widgets.dart';
import '../data/financial_setup_api.dart';

String? setupMoneyError(String? value, {bool allowZero = true}) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return tr("Nominal wajib diisi, termasuk jika Rp0.");
  final number = int.tryParse(text);
  if (number == null || number < 0 || text.length > 15) {
    return tr(
      "Gunakan nominal rupiah bulat, maksimal 15 digit, tanpa nilai negatif.",
    );
  }
  return !allowZero && number == 0 ? tr("Nominal harus lebih dari Rp0.") : null;
}

List<TextInputFormatter> setupMoneyFormatters() => [
  FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
  LengthLimitingTextInputFormatter(16),
];

class ObligationEditor extends StatefulWidget {
  const ObligationEditor({
    super.key,
    required this.today,
    required this.incomeDate,
    this.initial,
  });
  final DateTime today;
  final DateTime incomeDate;
  final SetupObligation? initial;
  @override
  State<ObligationEditor> createState() => _ObligationEditorState();
}

class _ObligationEditorState extends State<ObligationEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _date;
  late DateTime _due;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _amount = TextEditingController(
      text: widget.initial?.amount.toString() ?? '',
    );
    _due = widget.initial?.dueDate == null
        ? widget.incomeDate
        : DateTime.parse(widget.initial!.dueDate!);
    _date = TextEditingController(text: displayDate(dateKey(_due)));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Localizations.maybeLocaleOf(context);
    _date.text = displayDate(dateKey(_due));
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _date.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = _due.isAfter(widget.incomeDate) ? widget.incomeDate : _due;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1),
      lastDate: widget.incomeDate,
      helpText: tr("Jatuh tempo kewajiban"),
      cancelText: tr("Batal"),
      confirmText: tr("Pilih"),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _due = picked;
      _date.text = displayDate(dateKey(picked));
    });
  }

  void _save() {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      SetupObligation(
        id: widget.initial?.id,
        name: _name.text.trim(),
        amount: int.parse(_amount.text),
        dueDate: dateKey(_due),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.initial == null
                    ? tr("Tambah Kewajiban")
                    : tr("Ubah Kewajiban"),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              RantauLabeledField(
                fieldKey: const Key('obligation-name'),
                label: tr("Nama Kewajiban"),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Nama kewajiban wajib diisi.'
                    : value!.trim().runes.length > 100
                    ? 'Nama maksimal 100 karakter.'
                    : null,
              ),
              const SizedBox(height: 20),
              RantauLabeledField(
                fieldKey: const Key('obligation-amount'),
                label: tr("Nominal Kewajiban"),
                controller: _amount,
                prefixText: 'Rp ',
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                inputFormatters: setupMoneyFormatters(),
                validator: (value) => setupMoneyError(value, allowZero: false),
              ),
              const SizedBox(height: 20),
              RantauLabeledField(
                label: tr("Jatuh Tempo"),
                controller: _date,
                readOnly: true,
                onTap: _pickDate,
                validator: (_) => _due.isAfter(widget.incomeDate)
                    ? 'Jatuh tempo harus pada atau sebelum akhir periode.'
                    : null,
              ),
              const SizedBox(height: 24),
              AuthPrimaryButton(
                buttonKey: const Key('obligation-save'),
                label: tr("Simpan Kewajiban"),
                onPressed: _save,
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(tr("Batal")),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
