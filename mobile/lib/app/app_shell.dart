import 'package:flutter/material.dart';

import '../core/network/rantau_api.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/brand.dart';
import '../core/widgets/coming_soon.dart';
import '../features/ai_companion/presentation/companion_sheet.dart';
import '../features/auth/data/auth_api.dart';
import '../features/dashboard/data/finance_summary_api.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/financial_setup/data/financial_setup_api.dart';
import '../features/financial_setup/presentation/financial_setup_page.dart';
import '../features/profile/presentation/profile_page.dart';

/// Kerangka aplikasi setelah masuk atau dalam mode demo: empat tab dan
/// tombol Catat di tengah navigasi bawah.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.api,
    required this.authApi,
    required this.summaryApi,
    required this.demo,
    required this.onExitDemo,
  });

  final RantauApi api;
  final AuthApi authApi;
  final FinanceSummaryApi summaryApi;
  final bool demo;
  final VoidCallback onExitDemo;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final _setupApi = FinancialSetupApi(widget.api);
  int _tab = 0;

  /// Tab dibangun saat pertama dibuka, lalu dipertahankan.
  final _visited = <int>{0};

  void _select(int tab) => setState(() {
    _tab = tab;
    _visited.add(tab);
  });

  Future<void> _askSignIn(String message) async {
    final signIn = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: RantauMascot(width: 96)),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Masuk atau daftar'),
              ),
            ],
          ),
        ),
      ),
    );
    if (signIn == true) widget.onExitDemo();
  }

  Future<void> _openSetup(BuildContext context) async {
    if (widget.demo) {
      return _askSignIn('Masuk untuk mengisi Financial Setup milikmu sendiri.');
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => FinancialSetupPage(api: _setupApi),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan keuangan disimpan.')),
      );
    }
  }

  Future<bool?> _openCompanion(BuildContext context) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (context) => CompanionSheet(
          api: widget.api,
          // Keluar dari demo menutup lembar ini dan membuka layar Masuk.
          signIn: (context) async {
            widget.onExitDemo();
            return false;
          },
        ),
      );

  void _record() {
    if (widget.demo) {
      _askSignIn('Masuk untuk mencatat pemasukan dan pengeluaranmu.');
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RantauMascot(width: 96),
              SizedBox(height: 16),
              Text(
                'Catat Cepat segera hadir. Untuk sekarang, perbarui saldo '
                'lewat Financial Setup.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _page(int tab) => switch (tab) {
    0 => DashboardPage(
      loadSummary: widget.demo ? widget.summaryApi.fetch : _setupApi.summary,
      isDemo: () => widget.demo,
      openSetup: _openSetup,
      openCompanion: _openCompanion,
    ),
    1 => const ComingSoonPage(
      title: 'Transaksi',
      message: 'Riwayat, pencarian, dan catatan transaksi sedang disiapkan.',
    ),
    2 => const ComingSoonPage(
      title: 'Rencana',
      message: 'Daftar tagihan dan pengingat sedang disiapkan.',
    ),
    _ => ProfilePage(
      api: widget.api,
      authApi: widget.authApi,
      demo: widget.demo,
      onExitDemo: widget.onExitDemo,
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          for (var tab = 0; tab < 4; tab++)
            _visited.contains(tab) ? _page(tab) : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        current: _tab,
        onSelect: _select,
        onRecord: _record,
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.current,
    required this.onSelect,
    required this.onRecord,
  });

  final int current;
  final ValueChanged<int> onSelect;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    Widget item(int tab, IconData icon, IconData selectedIcon, String label) =>
        _NavItem(
          icon: current == tab ? selectedIcon : icon,
          label: label,
          selected: current == tab,
          onTap: () => onSelect(tab),
        );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.embunPagi)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Row(
            children: [
              item(0, Icons.home_outlined, Icons.home, 'Beranda'),
              item(1, Icons.swap_horiz, Icons.swap_horiz, 'Transaksi'),
              Expanded(child: _RecordButton(onTap: onRecord)),
              item(
                2,
                Icons.calendar_today_outlined,
                Icons.calendar_today,
                'Rencana',
              ),
              item(3, Icons.person_outline, Icons.person, 'Profil'),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.ombakTua : AppColors.kabutBaja;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkResponse(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Catat',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Transform.translate(
              offset: const Offset(0, -16),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.langitRantau,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33126A7E),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 30),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -12),
              child: const Text(
                'Catat',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.langitRantau,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
