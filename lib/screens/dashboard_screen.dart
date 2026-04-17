// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/finance_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/balance_card.dart';
import 'add_transaction_screen.dart';
import 'scan_receipt_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Consumer<FinanceProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.neonGreen),
            );
          }
          return CustomScrollView(
            slivers: [
              _buildAppBar(context, provider),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    BalanceCard(provider: provider)
                        .animate().fadeIn(duration: 400.ms).slideY(begin: 0.2),
                    const SizedBox(height: 20),
                    _buildQuickActions(context)
                        .animate().fadeIn(duration: 400.ms, delay: 100.ms),
                    const SizedBox(height: 20),
                    _buildExpenseChart(provider)
                        .animate().fadeIn(duration: 400.ms, delay: 200.ms),
                    const SizedBox(height: 20),
                    _buildCategoryBreakdown(provider)
                        .animate().fadeIn(duration: 400.ms, delay: 300.ms),
                    const SizedBox(height: 20),
                    _buildRecentTransactions(context, provider)
                        .animate().fadeIn(duration: 400.ms, delay: 400.ms),
                    const SizedBox(height: 80),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, FinanceProvider provider) {
    final monthFormat = DateFormat('MMMM yyyy', 'ru');
    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      backgroundColor: AppTheme.bg,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Finance Tracker',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              )),
          Text(monthFormat.format(provider.selectedMonth),
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w400,
              )),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded, color: AppTheme.textSecondary),
          onPressed: () {
            final m = provider.selectedMonth;
            provider.setMonth(DateTime(m.year, m.month - 1));
          },
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
          onPressed: () {
            final m = provider.selectedMonth;
            provider.setMonth(DateTime(m.year, m.month + 1));
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            icon: Icons.add_rounded,
            label: 'Добавить',
            gradient: const LinearGradient(
              colors: [Color(0xFF064E3B), Color(0xFF10B981)],
            ),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AddTransactionScreen())),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.document_scanner_rounded,
            label: 'Сканировать',
            gradient: const LinearGradient(
              colors: [Color(0xFFFF8C69), Color(0xFFE07A5F)],
            ),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ScanReceiptScreen())),
          ),
        ),
      ],
    );
  }

  Widget _buildExpenseChart(FinanceProvider provider) {
    final data = provider.getDailyExpenses(days: 14);
    final maxY = data.isEmpty ? 100.0
        : data.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Расходы за 14 дней',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              )),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY > 0 ? maxY / 3 : 100,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppTheme.cardBorder,
                    strokeWidth: 0.5,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: 3,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < data.length && idx % 3 == 0) {
                          return Text(
                            DateFormat('dd').format(data[idx].key),
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                            ),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.asMap().entries.map((e) =>
                        FlSpot(e.key.toDouble(), e.value.value)).toList(),
                    isCurved: true,
                    color: AppTheme.neonGreen,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.neonGreen.withOpacity(0.2),
                          AppTheme.neonGreen.withOpacity(0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
                minX: 0,
                maxX: (data.length - 1).toDouble(),
                minY: 0,
                maxY: maxY == 0 ? 100 : maxY * 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(FinanceProvider provider) {
    final cats = provider.expensesByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = provider.totalExpenses;

    if (cats.isEmpty) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('По категориям',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              )),
          const SizedBox(height: 12),
          ...cats.take(5).map((e) {
            final pct = total > 0 ? e.value / total : 0.0;
            final budgetLimit = provider.getBudgetLimit(e.key);
            final isOverBudget = budgetLimit != null && e.value > budgetLimit;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(
                          color: e.key.color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(e.key.icon, size: 14, color: e.key.color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(e.key.label,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 13,
                            )),
                      ),
                      if (isOverBudget)
                        const Icon(Icons.warning_rounded,
                            size: 14, color: AppTheme.neonPink),
                      const SizedBox(width: 4),
                      Text(
                        '₸${NumberFormat.compact().format(e.value)}',
                        style: TextStyle(
                          color: isOverBudget
                              ? AppTheme.neonPink
                              : AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct,
                      backgroundColor: AppTheme.cardBorder,
                      valueColor: AlwaysStoppedAnimation(
                        isOverBudget ? AppTheme.neonPink : e.key.color,
                      ),
                      minHeight: 4,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions(
      BuildContext context, FinanceProvider provider) {
    final recent = provider.recentTransactions;
    if (recent.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Последние операции',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                )),
            TextButton(
              onPressed: () {
                // Navigate to transactions
              },
              child: const Text('Все',
                  style: TextStyle(color: AppTheme.neonGreen, fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...recent.map((t) => TransactionTile(
          transaction: t,
          onDelete: () => context.read<FinanceProvider>().deleteTransaction(t.id),
        )),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppTheme.bg, size: 20),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(
                  color: AppTheme.bg,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                )),
          ],
        ),
      ),
    );
  }
}