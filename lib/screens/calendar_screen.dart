// lib/screens/calendar_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/finance_provider.dart';
import '../services/currency_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';

enum CalendarMode { day, month }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with SingleTickerProviderStateMixin {
  CalendarMode _mode = CalendarMode.month;
  DateTime _selectedDay = DateTime.now();
  DateTime _viewMonth = DateTime(DateTime.now().year, DateTime.now().month);
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() {
      setState(() => _mode =
      _tabCtrl.index == 0 ? CalendarMode.month : CalendarMode.day);
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        title: const Text('Финансовый календарь'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppTheme.neonGreen,
          indicatorWeight: 2,
          labelColor: AppTheme.neonGreen,
          unselectedLabelColor: AppTheme.textMuted,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Месяц'),
            Tab(text: 'День'),
          ],
        ),
      ),
      body: Consumer2<FinanceProvider, CurrencyService>(
        builder: (ctx, provider, svc, _) => TabBarView(
          controller: _tabCtrl,
          children: [
            _MonthView(
              provider: provider,
              svc: svc,
              viewMonth: _viewMonth,
              selectedDay: _selectedDay,
              onMonthChanged: (m) => setState(() => _viewMonth = m),
              onDayTapped: (d) {
                setState(() {
                  _selectedDay = d;
                  _mode = CalendarMode.day;
                });
                _tabCtrl.animateTo(1);
              },
            ),
            _DayView(
              provider: provider,
              svc: svc,
              selectedDay: _selectedDay,
              onDayChanged: (d) => setState(() => _selectedDay = d),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
//  MONTH VIEW
// ══════════════════════════════════════════════════════

class _MonthView extends StatelessWidget {
  final FinanceProvider provider;
  final CurrencyService svc;
  final DateTime viewMonth;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDayTapped;

  const _MonthView({
    required this.provider,
    required this.svc,
    required this.viewMonth,
    required this.selectedDay,
    required this.onMonthChanged,
    required this.onDayTapped,
  });

  List<Transaction> _txForMonth() => provider.transactions.where((t) =>
  t.date.year == viewMonth.year && t.date.month == viewMonth.month).toList();

  Map<int, _DayStats> _buildDayMap(List<Transaction> txs) {
    final map = <int, _DayStats>{};
    for (final t in txs) {
      final d = t.date.day;
      map.putIfAbsent(d, () => _DayStats());
      if (t.type == TransactionType.income) {
        map[d]!.income += t.amount;
      } else {
        map[d]!.expense += t.amount;
      }
      map[d]!.count++;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final txs = _txForMonth();
    final dayMap = _buildDayMap(txs);
    final totalIncome = txs
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final totalExpense = txs
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final balance = totalIncome - totalExpense;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Month navigator
        _MonthNavigator(
          month: viewMonth,
          onPrev: () => onMonthChanged(
              DateTime(viewMonth.year, viewMonth.month - 1)),
          onNext: () => onMonthChanged(
              DateTime(viewMonth.year, viewMonth.month + 1)),
        ),
        const SizedBox(height: 16),

        // Month summary cards
        _MonthSummaryRow(
          income: totalIncome,
          expense: totalExpense,
          balance: balance,
          svc: svc,
        ).animate().fadeIn(duration: 350.ms),

        const SizedBox(height: 16),

        // Calendar grid
        _CalendarGrid(
          month: viewMonth,
          dayMap: dayMap,
          selectedDay: selectedDay,
          onDayTapped: onDayTapped,
        ).animate().fadeIn(duration: 400.ms, delay: 80.ms),

        const SizedBox(height: 20),

        // Expense heatmap legend
        _HeatmapLegend(dayMap: dayMap),

        const SizedBox(height: 16),

        // Month breakdown by category
        _MonthCategoryBreakdown(txs: txs, svc: svc, total: totalExpense)
            .animate().fadeIn(duration: 400.ms, delay: 150.ms),

        const SizedBox(height: 16),

        // Daily avg & other stats
        _MonthStatsCard(
          txs: txs,
          income: totalIncome,
          expense: totalExpense,
          month: viewMonth,
          svc: svc,
        ).animate().fadeIn(duration: 400.ms, delay: 200.ms),

        const SizedBox(height: 80),
      ],
    );
  }
}

class _MonthNavigator extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _MonthNavigator(
      {required this.month, required this.onPrev, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final label = DateFormat('MMMM yyyy', 'ru').format(month);
    final isCurrentMonth = month.year == DateTime.now().year &&
        month.month == DateTime.now().month;
    return Row(
      children: [
        _NavBtn(icon: Icons.chevron_left_rounded, onTap: onPrev),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            children: [
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  )),
              if (isCurrentMonth)
                const Text('текущий месяц',
                    style: TextStyle(
                      color: AppTheme.neonGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    )),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _NavBtn(icon: Icons.chevron_right_rounded, onTap: onNext),
      ],
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Icon(icon, color: AppTheme.textSecondary, size: 20),
    ),
  );
}

class _MonthSummaryRow extends StatelessWidget {
  final double income;
  final double expense;
  final double balance;
  final CurrencyService svc;

  const _MonthSummaryRow({
    required this.income,
    required this.expense,
    required this.balance,
    required this.svc,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _SummaryCard(
          label: 'Доходы',
          value: svc.format(income),
          color: AppTheme.incomeColor,
          icon: Icons.arrow_downward_rounded,
        ),
        const SizedBox(width: 8),
        _SummaryCard(
          label: 'Расходы',
          value: svc.format(expense),
          color: AppTheme.expenseColor,
          icon: Icons.arrow_upward_rounded,
        ),
        const SizedBox(width: 8),
        _SummaryCard(
          label: 'Баланс',
          value: svc.format(balance),
          color: balance >= 0 ? AppTheme.neonBlue : AppTheme.neonYellow,
          icon: balance >= 0
              ? Icons.trending_up_rounded
              : Icons.trending_down_rounded,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                    color: color.withOpacity(0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  )),
            ]),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
      ),
    );
  }
}

