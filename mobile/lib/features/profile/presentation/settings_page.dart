import '../../../core/localization/app_language.dart';
import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../../core/widgets/rantau_surfaces.dart';
import '../../dashboard/presentation/insight_widgets.dart';
import '../../plans/presentation/plan_widgets.dart';
import '../data/account_repository.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.repository,
    required this.onPeriod,
    this.remainingDays,
  });
  final AccountRepository repository;
  final VoidCallback onPeriod;
  final int? remainingDays;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _loading = true, _busy = false, _dirty = false;
  bool _bills = false, _daily = false, _weekly = false, _ai = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.repository.preferencesEditable) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await widget.repository.preferences();
      if (mounted) {
        setState(() {
          _bills = p.bills;
          _daily = p.daily;
          _weekly = p.weekly;
          _ai = p.aiTips;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_busy || _loading || !widget.repository.preferencesEditable) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.savePreferences(
        AccountPreferences(
          bills: _bills,
          daily: _daily,
          weekly: _weekly,
          aiTips: _ai,
        ),
      );
      if (!mounted) return;
      setState(() => _dirty = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              "Preferensi tersimpan pada preview ini. Notifikasi belum dijadwalkan.",
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _heading(String label) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(
      label,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(color: AppColors.primary),
    ),
  );
  Widget _toggle(
    String label,
    bool value,
    ValueChanged<bool> changed,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InsightPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
          Switch(
            value: value,
            onChanged:
                _busy ||
                    _loading ||
                    !widget.repository.preferencesEditable ||
                    _error != null
                ? null
                : (v) {
                    setState(() {
                      changed(v);
                      _dirty = true;
                    });
                  },
            activeTrackColor: AppColors.accent,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            inactiveTrackColor: const Color(0xFFD6B9A3),
          ),
        ],
      ),
    ),
  );
  Widget _languageOption(String label, String? language) {
    final controller = AppLanguage.instance;
    final selected = controller.selected == language;
    return Semantics(
      selected: selected,
      button: true,
      child: Opacity(
        opacity: controller.saving || _busy ? .6 : 1,
        child: RantauPressSurface(
          onTap: () async {
            if (controller.saving || _busy) return;
            await controller.select(language);
          },
          borderRadius: BorderRadius.circular(18),
          child: InsightPanel(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(label, style: const TextStyle(fontSize: 12)),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.primary : AppColors.inputBorder,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _privacy() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr("Privasi dan keamanan")),
      content: SingleChildScrollView(
        child: Text(
          tr(
            "Access token disimpan di memori. Jika memilih Ingat saya, refresh token disimpan melalui penyimpanan aman perangkat.\n\nChat personal memerlukan sesi akun. Jangan membagikan kata sandi atau kode verifikasi di chat.\n\nPengelolaan izin, kebijakan privasi, dan penghapusan akun belum tersedia pada tahap ini.",
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr("Tutup")),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return ListenableBuilder(
      listenable: AppLanguage.instance,
      builder: (context, _) => _buildSettings(context),
    );
  }

  Widget _buildSettings(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PlanFormLayout(
      title: tr("Pengaturan"),
      subtitle: tr("Sesuaikan pengalaman aplikasi."),
      busy: _busy,
      dirty: _dirty,
      children: [
        if (!widget.repository.preferencesEditable)
          RantauNotice(
            tr("Penyimpanan preferensi belum tersedia dari server."),
          ),
        _heading(tr("Periode Perencanaan")),
        RantauPressSurface(
          onTap: widget.onPeriod,
          borderRadius: BorderRadius.circular(14),
          child: InsightPanel(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.remainingDays == null
                        ? tr("Atur periode")
                        : tr("{p0} hari sampai pemasukan", [
                            widget.remainingDays,
                          ]),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const Icon(Icons.chevron_right, size: 18),
              ],
            ),
          ),
        ),
        _heading(tr("Notifikasi")),
        if (_loading) const Center(child: CircularProgressIndicator()),
        _toggle(tr("Tagihan mendekati jatuh tempo"), _bills, (v) => _bills = v),
        _toggle(tr("Pengingat harian"), _daily, (v) => _daily = v),
        _toggle(tr("Insight keuangan mingguan"), _weekly, (v) => _weekly = v),
        _toggle(tr("Tips AI Companion"), _ai, (v) => _ai = v),
        Text(
          tr("Preferensi belum menjadwalkan notifikasi perangkat."),
          style: TextStyle(fontSize: 11),
        ),
        _heading(tr("Tampilan")),
        InsightPanel(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr("Terang (Light Mode)"),
                  style: TextStyle(fontSize: 12),
                ),
              ),
              Switch(
                value: true,
                onChanged: null,
                activeTrackColor: AppColors.accent,
                thumbColor: const WidgetStatePropertyAll(Colors.white),
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
            ],
          ),
        ),
        _heading(tr("Bahasa")),
        _languageOption(tr("Bahasa Indonesia"), 'id'),
        const SizedBox(height: 8),
        _languageOption('English', 'en'),
        const SizedBox(height: 8),
        _languageOption(tr('Mengikuti perangkat'), null),
        const SizedBox(height: 8),
        Text(
          tr('Bahasa tersimpan di perangkat ini.'),
          style: const TextStyle(fontSize: 11),
        ),
        if (AppLanguage.instance.storageFailed) ...[
          const SizedBox(height: 8),
          FinanceError(
            tr('Bahasa berubah, tetapi belum dapat disimpan. Coba lagi.'),
            onRetry: () =>
                AppLanguage.instance.select(AppLanguage.instance.selected),
          ),
        ],
        _heading(tr("Privasi dan keamanan")),
        RantauPressSurface(
          onTap: _privacy,
          borderRadius: BorderRadius.circular(18),
          child: InsightPanel(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const FinanceIcon('shield'),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr("Privasi dan keamanan"),
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr("Informasi perlindungan data"),
                        style: TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 20),
          FinanceError(_error!, onRetry: _load),
        ],
        const SizedBox(height: 40),
        FinanceAction(
          label: tr("Simpan Preferensi"),
          busy: _busy,
          onPressed:
              widget.repository.preferencesEditable &&
                  !_loading &&
                  _error == null
              ? _save
              : null,
        ),
      ],
    );
  }
}
