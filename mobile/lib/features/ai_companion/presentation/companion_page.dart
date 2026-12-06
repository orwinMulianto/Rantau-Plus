import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/network/rantau_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../../core/widgets/rantau_surfaces.dart';
import '../../../core/widgets/rantau_text_form_field.dart';
import '../../dashboard/presentation/insight_widgets.dart';
import '../../transactions/data/transactions_api.dart';
import '../../transactions/presentation/transaction_row.dart';
import '../data/companion_api.dart';

class CompanionPage extends StatefulWidget {
  const CompanionPage({
    super.key,
    required this.api,
    required this.signIn,
    required this.onDaily,
    required this.onSetup,
    required this.onTransaction,
  });
  final RantauApi api;
  final Future<bool> Function(BuildContext) signIn;
  final VoidCallback onDaily, onSetup;
  final ValueChanged<FinanceTransaction> onTransaction;
  @override
  State<CompanionPage> createState() => _CompanionPageState();
}

class _CompanionPageState extends State<CompanionPage> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _form = GlobalKey<FormState>();
  final _turns =
      <
        ({String question, DateTime at, CompanionReply? reply, String? error})
      >[];
  bool _busy = false;
  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      } else {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _send(String text, {int? retry}) async {
    final question = text.trim();
    if (_busy || question.isEmpty || question.runes.length > 1000) return;
    if (!widget.api.signedIn) {
      if (!await widget.signIn(context) || !mounted) return;
    }
    final index = retry ?? _turns.length;
    final at = retry == null ? DateTime.now() : _turns[index].at;
    _focus.unfocus();
    setState(() {
      _busy = true;
      final pending = (question: question, at: at, reply: null, error: null);
      if (retry == null) {
        _turns.add(pending);
        _input.clear();
      } else {
        _turns[index] = pending;
      }
    });
    _scrollLatest();
    try {
      final reply = await CompanionReply.ask(widget.api, question);
      if (mounted) {
        setState(
          () => _turns[index] = (
            question: question,
            at: at,
            reply: reply,
            error: null,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _turns[index] = (
            question: question,
            at: at,
            reply: null,
            error: authErrorMessage(e),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _scrollLatest();
      }
    }
  }

  void _submit() {
    if (_form.currentState!.validate()) _send(_input.text);
  }

  Widget _suggestion(String text, VoidCallback action) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: RantauPressSurface(
      onTap: action,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12)),
      ),
    ),
  );
  Widget _intro() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 16),
      Image.asset(
        'assets/finance/ai_helper.png',
        width: 208,
        height: 208,
        cacheWidth: 640,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
      const SizedBox(height: 28),
      Text(
        tr("Ada yang bisa kubantu?"),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(
        tr(
          "Tanya kondisi uangmu atau cari cara mengatur pengeluaran dengan lebih tenang.",
        ),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 28),
      Text(tr("Coba Tanyakan"), style: TextStyle(fontSize: 13)),
      const SizedBox(height: 16),
      _suggestion(
        tr("Berapa batas belanjaku hari ini?"),
        () => _send(tr("Berapa batas belanjaku hari ini?")),
      ),
      _suggestion(tr("Periksa Safe-to-Spend"), widget.onDaily),
      _suggestion(tr("Atur ulang periode"), widget.onSetup),
    ],
  );
  Widget _offline(String error, int index) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Image.asset(
        'assets/finance/ai_offline.png',
        width: 208,
        height: 208,
        cacheWidth: 640,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
      const SizedBox(height: 24),
      Text(
        tr("Belum bisa terhubung"),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(
        tr(
          "Koneksi atau layanan AI sedang bermasalah. Data keuanganmu tetap tersimpan.",
        ),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 8),
      Text(
        error,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11),
      ),
      const SizedBox(height: 24),
      FinanceAction(
        label: tr("Coba Lagi"),
        onPressed: _busy
            ? null
            : () => _send(_turns[index].question, retry: index),
      ),
    ],
  );
  Widget _turn(int index) {
    final turn = _turns[index];
    final reply = turn.reply;
    if (turn.error != null) return _offline(turn.error!, index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Text(
            financeDate(dateKey(turn.at)),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            margin: const EdgeInsets.only(left: 40, bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: FinanceColors.shadow,
                  offset: Offset(0, 2),
                  blurRadius: 5,
                ),
              ],
            ),
            child: Text(turn.question, style: const TextStyle(fontSize: 12)),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: InsightPanel(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: SvgPicture.asset(
                    'assets/finance/ai_bird.svg',
                    width: 40,
                    height: 32,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reply?.title ??
                            (reply == null
                                ? tr("Sedang menyiapkan jawaban...")
                                : tr("Jawaban Rantau")),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        reply?.message ??
                            tr("Mengambil informasi keuangan yang diperlukan."),
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (reply != null) ...[
                        if (reply.details.isNotEmpty)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: EdgeInsets.zero,
                            expansionAnimationStyle: AnimationStyle(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                            ),
                            title: Text(
                              tr("Rincian keuangan"),
                              style: TextStyle(fontSize: 11),
                            ),
                            children: [
                              for (final d in reply.details)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '${tr(d.label)}: ${d.value}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        for (final action in reply.actions)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              action,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        if (reply.sources.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              tr("Sumber: {p0}", [reply.sources.join(' · ')]),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (reply == null)
          Semantics(
            label: tr("Menunggu jawaban AI"),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFECECEC),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          )
        else ...[
          if (reply.showDaily)
            RantauPressSurface(
              onTap: widget.onDaily,
              child: InsightPanel(
                color: FinanceColors.cyanPanel,
                child: Row(
                  children: [
                    SvgPicture.asset(
                      'assets/finance/ai_bird.svg',
                      width: 40,
                      height: 32,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr("Lihat Safe-To-Spend"),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr("Lihat rincian batas harianmu"),
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (reply.mode == 'setup_required')
            FinanceAction(label: tr("Atur periode"), onPressed: widget.onSetup),
          for (final suggestion in reply.suggestions)
            _suggestion(suggestion, () => _send(suggestion)),
          for (final tx in reply.transactions)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TransactionRow(
                item: tx,
                onTap: () => widget.onTransaction(tx),
              ),
            ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final padding = MediaQuery.sizeOf(context).width < 360 ? 20.0 : 32.0;
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 494),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(padding, 32, padding, 0),
                  child: FinanceHeader(
                    'AI Companion',
                    tr("Tanyakan tentang uang dan kebutuhanmu."),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.symmetric(horizontal: padding),
                    itemCount: _turns.isEmpty ? 1 : _turns.length,
                    itemBuilder: (_, index) =>
                        _turns.isEmpty ? _intro() : _turn(index),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(padding, 16, padding, 24),
                  child: Form(
                    key: _form,
                    child: RantauTextFormField(
                      key: const Key('companion-input'),
                      borderColor: AppColors.primary,
                      borderWidth: 3,
                      controller: _input,
                      focusNode: _focus,
                      enabled: !_busy,
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Tulis pertanyaan terlebih dahulu.'
                          : v!.runes.length > 1000
                          ? 'Pertanyaan maksimal 1000 karakter.'
                          : null,
                      inputFormatters: [LengthLimitingTextInputFormatter(1000)],
                      textInputAction: TextInputAction.send,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: tr("Tanyakan sesuatu..."),
                        hintStyle: const TextStyle(fontSize: 13),
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(15),
                          child: SvgPicture.asset(
                            'assets/finance/chat.svg',
                            width: 18,
                            height: 18,
                            excludeFromSemantics: true,
                          ),
                        ),
                        suffixIcon: IconButton(
                          tooltip: tr("Kirim pesan"),
                          onPressed: _busy ? null : _submit,
                          icon: SvgPicture.asset(
                            'assets/finance/send.svg',
                            width: 20,
                            height: 20,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