// ─── Calendar Grid ────────────────────────────────────────────────────────────

class _DayStats {
  double income = 0;
  double expense = 0;
  int count = 0;
  double get net => income - expense;
}

class _CalendarGrid extends StatelessWidget {
  final DateTime month;
  final Map<int, _DayStats> dayMap;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onDayTapped;

  const _CalendarGrid({
    required this.month,
    required this.dayMap,
    required this.selectedDay,
    required this.onDayTapped,
  });

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Monday-based week offset
    final startOffset = (firstDay.weekday - 1) % 7;
    final today = DateTime.now();

    // Find max expense for heatmap scaling
    final maxExpense = dayMap.values.isEmpty
        ? 1.0
        : dayMap.values.map((s) => s.expense).reduce(max).clamp(1.0, double.infinity);

    final weekDays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder, width: 0.5),
      ),
      child: Column(
        children: [
          // Weekday headers
          Row(
            children: weekDays.map((d) => Expanded(
              child: Text(d,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: (d == 'Сб' || d == 'Вс')
                        ? AppTheme.neonPink.withOpacity(0.6)
                        : AppTheme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  )),
            )).toList(),
          ),
          const SizedBox(height: 8),

          // Day cells grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
              childAspectRatio: 0.75,
            ),
            itemCount: startOffset + daysInMonth,
            itemBuilder: (ctx, idx) {
              if (idx < startOffset) return const SizedBox();
              final dayNum = idx - startOffset + 1;
              final date = DateTime(month.year, month.month, dayNum);
              final stats = dayMap[dayNum];
              final isToday = date.year == today.year &&
                  date.month == today.month &&
                  date.day == today.day;
              final isSelected = date.year == selectedDay.year &&
                  date.month == selectedDay.month &&
                  date.day == selectedDay.day;
              final isWeekend = date.weekday >= 6;
              final heatIntensity = stats != null
                  ? (stats.expense / maxExpense).clamp(0.0, 1.0)
                  : 0.0;

              return GestureDetector(
                onTap: () => onDayTapped(date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.neonGreen.withOpacity(0.2)
                        : isToday
                        ? AppTheme.neonBlue.withOpacity(0.12)
                        : stats != null
                        ? AppTheme.neonPink.withOpacity(
                        0.04 + 0.12 * heatIntensity)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.neonGreen
                          : isToday
                          ? AppTheme.neonBlue.withOpacity(0.5)
                          : AppTheme.cardBorder.withOpacity(0.5),
                      width: (isSelected || isToday) ? 1.5 : 0.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$dayNum',
                          style: TextStyle(
                            color: isSelected
                                ? AppTheme.neonGreen
                                : isToday
                                ? AppTheme.neonBlue
                                : isWeekend
                                ? AppTheme.neonPink.withOpacity(0.7)
                                : AppTheme.textPrimary,
                            fontSize: 12,
                            fontWeight: (isToday || isSelected)
                                ? FontWeight.w700
                                : FontWeight.normal,
                          )),
                      if (stats != null && stats.count > 0) ...[
                        const SizedBox(height: 2),
                        // Dots for income/expense
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (stats.income > 0)
                              _dot(AppTheme.incomeColor),
                            if (stats.income > 0 && stats.expense > 0)
                              const SizedBox(width: 2),
                            if (stats.expense > 0)
                              _dot(AppTheme.expenseColor),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('${stats.count}',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 8,
                            )),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _dot(Color c) => Container(
    width: 4, height: 4,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
  );
}

class _HeatmapLegend extends StatelessWidget {
  final Map<int, _DayStats> dayMap;
  const _HeatmapLegend({required this.dayMap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('Нет трат',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
        const SizedBox(width: 6),
        ...List.generate(5, (i) => Container(
          width: 14, height: 14,
          margin: const EdgeInsets.only(right: 3),
          decoration: BoxDecoration(
            color: AppTheme.neonPink.withOpacity(0.04 + 0.12 * (i / 4)),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: AppTheme.cardBorder.withOpacity(0.3)),
          ),
        )),
        const SizedBox(width: 6),
        const Text('Много трат',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
        const Spacer(),
        _dot(AppTheme.incomeColor), const SizedBox(width: 4),
        const Text('Доход',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
        const SizedBox(width: 8),
        _dot(AppTheme.expenseColor), const SizedBox(width: 4),
        const Text('Расход',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
      ],
    );
  }

  Widget _dot(Color c) => Container(
    width: 6, height: 6,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
  );
}

class _MonthCategoryBreakdown extends StatelessWidget {
  final List<Transaction> txs;
  final CurrencyService svc;
  final double total;

  const _MonthCategoryBreakdown({
    required this.txs, required this.svc, required this.total});

  @override
  Widget build(BuildContext context) {
    final bycat = <ExpenseCategory, double>{};
    for (final t in txs.where((t) => t.type == TransactionType.expense)) {
      bycat[t.category] = (bycat[t.category] ?? 0) + t.amount;
    }
    final sorted = bycat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (sorted.isEmpty) return const SizedBox();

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
          const Text('Расходы по категориям',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              )),
          const SizedBox(height: 14),
          ...sorted.map((e) {
            final pct = total > 0 ? e.value / total : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(children: [
                Row(children: [
                  Container(
                    width: 26, height: 26,
                    decoration: BoxDecoration(
                      color: e.key.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(e.key.icon, size: 13, color: e.key.color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(e.key.label,
                        style: const TextStyle(
                            color: AppTheme.textPrimary, fontSize: 13)),
                  ),
                  Text(
                      '${(pct * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: e.key.color.withOpacity(0.8),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      )),
                  const SizedBox(width: 8),
                  Text(svc.format(e.value),
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      )),
                ]),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: AppTheme.cardBorder,
                    valueColor: AlwaysStoppedAnimation(e.key.color),
                    minHeight: 4,
                  ),
                ),
              ]),
            );
          }),
        ],
      ),
    );
  }
}

