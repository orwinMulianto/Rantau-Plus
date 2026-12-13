import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:rantau_plus/core/format/finance_format.dart';
import 'package:rantau_plus/core/format/finance_dates.dart';
import 'package:rantau_plus/core/widgets/finance_widgets.dart';
import 'package:rantau_plus/core/widgets/auth_widgets.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary.dart';
import '../data/financial_onboarding_api.dart';
import '../data/financial_setup_api.dart';
import 'financial_onboarding_widgets.dart';
import 'obligation_editor.dart';

class FinancialOnboardingPage extends StatefulWidget {
  const FinancialOnboardingPage({
    super.key,
    required this.api,
    required this.data,
    required this.onComplete,
    required this.onExit,
    this.initialStep = -1,
    this.initialPreview,
  }) : assert(initialStep >= -1 && initialStep <= 3);
  final FinancialOnboardingApi api;
  final FinancialOnboardingContext data;
  final VoidCallback onComplete;
  final VoidCallback onExit;

  /// Allows the separate visual gallery to open an individual step.
  /// Normal authentication always starts at -1 and obtains previews from API.
  final int initialStep;
  final FinanceSummary? initialPreview;
  @override
  State<FinancialOnboardingPage> createState() =>
      _FinancialOnboardingPageState();
}

class _FinancialOnboardingPageState extends State<FinancialOnboardingPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _opening;
  late final TextEditingController _reserve;
  late final TextEditingController _date;
  late final List<SetupObligation> _items;
  int _step = -1;
  int? _duration = 20;
  DateTime? _customIncome;
  bool _busy = false;
  bool _submitted = false;
  bool _confirmingExit = false;
  int _revision = 0;
  int? _previewRevision;
  SetupDraft? _previewDraft;
  FinanceSummary? _summary;
  String? _error;

  DateTime get _today => widget.data.today;
  DateTime get _income =>
      _customIncome ??
      DateTime(_today.year, _today.month, _today.day + (_duration ?? 20));

  @override
  void initState() {
    super.initState();
    final setup = widget.data.setup;
    _step = widget.initialStep;
    _opening = TextEditingController(
      text: setup?.openingBalance.toString() ?? '',
    );
    _reserve = TextEditingController(
      text: setup?.reserveAmount.toString() ?? '0',
    );
    _customIncome = setup == null ? null : DateTime.parse(setup.nextIncomeDate);
    _items = List.of(setup?.obligations ?? widget.data.carryOver);
    _date = TextEditingController(text: displayDate(dateKey(_income)));
    if (_step == 3) {
      if (setup == null || widget.initialPreview == null) {
        throw ArgumentError('Opening step 4 requires its draft and preview.');
      }
      _previewDraft = setup;
      _summary = widget.initialPreview;
      _previewRevision = _revision;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Localizations.maybeLocaleOf(context);
    _date.text = displayDate(dateKey(_income));
  }

  @override
  void dispose() {
    _opening.dispose();
    _reserve.dispose();
    _date.dispose();
    super.dispose();
  }

  void _invalidate() {
    _revision++;
    _previewRevision = null;
    _previewDraft = null;
    _summary = null;
    _error = null;
  }

  void _changed(String _) => setState(_invalidate);

  Future<void> _back() async {
    if (_busy || _confirmingExit) return;
    if (_step < 0) {
      if (_revision > 0) {
        _confirmingExit = true;
        final leave = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(tr("Keluar dari pengaturan?")),
            content: Text(
              tr(
                "Isian belum disimpan. Kamu dapat melanjutkan pengaturan sekarang.",
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(tr("Lanjutkan Pengaturan")),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(tr("Keluar")),
              ),
            ],
          ),
        );
        _confirmingExit = false;
        if (!mounted || leave != true) return;
      }
      widget.onExit();
      return;
    }
    setState(() {
      _step--;
      _submitted = false;
      _error = null;
    });
  }

  Future<void> _pickIncome() async {
    if (_busy) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _income,
      firstDate: DateTime(_today.year, _today.month, _today.day + 1),
      lastDate: DateTime(_today.year + 10, _today.month, _today.day),
      helpText: tr("Tanggal pemasukan berikutnya"),
      cancelText: tr("Batal"),
      confirmText: tr("Pilih"),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customIncome = picked;
      _duration = null;
      _date.text = displayDate(dateKey(picked));
      _invalidate();
    });
  }

  Future<void> _editObligation([int? index]) async {
    if (_busy || (index == null && _items.length >= 50)) return;
    final result = await showModalBottomSheet<SetupObligation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ObligationEditor(
        today: _today,
        incomeDate: _income,
        initial: index == null ? null : _items[index],
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (index == null) {
        _items.add(result);
      } else {
        _items[index] = result;
      }
      _invalidate();
    });
  }

  Future<void> _deleteObligation(int index) async {
    if (_busy) return;
    final remove = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr("Hapus kewajiban?")),
        content: Text(
          tr("{p0} akan dikeluarkan dari rencana ini.", [_items[index].name]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr("Batal")),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr("Hapus")),
          ),
        ],
      ),
    );
    if (remove != true || !mounted) return;
    setState(() {
      _items.removeAt(index);
      _invalidate();
    });
  }

  SetupDraft _draft() => SetupDraft(
    openingBalance: int.parse(_opening.text),
    nextIncomeDate: dateKey(_income),
    reserveAmount: int.parse(_reserve.text),
    obligations: List.unmodifiable(_items),
  );

  Future<void> _next() async {
    if (_busy) return;
    if (_step == -1) {
      setState(() => _step = 0);
      return;
    }
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    if (_step < 2) {
      setState(() {
        _step++;
        _submitted = false;
      });
      return;
    }
    if (_items.any(
      (item) =>
          item.dueDate != null &&
          DateTime.parse(item.dueDate!).isAfter(_income),
    )) {
      setState(
        () => _error =
            'Ada kewajiban yang jatuh temponya melewati akhir periode. '
            'Ketuk kewajiban tersebut untuk memperbaikinya.',
      );
      return;
    }
    final draft = _draft();
    final revision = _revision;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final summary = await widget.api.preview(draft);
      if (!mounted || revision != _revision) return;
      setState(() {
        _summary = summary;
        _previewDraft = draft;
        _previewRevision = revision;
        _step = 3;
        _submitted = false;
      });
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy ||
        _previewDraft == null ||
        _previewRevision != _revision ||
        _summary == null ||
        _summary!.availableFunds < 0) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.api.save(_previewDraft!);

      if (!mounted) {
        return;
      }

      widget.onComplete();
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _busy = false;
        _error = authErrorMessage(error);
      });
    }
  }

  Widget _moneyField({
    required String label,
    required TextEditingController controller,
    required Key key,
  }) => RantauLabeledField(
    fieldKey: key,
    label: label,
    controller: controller,
    prefixText: 'Rp ',
    enabled: !_busy,
    showLabel: _step != 0,
    keyboardType: const TextInputType.numberWithOptions(signed: true),
    inputFormatters: setupMoneyFormatters(),
    validator: setupMoneyError,
    onChanged: _changed,
    textInputAction: TextInputAction.done,
  );

  List<Widget> _content() {
    switch (_step) {
      case -1:
        return [
          ExcludeSemantics(
            child: SvgPicture.asset(
              'assets/branding/setup_intro.svg',
              width: 318,
              height: 180,
            ),
          ),
          const SizedBox(height: 24),
          AuthHeading(
            tr("Siapkan Keuanganmu"),
            tr(
              "Mulai dari sisa uang yang benar-benar kamu miliki. Kami bantu mengatur agar cukup selama periode yang dipilih.",
            ),
          ),
          const SizedBox(height: 24),
          SetupInfoRow(
            icon: 'setup_wallet',
            title: tr("Catat saldo aktual"),
            subtitle: tr("Cash, bank, dan e-wallet digabung"),
          ),
          const SizedBox(height: 12),
          SetupInfoRow(
            icon: 'setup_calendar',
            title: tr("Rencanakan kebutuhan"),
            subtitle: tr("Tagihan dan dana cadangan"),
          ),
        ];
      case 0:
        return [
          Image.asset(
            'assets/branding/setup_balance.png',
            width: 318,
            height: 116,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 12),
          AuthHeading(
            tr("Berapa Saldo Awalmu?"),
            tr(
              "Masukkan jumlah sisa uang aktualmu saat ini, bukan total uang masuk bulan ini.",
            ),
          ),
          const SizedBox(height: 12),
          _moneyField(
            label: tr("Saldo Awal"),
            controller: _opening,
            key: const Key('setup-opening'),
          ),
          const SizedBox(height: 32),
          RantauNotice(
            tr(
              "Jumlahkan sisa cash, bank, dan e-wallet. Jangan masukkan uang yang sudah dibelanjakan.",
            ),
            title: tr("Satu Saldo Gabungan"),
          ),
        ];
      case 1:
        return [
          Image.asset(
            'assets/branding/setup_period.png',
            width: 318,
            height: 103,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 12),
          AuthHeading(
            tr("Atur Periode Keuangan"),
            tr(
              "Jika pemasukan tidak teratur, tentukan berapa hari uangmu ingin bertahan.",
            ),
          ),
          const SizedBox(height: 32),
          Text(
            tr("Durasi perencanaan"),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final days in [7, 14, 20, 30]) ...[
                if (days != 7) const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text(
                        tr("{p0} hari", [days]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    labelStyle: const TextStyle(fontSize: 12),
                    labelPadding: EdgeInsets.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    selected: _duration == days,
                    showCheckmark: false,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() {
                            _duration = days;
                            _customIncome = null;
                            _date.text = displayDate(dateKey(_income));
                            _invalidate();
                          }),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 28),
          RantauLabeledField(
            fieldKey: const Key('setup-income-date'),
            label: tr("Tanggal pemasukan berikutnya (opsional)"),
            controller: _date,
            enabled: !_busy,
            readOnly: true,
            onTap: _pickIncome,
            validator: (_) => !_income.isAfter(_today)
                ? 'Tanggal harus setelah hari ini.'
                : null,
          ),
          const SizedBox(height: 24),
          RantauNotice(
            tr(
              "Jika belum tahu tanggal pemasukan, akhir periode mengikuti durasi yang dipilih.",
            ),
            title: tr("Sesuaikan Dengan Kondisimu"),
          ),
        ];
      case 2:
        return [
          AuthHeading(
            tr("Kewajiban & Dana Cadangan"),
            tr("Sisihkan kebutuhan yang wajib dibayar terlebih dahulu."),
          ),
          const SizedBox(height: 32),
          Text(
            tr("Kewajiban Rutin"),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 16),
          if (_items.isEmpty)
            RantauNotice(
              tr(
                "Belum ada kewajiban. Tambahkan tagihan yang belum dibayar, atau lanjutkan jika memang tidak ada.",
              ),
            ),
          for (var index = 0; index < _items.length; index++) ...[
            SetupInfoRow(
              icon: 'setup_receipt',
              leading: FinanceIcon(financeCategoryIcon(_items[index].name)),
              title: _items[index].name,
              subtitle: _items[index].dueDate == null
                  ? tr("Akhir periode")
                  : tr("Jatuh tempo {p0}", [
                      financeDate(_items[index].dueDate!, short: true),
                    ]),
              value: formatRupiah(_items[index].amount),
              onTap: _busy ? null : () => _editObligation(index),
              onDelete: _busy ? null : () => _deleteObligation(index),
            ),
            const SizedBox(height: 12),
          ],
          TextButton.icon(
            onPressed: _busy || _items.length >= 50
                ? null
                : () => _editObligation(),
            icon: const Icon(Icons.add),
            label: Text(
              _items.length >= 50
                  ? tr("Maksimal 50 kewajiban")
                  : tr("Tambah kewajiban"),
            ),
          ),
          const SizedBox(height: 24),
          _moneyField(
            label: tr("Dana Cadangan"),
            controller: _reserve,
            key: const Key('setup-reserve'),
          ),
          const SizedBox(height: 32),
          RantauNotice(
            tr("Kewajiban yang sudah dibayar tidak perlu dicadangkan lagi."),
            title: tr("Jangan Dihitung Dua Kali"),
          ),
        ];
      default:
        final summary = _summary!;
        final invalid = summary.availableFunds < 0;
        return [
          AuthHeading(
            invalid ? tr("Periksa Alokasi Dana") : tr("Ringkasan Keuanganmu"),
            invalid
                ? tr(
                    "Jumlah kewajiban dan cadangan melebihi dana yang tersedia.",
                  )
                : tr("Periksa angka sebelum mulai menggunakan RANTAU+."),
          ),
          const SizedBox(height: 32),
          SetupInfoRow(
            icon: 'setup_wallet',
            title: tr("Saldo Aktual"),
            subtitle: tr("Sisa dana gabungan"),
            value: formatRupiah(_previewDraft!.openingBalance),
          ),
          const SizedBox(height: 16),
          SetupInfoRow(
            icon: 'setup_receipt',
            title: tr("Kewajiban"),
            subtitle: tr("Belum lunas"),
            value: formatRupiah(summary.unpaidObligations),
          ),
          const SizedBox(height: 16),
          SetupInfoRow(
            icon: 'setup_shield',
            title: tr("Dana Cadangan"),
            subtitle: tr("Dana yang disisihkan"),
            value: formatRupiah(summary.reserve),
          ),
          const SizedBox(height: 24),
          if (invalid)
            RantauNotice(
              tr(
                "Dana tersedia {p0}. Kurangi kewajiban atau cadangan, atau periksa kembali saldo aktual.",
                [formatRupiah(summary.availableFunds)],
              ),
              title: tr("Alokasi Melebihi Saldo"),
              error: true,
            )
          else
            SetupAvailableCard(amount: formatRupiah(summary.availableFunds)),
          TextButton(
            onPressed: _busy ? null : _back,
            child: Text(tr("Ubah Alokasi")),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _back();
      },
      child: AuthPageScaffold(
        busy: _busy,
        onBack: _back,
        headerGap: _step < 0 ? 57 : 24,
        child: Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_step >= 0) ...[
                SetupProgress(step: _step + 1),
                const SizedBox(height: 12),
              ],
              ..._content(),
              if (_error != null) ...[
                const SizedBox(height: 20),
                RantauNotice(_error!, error: true),
              ],
              const SizedBox(height: 32),
              AuthPrimaryButton(
                buttonKey: const Key('setup-next'),
                label: _step == 3 ? tr("Simpan & Mulai") : tr("Lanjut"),
                busy: _busy,
                onPressed: _step != 3
                    ? _next
                    : _summary!.availableFunds < 0
                    ? null
                    : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
