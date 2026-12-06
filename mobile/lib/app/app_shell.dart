import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';

import '../core/widgets/rantau_bottom_bar.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.dashboardBuilder,
    required this.openRecord,
  });

  final Widget Function(int refreshRevision) dashboardBuilder;
  final Future<bool> Function(BuildContext context) openRecord;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  int _refreshRevision = 0;
  bool _openingRecord = false;

  void _selectDestination(int index) {
    if (index == _currentIndex) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _currentIndex = index;
    });
  }

  Future<void> _openRecord() async {
    if (_openingRecord) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _openingRecord = true;
    });

    var refreshDashboard = false;

    try {
      refreshDashboard = await widget.openRecord(context);
    } finally {
      if (mounted) {
        setState(() {
          _openingRecord = false;

          if (refreshDashboard) {
            _refreshRevision++;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final pages = [
      widget.dashboardBuilder(_refreshRevision),
      FeaturePlaceholderPage(title: tr("Transaksi")),
      const SizedBox.shrink(),
      FeaturePlaceholderPage(title: tr("Rencana")),
      FeaturePlaceholderPage(title: tr("Profil")),
    ];

    return PopScope<Object?>(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != 0) {
          _selectDestination(0);
        }
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            IndexedStack(
              index: _currentIndex,
              children: List.generate(pages.length, (index) {
                final active = index == _currentIndex;

                return TickerMode(
                  enabled: active,
                  child: ExcludeFocus(excluding: !active, child: pages[index]),
                );
              }),
            ),
            if (_openingRecord)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  semanticsLabel: tr("Memeriksa pengaturan keuangan"),
                ),
              ),
          ],
        ),
        bottomNavigationBar: RantauBottomBar(
          currentIndex: _currentIndex,
          onDestinationSelected: _selectDestination,
          onRecord: _openRecord,
        ),
      ),
    );
  }
}

class FeaturePlaceholderPage extends StatelessWidget {
  const FeaturePlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              tr("Halaman {p0} belum tersedia.", [title]),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
  }
}