class _MonthStatsCard extends StatelessWidget {
  final List<Transaction> txs;
  final double income;
  final double expense;
  final DateTime month;
  final CurrencyService svc;

  const _MonthStatsCard({
    required this.txs,
    required this.income,
    required this.expense,
    required this.month,
    required this.svc,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final daysElapsed = month.year == now.year && month.month == now.month
        ? now.day
        : daysInMonth;
    final daysLeft = daysInMonth - daysElapsed;
    final dailyAvg = daysElapsed > 0 ? expense / daysElapsed : 0.0;
    final projectedExpense = dailyAvg * daysInMonth;
    final savingsRate = income > 0
        ? ((income - expense) / income * 100).clamp(-999.0, 100.0)
        : 0.0;
    final txPerDay = daysElapsed > 0 ? txs.length / daysElapsed : 0.0;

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
          const Text('Аналитика месяца',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              )),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _StatChip(
                label: 'Ср. расход/день',
                value: svc.format(dailyAvg),
                icon: Icons.today_rounded,
                color: AppTheme.neonBlue,
              ),
              _StatChip(
                label: 'Прогноз на месяц',
                value: svc.format(projectedExpense),
                icon: Icons.trending_up_rounded,
                color: AppTheme.neonYellow,
              ),
              _StatChip(
                label: 'Норма сбережений',
                value: '${savingsRate.toStringAsFixed(0)}%',
                icon: Icons.savings_rounded,
                color: savingsRate >= 0
                    ? AppTheme.neonGreen
                    : AppTheme.neonPink,
              ),
              _StatChip(
                label: 'Операций',
                value: '${txs.length} (${txPerDay.toStringAsFixed(1)}/д)',
                icon: Icons.receipt_long_rounded,
                color: AppTheme.textSecondary,
              ),
              if (daysLeft > 0)
                _StatChip(
                  label: 'Осталось дней',
                  value: '$daysLeft',
                  icon: Icons.calendar_month_rounded,
                  color: AppTheme.neonBlue,
                ),
              _StatChip(
                label: 'Бюджет на день',
                value: income > 0 && daysLeft > 0
                    ? svc.format((income - expense) / daysLeft)
                    : '—',
                icon: Icons.account_balance_wallet_rounded,
                color: AppTheme.neonGreen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: (MediaQuery.of(context).size.width - 64) / 2,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(label,
                  style: TextStyle(
                    color: color.withOpacity(0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  )),
            ),
          ]),
          const SizedBox(height: 5),
          Text(value,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
//  DAY VIEW
// ══════════════════════════════════════════════════════

class _DayView extends StatelessWidget {
  final FinanceProvider provider;
  final CurrencyService svc;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onDayChanged;

  const _DayView({
    required this.provider,
    required this.svc,
    required this.selectedDay,
    required this.onDayChanged,
  });

  List<Transaction> _txForDay(DateTime day) => provider.transactions
      .where((t) =>
  t.date.year == day.year &&
      t.date.month == day.month &&
      t.date.day == day.day)
      .toList();

  @override
  Widget build(BuildContext context) {
    final txs = _txForDay(selectedDay);
    final income = txs
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final expense = txs
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final isToday = selectedDay.day == DateTime.now().day &&
        selectedDay.month == DateTime.now().month &&
        selectedDay.year == DateTime.now().year;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Day navigator
        _DayNavigator(
          day: selectedDay,
          onPrev: () => onDayChanged(
              selectedDay.subtract(const Duration(days: 1))),
          onNext: () {
            final next = selectedDay.add(const Duration(days: 1));
            if (!next.isAfter(DateTime.now())) {
              onDayChanged(next);
            }
          },
          isToday: isToday,
        ),
        const SizedBox(height: 16),

        // Day summary
        _DaySummaryCard(
          income: income,
          expense: expense,
          txCount: txs.length,
          svc: svc,
          isToday: isToday,
        ).animate().fadeIn(duration: 300.ms),

        const SizedBox(height: 16),

        // Hourly breakdown
        if (txs.isNotEmpty)
          _HourlyTimeline(txs: txs, svc: svc)
              .animate().fadeIn(duration: 350.ms, delay: 80.ms),

        if (txs.isNotEmpty) const SizedBox(height: 16),

        // Transactions list
        if (txs.isEmpty)
          _EmptyDayState(day: selectedDay)
              .animate().fadeIn(duration: 300.ms)
        else ...[
          const Text('Операции дня',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              )),
          const SizedBox(height: 10),
          ...txs.asMap().entries.map((e) => TransactionTile(
            transaction: e.value,
            onDelete: () =>
                provider.deleteTransaction(e.value.id),
          ).animate().fadeIn(delay: (e.key * 60).ms).slideX(begin: -0.08)),
        ],

        const SizedBox(height: 80),
      ],
    );
  }
}

