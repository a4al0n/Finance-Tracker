// lib/widgets/transaction_tile.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/currency_service.dart';
import '../theme/app_theme.dart';

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key, required this.transaction,
    this.onDelete, this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ct  = context.ct;
    final svc = context.watch<CurrencyService>();
    final t   = transaction;
    final isIncome    = t.type == TransactionType.income;
    final amountColor = isIncome ? AppColors.incomeColor : AppColors.expenseColor;
    final dateFormat  = DateFormat('dd MMM', 'ru');

    return Dismissible(
      key: Key(t.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.neonPink.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.neonPink),
      ),
      onDismissed: (_) => onDelete?.call(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: ct.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ct.borderColor, width: 0.5),
          ),
          child: Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: t.category.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(t.category.icon, size: 18, color: t.category.color),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ct.textPrimary,
                      fontWeight: FontWeight.w500, fontSize: 13,
                    )),
                const SizedBox(height: 2),
                Row(children: [
                  Text(t.category.label,
                      style: TextStyle(color: ct.textMuted, fontSize: 11)),
                  if (t.receiptImagePath != null) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.receipt_long_rounded,
                        size: 10, color: AppColors.neonBlue),
                  ],
                ]),
              ],
            )),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIncome ? '+' : '-'}${svc.format(t.amount, compact: true)}',
                  style: TextStyle(
                      color: amountColor, fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 2),
                if (svc.displayCurrency != Currency.kzt)
                  Text('₸${t.amount.toStringAsFixed(0)}',
                      style: TextStyle(color: ct.textMuted, fontSize: 10)),
                Text(dateFormat.format(t.date),
                    style: TextStyle(color: ct.textMuted, fontSize: 11)),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}