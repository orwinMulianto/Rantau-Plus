import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/transactions_api.dart';

class TransactionRow extends StatelessWidget {
  const TransactionRow({
    super.key,
    required this.item,
    this.onTap,
    this.neutral = false,
  });
  final FinanceTransaction item;
  final VoidCallback? onTap;
  final bool neutral;
  @override
  Widget build(BuildContext context) {
    final color = neutral
        ? AppColors.lightBlue
        : item.isIncome
        ? FinanceColors.mint
        : FinanceColors.yellow;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: color),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          child: Row(
            children: [
              FinanceIcon(
                financeCategoryIcon(item.categoryName),
                background: color,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${financeDate(item.date, short: true)} · ${item.categoryName}',
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${item.isIncome ? '+' : '−'} ${formatRupiah(item.amount)}',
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
    );
  }
}