class _DayNavigator extends StatelessWidget {
  final DateTime day;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final bool isToday;

  const _DayNavigator({
    required this.day,
    required this.onPrev,
    required this.onNext,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final label = isToday
        ? 'Сегодня'
        : DateFormat('d MMMM yyyy', 'ru').format(day);
    final weekday = DateFormat('EEEE', 'ru').format(day);
    final isFuture = day.isAfter(DateTime.now());

    return Row(
      children: [
        _NavBtn(icon: Icons.chevron_left_rounded, onTap: onPrev),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            children: [
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isToday
                        ? AppTheme.neonGreen
                        : AppTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  )),
              Text(weekday,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                  )),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Opacity(
          opacity: isFuture ? 0.3 : 1.0,
          child: _NavBtn(
            icon: Icons.chevron_right_rounded,
            onTap: isFuture ? () {} : onNext,
          ),
        ),
      ],
    );
  }
}

class _DaySummaryCard extends StatelessWidget {
  final double income;
  final double expense;
  final int txCount;
  final CurrencyService svc;
  final bool isToday;

  const _DaySummaryCard({
    required this.income,
    required this.expense,
    required this.txCount,
    required this.svc,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final net = income - expense;
    final isPositive = net >= 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPositive
              ? [const Color(0xFF0D2B1E), const Color(0xFF0A3020)]
              : [const Color(0xFF2B0D1A), const Color(0xFF340F1A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPositive
              ? AppTheme.neonGreen.withOpacity(0.3)
              : AppTheme.neonPink.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(isToday ? '● Сегодня' : '● Итог дня',
                    style: TextStyle(
                      color: (isPositive
                          ? AppTheme.neonGreen
                          : AppTheme.neonPink)
                          .withOpacity(0.7),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    )),
                const SizedBox(height: 6),
                Text(svc.format(net.abs()),
                    style: TextStyle(
                      color: isPositive
                          ? AppTheme.neonGreen
                          : AppTheme.neonPink,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    )),
                Text(isPositive ? 'профицит' : 'дефицит',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                    )),
              ]),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _MiniStat('Операций', '$txCount',
                      AppTheme.textSecondary),
                  const SizedBox(height: 8),
                  _MiniStat('Доход', svc.format(income),
                      AppTheme.incomeColor),
                  const SizedBox(height: 4),
                  _MiniStat('Расход', svc.format(expense),
                      AppTheme.expenseColor),
                ],
              ),
            ],
          ),
          if (income > 0 || expense > 0) ...[
            const SizedBox(height: 14),
            // Visual income/expense bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Row(children: [
                if (income > 0)
                  Flexible(
                    flex: income.toInt(),
                    child: Container(
                      height: 5,
                      color: AppTheme.incomeColor,
                    ),
                  ),
                if (expense > 0)
                  Flexible(
                    flex: expense.toInt(),
                    child: Container(
                      height: 5,
                      color: AppTheme.expenseColor,
                    ),
                  ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$label: ',
          style: const TextStyle(
              color: AppTheme.textMuted, fontSize: 11)),
      Text(value,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          )),
    ],
  );
}

