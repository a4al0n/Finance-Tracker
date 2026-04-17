// lib/screens/reports_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/finance_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../services/export_service.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        title: const Text('Отчёты'),
        actions: [
          Consumer<FinanceProvider>(
            builder: (ctx, provider, _) => PopupMenuButton<String>(
              icon: const Icon(Icons.download_rounded, color: AppTheme.neonGreen),
              color: AppTheme.card,
              onSelected: (v) async {
                final month = provider.selectedMonth;
                final txs = provider.monthTransactions;
                final income = provider.totalIncome;
                final expenses = provider.totalExpenses;
                final byCat = provider.expensesByCategory;

                if (v == 'pdf') {
                  await ExportService.exportToPdf(
                    transactions: txs,
                    month: month,
                    totalIncome: income,
                    totalExpenses: expenses,
                    byCategory: byCat,
                  );
                } else {
                  await ExportService.exportToExcel(
                    transactions: txs,
                    month: month,
                    totalIncome: income,
                    totalExpenses: expenses,
                    byCategory: byCat,
                  );
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'pdf',
                  child: Row(children: [
                    Icon(Icons.picture_as_pdf_rounded,
                        color: AppTheme.neonPink, size: 18),
                    SizedBox(width: 8),
                    Text('Экспорт PDF',
                        style: TextStyle(color: AppTheme.textPrimary)),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'excel',
                  child: Row(children: [
                    Icon(Icons.table_chart_rounded,
                        color: AppTheme.neonGreen, size: 18),
                    SizedBox(width: 8),
                    Text('Экспорт Excel',
                        style: TextStyle(color: AppTheme.textPrimary)),
                  ]),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Consumer<FinanceProvider>(
        builder: (ctx, provider, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildMonthlyTrend(provider),
            const SizedBox(height: 20),
            _buildPieChart(provider),
            const SizedBox(height: 20),
            _buildBudgetSection(context, provider),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyTrend(FinanceProvider provider) {
    final data = provider.getMonthlyTrend(months: 6);
    final maxY = data.isEmpty ? 100.0
        : data.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return _Section(
      title: 'Тренд расходов',
      child: SizedBox(
        height: 140,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxY == 0 ? 100 : maxY * 1.2,
            barTouchData: BarTouchData(enabled: false),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx >= 0 && idx < data.length) {
                      return Text(
                        DateFormat('MMM', 'ru').format(data[idx].key),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                  reservedSize: 20,
                ),
              ),
            ),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: data.asMap().entries.map((e) => BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: e.value.value,
                  width: 18,
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(
                    colors: [AppTheme.neonGreen, AppTheme.neonBlue],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ],
            )).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart(FinanceProvider provider) {
    final cats = provider.expensesByCategory;
    if (cats.isEmpty) return const SizedBox();
    final total = provider.totalExpenses;

    return _Section(
      title: 'Распределение расходов',
      child: Row(
        children: [
          SizedBox(
            width: 120, height: 120,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 30,
                sections: cats.entries.map((e) => PieChartSectionData(
                  value: e.value,
                  color: e.key.color,
                  radius: 30,
                  showTitle: false,
                )).toList(),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: cats.entries.map((e) {
                final pct = total > 0
                    ? (e.value / total * 100).toStringAsFixed(0)
                    : '0';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                          color: e.key.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(e.key.label,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                            )),
                      ),
                      Text('$pct%',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetSection(BuildContext context, FinanceProvider provider) {
    return _Section(
      title: 'Бюджеты',
      action: TextButton(
        onPressed: () => _showSetBudgetDialog(context, provider),
        child: const Text('Настроить',
            style: TextStyle(color: AppTheme.neonGreen, fontSize: 12)),
      ),
      child: Column(
        children: ExpenseCategory.values.map((cat) {
          final limit = provider.getBudgetLimit(cat);
          final spent = provider.expensesByCategory[cat] ?? 0;
          final progress = provider.getBudgetProgress(cat);
          final isOver = limit != null && spent > limit;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(cat.icon, size: 14, color: cat.color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(cat.label,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                          )),
                    ),
                    Text(
                      limit != null
                          ? '₸${spent.toStringAsFixed(0)} / ₸${limit.toStringAsFixed(0)}'
                          : '₸${spent.toStringAsFixed(0)} — без лимита',
                      style: TextStyle(
                        color: isOver ? AppTheme.neonPink : AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: limit != null ? progress : 0,
                    backgroundColor: AppTheme.cardBorder,
                    valueColor: AlwaysStoppedAnimation(
                      isOver ? AppTheme.neonPink : cat.color,
                    ),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showSetBudgetDialog(BuildContext context, FinanceProvider provider) {
    ExpenseCategory? selectedCat;
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.card,
          title: const Text('Установить бюджет',
              style: TextStyle(color: AppTheme.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<ExpenseCategory>(
                value: selectedCat,
                dropdownColor: AppTheme.card,
                hint: const Text('Категория',
                    style: TextStyle(color: AppTheme.textMuted)),
                isExpanded: true,
                items: ExpenseCategory.values.map((c) => DropdownMenuItem(
                  value: c,
                  child: Row(children: [
                    Icon(c.icon, size: 14, color: c.color),
                    const SizedBox(width: 8),
                    Text(c.label,
                        style: const TextStyle(color: AppTheme.textPrimary)),
                  ]),
                )).toList(),
                onChanged: (c) => setState(() => selectedCat = c),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Лимит (₸)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена',
                  style: TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedCat == null) return;
                final v = double.tryParse(ctrl.text);
                if (v == null || v <= 0) return;
                await provider.setBudget(category: selectedCat!, limit: v);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;

  const _Section({required this.title, required this.child, this.action});

  @override
  Widget build(BuildContext context) {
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
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    )),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}