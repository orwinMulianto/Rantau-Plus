import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/risk_status_style.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../../core/widgets/rantau_surfaces.dart';
import '../../transactions/data/transactions_api.dart';
import '../../transactions/presentation/transaction_row.dart';
import '../data/home_controller.dart';

class HomeDashboardPage extends StatelessWidget {
  const HomeDashboardPage({
    super.key,
    required this.controller,
    required this.onTransactions,
    required this.onRecord,
    required this.onFood,
    required this.onCompanion,
    required this.onDailyLimit,
    required this.onRunway,
    required this.onSimulation,
    required this.onPlans,
    required this.onSetup,
    required this.onTransaction,
  });
  final HomeController controller;
  final VoidCallback onTransactions,
      onRecord,
      onFood,
      onCompanion,
      onDailyLimit,
      onRunway,
      onSimulation,
      onPlans,
      onSetup;
  final ValueChanged<FinanceTransaction> onTransaction;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final summary = controller.summary;
        return FinancePage(
          onRefresh: controller.load,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SvgPicture.asset(
                'assets/branding/auth_wordmark.svg',
                width: 120,
                height: 34,
                semanticsLabel: 'Rantau+',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              controller.name == null
                  ? tr("Halo, Teman Rantau")
                  : tr("Halo, {p0}", [controller.name]),
              style: financeHeading(context),
            ),
            const SizedBox(height: 8),
            Text(
              tr("Yuk, lihat kondisi keuanganmu hari ini."),
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            if (controller.profileError != null)
              TextButton(
                onPressed: controller.load,
                child: Text(tr("Nama akun belum dimuat · Coba lagi")),
              ),
            const SizedBox(height: 24),
            if (controller.busy && summary == null)
              Padding(
                padding: EdgeInsets.all(48),
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: tr("Memuat keuangan"),
                  ),
                ),
              )
            else if (controller.error != null)
              FinanceError(controller.error!, onRetry: controller.load)
            else if (summary == null)
              FinanceEmpty(
                title: tr("Siapkan keuanganmu dulu"),
                message: tr(
                  "Atur saldo aktual dan periode untuk melihat ringkasan keuangan.",
                ),
                actionLabel: tr("Atur Keuangan"),
                onAction: onSetup,
              )
            else ...[
              _BalanceCard(amount: summary.availableFunds),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cards = [
                    _MetricCard(
                      key: const Key('home-daily-metric'),
                      title: tr("Batas Harian"),
                      value: formatRupiah(
                        summary.dailyLimit ?? summary.safeToSpendDaily,
                      ),
                      onTap: onDailyLimit,
                    ),
                    _MetricCard(
                      key: const Key('home-runway-metric'),
                      title: 'Runway',
                      value: summary.runwayDays == null
                          ? '—'
                          : tr("{p0} hari", [
                              formatDecimal(summary.runwayDays!),
                            ]),
                      onTap: onRunway,
                      status: summary.riskStatus,
                    ),
                  ];
                  if (constraints.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(14) > 21) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        cards[0],
                        const SizedBox(height: 12),
                        cards[1],
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 14),
                      Expanded(child: cards[1]),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(
                tr("Pemasukan berikutnya {p0} · {p1} hari lagi", [
                  financeDate(summary.nextIncomeDate),
                  summary.remainingDays,
                ]),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              _ConditionPanel(
                status: summary.riskStatus,
                runway: summary.runwayDays,
                days: summary.remainingDays,
                onSimulation: onSimulation,
                onRecord: onRecord,
              ),
              const SizedBox(height: 16),
              _ShortcutCard(
                key: const Key('home-shortcut-ai'),
                title: tr("Butuh teman diskusi?"),
                description: tr("Tanya AI Rantau tentang kondisi uangmu."),
                link: tr("Tanya AI"),
                onTap: onCompanion,
                color: FinanceColors.cyanPanel,
                illustration: 'ai_bird.svg',
              ),
              const SizedBox(height: 16),
              _ShortcutCard(
                key: const Key('home-shortcut-food'),
                title: tr("Lagi Nyari Makanan Murah?"),
                description: tr(
                  "Cek tempat makan sesuai anggaran di sekitarmu.",
                ),
                link: tr("Cari Resto"),
                onTap: onFood,
                color: AppColors.orange,
                illustration: 'food_mascot.png',
              ),
              const SizedBox(height: 56),
              _SectionHeading(tr("Kewajiban Terdekat"), onAll: onPlans),
              const SizedBox(height: 16),
              if (controller.obligationsError != null)
                FinanceError(
                  controller.obligationsError!,
                  onRetry: controller.load,
                )
              else if (controller.obligations.isEmpty)
                Text(
                  tr("Belum ada kewajiban yang belum lunas."),
                  style: TextStyle(fontSize: 12),
                )
              else
                for (final item in controller.obligations.take(2)) ...[
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: AppColors.lightBlue),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onPlans,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            FinanceIcon(financeCategoryIcon(item.name)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.dueDate == null
                                        ? tr("Akhir periode")
                                        : tr("Jatuh tempo {p0}", [
                                            financeDate(
                                              item.dueDate!,
                                              short: true,
                                            ),
                                          ]),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                formatRupiah(item.amount),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 24),
              _SectionHeading(tr("Histori Transaksi"), onAll: onTransactions),
              const SizedBox(height: 16),
              if (controller.historyError != null)
                FinanceError(
                  controller.historyError!,
                  onRetry: controller.refreshHistory,
                )
              else if (controller.recent.isEmpty)
                FinanceEmpty(
                  title: tr("Belum ada transaksi, nih!"),
                  message: tr(
                    "Catat pengeluaran pertamamu supaya laporan dan estimasi semakin akurat.",
                  ),
                  actionLabel: tr("Catat Transaksi"),
                  onAction: onRecord,
                )
              else
                for (final item in controller.recent.take(2)) ...[
                  TransactionRow(item: item, onTap: () => onTransaction(item)),
                  const SizedBox(height: 12),
                ],
            ],
          ],
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.amount});
  final int amount;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(
        color: AppColors.primary,
        child: Stack(
          children: [
            Positioned(
              right: 24,
              top: 25,
              child: SvgPicture.asset(
                'assets/finance/sun.svg',
                width: 39,
                height: 39,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              right: -85,
              bottom: -83,
              child: SvgPicture.asset(
                'assets/finance/wave_back.svg',
                width: 158,
                height: 158,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              right: -2,
              bottom: -128,
              child: SvgPicture.asset(
                'assets/finance/wave_front.svg',
                width: 158,
                height: 158,
                excludeFromSemantics: true,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(right: 42),
                    child: Text(
                      tr("Dana Tersedia"),
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 16,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    formatRupiah(amount),
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 32,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr(
                      "Uang yang bisa digunakan setelah menyisihkan kewajiban dan cadangan.",
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.onTap,
    this.status,
  });
  final String title, value;
  final VoidCallback onTap;
  final String? status;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    // Sama untuk kedua kartu; tidak bergantung pada panjang isi kartu.
    final extra = (textScale - 1).clamp(0.0, double.infinity);
    final risk = status == null ? null : RiskStatusStyle.of(status!);
    return SizedBox(
      height: 156 + 92 * extra,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: FinanceColors.shadow,
              blurRadius: 7,
              offset: Offset(1, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.lightBlue),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38 + 28 * extra,
                    child: risk == null
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              tr("Lihat detail →"),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        : RantauInsetSurface(
                            color: risk.background,
                            borderRadius: BorderRadius.circular(12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Center(
                              child: Text(
                                risk.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: risk.foreground,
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
      ),
    );
  }
}

class _ConditionPanel extends StatelessWidget {
  const _ConditionPanel({
    required this.status,
    required this.runway,
    required this.days,
    required this.onSimulation,
    required this.onRecord,
  });
  final String status;
  final double? runway;
  final int days;
  final VoidCallback onSimulation, onRecord;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final style = RiskStatusStyle.of(status);
    final (background, foreground, description) = switch (status) {
      'AMAN' => (
        FinanceColors.mintPanel,
        const Color(0xFF00815F),
        tr("Dana diperkirakan mencukupi hingga akhir periode."),
      ),
      'WASPADA' => (
        FinanceColors.yellowPanel,
        const Color(0xFF947000),
        tr(
          "Perhatikan pola belanjamu agar dana cukup sampai pemasukan berikutnya.",
        ),
      ),
      'BERISIKO' => (
        FinanceColors.redPanel,
        const Color(0xFFA82329),
        tr("Pola belanjamu diperkirakan membuat dana cepat habis."),
      ),
      _ => (
        FinanceColors.cyanPanel,
        AppColors.primary,
        tr(
          "Tambah riwayat pengeluaran agar sistem bisa mengestimasi rata-rata belanjamu.",
        ),
      ),
    };
    return RantauInsetSurface(
      key: const Key('home-risk-panel'),
      color: background,
      shadowColor: foreground.withValues(alpha: .22),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("Kondisi keuangan"),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            style.label,
            style: financeHeading(
              context,
            ).copyWith(fontSize: 28, color: foreground),
          ),
          const SizedBox(height: 6),
          Text(description, style: const TextStyle(fontSize: 12, height: 1.5)),
          if (runway != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                tr("Cukup {p0} hari · target {p1} hari", [
                  formatDecimal(runway!),
                  days,
                ]),
                style: const TextStyle(fontSize: 12, height: 1.5),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: status == 'BELUM_CUKUP_DATA' ? onRecord : onSimulation,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
              ),
              child: Text(
                status == 'BELUM_CUKUP_DATA'
                    ? tr("Catat Transaksi")
                    : tr("Lihat simulasi"),
                style: const TextStyle(
                  fontSize: 12,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    super.key,
    required this.title,
    required this.description,
    required this.link,
    required this.onTap,
    required this.color,
    required this.illustration,
  });
  final String title, description, link, illustration;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final ai = illustration.endsWith('.svg');
    Widget decoration(String name, double size) => SvgPicture.asset(
      'assets/finance/$name.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    return RantauPressSurface(
      onTap: onTap,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (ai) ...[
              Positioned(
                right: 24,
                top: 6,
                child: decoration('shortcut_sun', 21.846),
              ),
              Positioned(
                right: -21,
                bottom: -12,
                child: decoration('shortcut_wave_back', 88.506),
              ),
              Positioned(
                right: 37,
                bottom: -57,
                child: decoration('shortcut_wave_front', 88.506),
              ),
            ] else ...[
              Positioned(
                right: 34,
                bottom: -31,
                child: decoration('food_wave_back', 88.506),
              ),
              Positioned(
                right: -45,
                bottom: -40,
                child: decoration('food_wave_front', 88.506),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 75,
                    height: 75,
                    child: ai
                        ? Center(
                            child: Transform.rotate(
                              angle: -.1904,
                              child: SvgPicture.asset(
                                'assets/finance/$illustration',
                                width: 77.17,
                                height: 51.612,
                                excludeFromSemantics: true,
                              ),
                            ),
                          )
                        : Image.asset(
                            'assets/finance/$illustration',
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            link,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title, {required this.onAll});
  final String title;
  final VoidCallback onAll;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontSize: 18),
          ),
        ),
        TextButton(
          onPressed: onAll,
          child: Text(
            tr("Lihat Semuanya"),
            style: TextStyle(
              fontSize: 12,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}