class _HourlyTimeline extends StatelessWidget {
  final List<Transaction> txs;
  final CurrencyService svc;

  const _HourlyTimeline({required this.txs, required this.svc});

  @override
  Widget build(BuildContext context) {
    // Group by hour
    final byHour = <int, List<Transaction>>{};
    for (final t in txs) {
      byHour.putIfAbsent(t.date.hour, () => []).add(t);
    }
    final hours = byHour.keys.toList()..sort();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('По времени',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              )),
          const SizedBox(height: 12),
          ...hours.map((h) {
            final items = byHour[h]!;
            final total = items.fold(0.0, (s, t) => s + t.amount);
            final hasExpense = items.any(
                    (t) => t.type == TransactionType.expense);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 38,
                    child: Text(
                      '${h.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    width: 2,
                    height: 16 + (items.length * 4).toDouble(),
                    color: hasExpense
                        ? AppTheme.expenseColor.withOpacity(0.4)
                        : AppTheme.incomeColor.withOpacity(0.4),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...items.map((t) => Text(
                          t.title,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                          ),
                        )),
                        Text(
                          svc.format(total),
                          style: TextStyle(
                            color: hasExpense
                                ? AppTheme.expenseColor
                                : AppTheme.incomeColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
}

class _EmptyDayState extends StatelessWidget {
  final DateTime day;
  const _EmptyDayState({required this.day});

  @override
  Widget build(BuildContext context) {
    final isToday = day.day == DateTime.now().day &&
        day.month == DateTime.now().month &&
        day.year == DateTime.now().year;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(children: [
          const Text('📭', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          Text(
            isToday ? 'Сегодня ещё нет операций' : 'В этот день нет операций',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
          ),
        ]),
      ),
    );
  }
}