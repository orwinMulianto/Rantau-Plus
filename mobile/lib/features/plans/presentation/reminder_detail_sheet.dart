import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/reminder_repository.dart';
import 'plan_widgets.dart';

class ReminderDetailSheet extends StatefulWidget {
  const ReminderDetailSheet({
    super.key,
    required this.item,
    required this.repository,
    required this.onChanged,
  });
  final LifeReminder item;
  final ReminderRepository repository;
  final VoidCallback onChanged;
  @override
  State<ReminderDetailSheet> createState() => _ReminderDetailSheetState();
}

class _ReminderDetailSheetState extends State<ReminderDetailSheet> {
  bool _busy = false, _confirming = false;
  String? _error;
  Future<void> _act(bool delete) async {
    if (_busy || _confirming) return;
    if (delete) {
      _confirming = true;
      final confirmed = await confirmPlanAction(
        context,
        title: tr("Hapus pengingat?"),
        message: tr("Pengingat {p0} akan dihapus.", [widget.item.title]),
        confirmLabel: tr("Ya, Hapus"),
        danger: true,
      );
      _confirming = false;
      if (!mounted || !confirmed) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (delete) {
        await widget.repository.delete(widget.item.id);
      } else {
        await widget.repository.complete(widget.item.id);
      }
      if (!mounted) return;
      widget.onChanged();
      Navigator.pop(context);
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
    return PopScope<Object?>(
      canPop: !_busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.item.title, style: financeHeading(context)),
              const SizedBox(height: 16),
              Text(
                '${financeDate(dateKey(widget.item.dueAt))} · ${widget.item.dueAt.hour.toString().padLeft(2, '0')}:${widget.item.dueAt.minute.toString().padLeft(2, '0')}',
              ),
              const SizedBox(height: 8),
              Text(
                widget.item.leadMinutes == 0
                    ? tr("Ingatkan tepat waktu")
                    : tr("Ingatkan {p0} menit sebelumnya", [
                        widget.item.leadMinutes,
                      ]),
              ),
              const SizedBox(height: 24),
              FinanceAction(
                label: widget.item.completed
                    ? tr("Selesai")
                    : tr("Tandai Selesai"),
                busy: _busy,
                onPressed: _busy || widget.item.completed
                    ? null
                    : () => _act(false),
              ),
              const SizedBox(height: 20),
              FinanceAction(
                label: tr("Hapus Pengingat"),
                danger: true,
                onPressed: _busy ? null : () => _act(true),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                FinanceError(_error!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
