import 'dart:async';

import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/reminder_notifications.dart';
import '../data/reminder_repository.dart';
import 'plan_widgets.dart';

class ReminderFormPage extends StatefulWidget {
  const ReminderFormPage({
    super.key,
    required this.repository,
    required this.onSaved,
  });
  final ReminderRepository repository;
  final ValueChanged<LifeReminder> onSaved;
  @override
  State<ReminderFormPage> createState() => _ReminderFormPageState();
}

class _ReminderFormPageState extends State<ReminderFormPage> {
  static const categories = {
    'FINANCE': 'Keuangan',
    'STUDY': 'Kuliah',
    'HEALTH': 'Kesehatan',
    'DAILY': 'Kebutuhan Harian',
    'OTHER': 'Lainnya',
  };
  static const leads = {
    0: 'Tepat waktu',
    15: '15 menit sebelumnya',
    60: '1 jam sebelumnya',
    1440: '1 hari sebelumnya',
  };
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(),
      _categoryText = TextEditingController();
  final _dateText = TextEditingController(),
      _timeText = TextEditingController();
  final _leadText = TextEditingController(text: '1 hari sebelumnya');
  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  int _lead = 1440;
  String? _category, _error;
  bool _busy = false, _dirty = false, _submitted = false;
  // Key dipakai ulang hanya untuk isi draft yang sama (misalnya coba lagi
  // setelah timeout) agar server tidak membuat pengingat ganda.
  String? _idempotencyKey, _keyContent;
  DateTime get _due =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
  @override
  void initState() {
    super.initState();
    _date = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 2));
    _dateText.text = financeDate(dateKey(_date));
    _timeText.text = '09:00';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Localizations.maybeLocaleOf(context);
    _dateText.text = financeDate(dateKey(_date));
    _leadText.text = tr(leads[_lead]!);
    if (_category != null) _categoryText.text = tr(categories[_category]!);
  }

  @override
  void dispose() {
    for (final c in [_title, _categoryText, _dateText, _timeText, _leadText]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed(String _) {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _pickDate() async {
    if (_busy) return;
    final today = DateUtils.dateOnly(DateTime.now());
    final value = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 366)),
      helpText: tr("Tanggal pengingat"),
      cancelText: tr("Batal"),
      confirmText: tr("Pilih"),
    );
    if (value != null && mounted) {
      setState(() {
        _date = value;
        _dateText.text = financeDate(dateKey(value));
        _dirty = true;
      });
    }
  }

  Future<void> _pickTime() async {
    if (_busy) return;
    final value = await showTimePicker(
      context: context,
      initialTime: _time,
      cancelText: tr("Batal"),
      confirmText: tr("Pilih"),
    );
    if (value != null && mounted) {
      setState(() {
        _time = value;
        _timeText.text =
            '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
        _dirty = true;
      });
    }
  }

  Future<T?> _choose<T>(Map<T, String> values) => showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final entry in values.entries)
          ListTile(
            title: Text(tr(entry.value)),
            onTap: () => Navigator.pop(context, entry.key),
          ),
        const SizedBox(height: 16),
      ],
    ),
  );
  Future<void> _pickCategory() async {
    if (_busy) return;
    final value = await _choose(categories);
    if (value != null && mounted) {
      setState(() {
        _category = value;
        _categoryText.text = tr(categories[value]!);
        _dirty = true;
      });
    }
  }

  Future<void> _pickLead() async {
    if (_busy) return;
    final value = await _choose(leads);
    if (value != null && mounted) {
      setState(() {
        _lead = value;
        _leadText.text = tr(leads[value]!);
        _dirty = true;
      });
    }
  }

  Future<void> _save() async {
    if (_busy || !widget.repository.available) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final title = _title.text.trim(), category = _category!, due = _due;
    final content = [title, category, due.toIso8601String(), _lead].join('\n');
    if (content != _keyContent) {
      _keyContent = content;
      _idempotencyKey = newIdempotencyKey();
    }
    try {
      final value = await widget.repository.create(
        ReminderDraft(
          title: title,
          category: category,
          dueAt: due,
          leadMinutes: _lead,
          idempotencyKey: _idempotencyKey!,
        ),
      );
      // Izin notifikasi diminta saat pengguna pertama kali butuh pengingat.
      // Sistem hanya menampilkan dialog sekali; panggilan berikutnya langsung
      // mengembalikan keputusan pengguna.
      unawaited(ReminderAlerts.requestPermission());
      if (!mounted) return;
      setState(() => _dirty = false);
      widget.onSaved(value);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error is ReminderUnavailable
              ? ReminderUnavailable.message
              : authErrorMessage(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PlanFormLayout(
      title: tr("Tambah Pengingat"),
      subtitle: tr("Buat pengingat untuk kehidupan rantau."),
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
                fieldKey: const Key('reminder-title'),
                label: tr("Judul"),
                controller: _title,
                enabled: !_busy,
                hint: tr("Contoh: Bayar Uang Kos"),
                onChanged: _changed,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ||
                        (v ?? '').trim().runes.length > 100 ||
                        (v ?? '').contains('\u0000')
                    ? 'Isi judul pengingat, maksimal 100 karakter.'
                    : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('reminder-category'),
                label: tr("Kategori"),
                controller: _categoryText,
                enabled: !_busy,
                readOnly: true,
                onTap: _pickCategory,
                suffixIcon: const Icon(Icons.expand_more, size: 20),
                hint: tr("Pilih kategori"),
                validator: (_) =>
                    _category == null ? 'Pilih kategori pengingat.' : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('reminder-date'),
                label: tr("Tanggal"),
                controller: _dateText,
                enabled: !_busy,
                readOnly: true,
                onTap: _pickDate,
                validator: (_) => !_due.isAfter(DateTime.now())
                    ? 'Pilih tanggal dan waktu yang belum lewat.'
                    : null,
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('reminder-time'),
                label: tr("Waktu"),
                controller: _timeText,
                enabled: !_busy,
                readOnly: true,
                onTap: _pickTime,
                suffixIcon: const Icon(Icons.schedule, size: 20),
              ),
              const SizedBox(height: 28),
              RantauLabeledField(
                fieldKey: const Key('reminder-lead'),
                label: tr("Ingatkan"),
                controller: _leadText,
                enabled: !_busy,
                readOnly: true,
                onTap: _pickLead,
                suffixIcon: const Icon(Icons.expand_more, size: 20),
                validator: (_) =>
                    !_due
                        .subtract(Duration(minutes: _lead))
                        .isAfter(DateTime.now())
                    ? 'Waktu pengingat sudah lewat. Pilih jeda yang lebih singkat.'
                    : null,
              ),
              if (!widget.repository.available) ...[
                const SizedBox(height: 20),
                const RantauNotice(ReminderUnavailable.message),
              ],
              if (_error != null) ...[
                const SizedBox(height: 20),
                FinanceError(_error!),
              ],
              const SizedBox(height: 44),
              FinanceAction(
                key: const Key('reminder-save'),
                label: tr("Simpan"),
                busy: _busy,
                onPressed: widget.repository.available ? _save : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
