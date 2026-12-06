import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Keeps long, paginated histories lazy; only visible rows are laid out.
class FinanceListPage extends StatelessWidget {
  const FinanceListPage({
    super.key,
    required this.header,
    required this.itemCount,
    required this.itemBuilder,
    required this.onRefresh,
    this.footer = const [],
  });
  final List<Widget> header;
  final List<Widget> footer;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.background,
    child: SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final base = constraints.maxWidth < 360 ? 20.0 : 32.0;
          final centered = (constraints.maxWidth - 430) / 2;
          final inset = centered > base ? centered : base;
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(inset, 32, inset, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: header,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  sliver: SliverList.builder(
                    itemCount: itemCount,
                    itemBuilder: itemBuilder,
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, 32),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: footer,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
