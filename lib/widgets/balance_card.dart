// lib/widgets/balance_card.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../services/currency_service.dart';
import '../theme/app_theme.dart';

class BalanceCard extends StatelessWidget {
  final FinanceProvider provider;
  const BalanceCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<CurrencyService>();
    final ct  = context.ct;
    final balance    = provider.balance;
    final isPositive = balance >= 0;

    final gradientColors = isPositive
        ? (ct.isDark
        ? [const Color(0xFF0D2B1E), const Color(0xFF0F3426)]
        : [const Color(0xFFE8FFF3), const Color(0xFFD0F5E8)])
        : (ct.isDark
        ? [const Color(0xFF2B0D1A), const Color(0xFF340F1A)]
        : [const Color(0xFFFFECEF), const Color(0xFFFFD6DC)]);

    final accentColor = isPositive ? AppColors.neonGreen : AppColors.neonPink;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isPositive ? '● Профицит' : '● Дефицит',
              style: TextStyle(
                  color: accentColor, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            svc.format(balance.abs()),
            style: TextStyle(
              color: accentColor, fontSize: 36,
              fontWeight: FontWeight.w800, letterSpacing: -1,
            ),
          ),
          Text('Баланс месяца',
              style: TextStyle(color: ct.textSecondary, fontSize: 12)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: _BalanceStat(
              icon: Icons.arrow_downward_rounded,
              label: 'Доходы',
              amount: svc.format(provider.totalIncome),
              color: AppColors.incomeColor,
            )),
            Container(width: 1, height: 40, color: ct.borderColor),
            Expanded(child: _BalanceStat(
              icon: Icons.arrow_upward_rounded,
              label: 'Расходы',
              amount: svc.format(provider.totalExpenses),
              color: AppColors.expenseColor,
              alignRight: true,
            )),
          ]),
        ],
      ),
    );
  }
}

class _BalanceStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String amount;
  final Color color;
  final bool alignRight;

  const _BalanceStat({
    required this.icon, required this.label,
    required this.amount, required this.color,
    this.alignRight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: alignRight ? 16 : 0, right: alignRight ? 0 : 16),
      child: Column(
        crossAxisAlignment:
        alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
            alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!alignRight) ...[
                Icon(icon, size: 12, color: color),
                const SizedBox(width: 4),
              ],
              Text(label,
                  style: TextStyle(color: context.ct.textSecondary, fontSize: 11)),
              if (alignRight) ...[
                const SizedBox(width: 4),
                Icon(icon, size: 12, color: color),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(amount,
              style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}