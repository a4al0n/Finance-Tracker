import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../services/currency_service.dart';
import '../providers/finance_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

enum PlanPeriod { day, week, month, custom }

extension PlanPeriodExt on PlanPeriod {
  String get label {
    switch (this) {
      case PlanPeriod.day:    return 'День';
      case PlanPeriod.week:   return 'Неделя';
      case PlanPeriod.month:  return 'Месяц';
      case PlanPeriod.custom: return 'Свой срок';
    }
  }
  IconData get icon {
    switch (this) {
      case PlanPeriod.day:    return Icons.today_rounded;
      case PlanPeriod.week:   return Icons.view_week_rounded;
      case PlanPeriod.month:  return Icons.calendar_month_rounded;
      case PlanPeriod.custom: return Icons.date_range_rounded;
    }
  }
}

class SpendingPlan {
  final String id;
  final String title;
  final double targetAmount;   // сколько нужно потратить / отложить
  final double savedAmount;    // уже отложено
  final PlanPeriod period;
  final ExpenseCategory category;
  final DateTime startDate;
  final DateTime endDate;
  final String? note;
  final bool isCompleted;

  SpendingPlan({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    required this.period,
    required this.category,
    required this.startDate,
    required this.endDate,
    this.note,
    this.isCompleted = false,
  });

  double get progress =>
      (savedAmount / targetAmount).clamp(0.0, 1.0);

  double get remaining => (targetAmount - savedAmount).clamp(0, double.infinity);

  int get daysLeft =>
      endDate.difference(DateTime.now()).inDays.clamp(0, 9999);

  int get totalDays =>
      endDate.difference(startDate).inDays.clamp(1, 9999);

  /// Сколько нужно откладывать в день чтобы успеть
  double get dailyNeeded =>
      daysLeft > 0 ? remaining / daysLeft : remaining;

  /// Сколько в месяц
  double get monthlyNeeded => dailyNeeded * 30;

  bool get isOverdue =>
      DateTime.now().isAfter(endDate) && !isCompleted;

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'targetAmount': targetAmount,
    'savedAmount': savedAmount, 'period': period.index,
    'category': category.index,
    'startDate': startDate.millisecondsSinceEpoch,
    'endDate': endDate.millisecondsSinceEpoch,
    'note': note, 'isCompleted': isCompleted,
  };

  factory SpendingPlan.fromJson(Map<String, dynamic> j) => SpendingPlan(
    id: j['id'], title: j['title'],
    targetAmount: j['targetAmount'], savedAmount: j['savedAmount'],
    period: PlanPeriod.values[j['period']],
    category: ExpenseCategory.values[j['category']],
    startDate: DateTime.fromMillisecondsSinceEpoch(j['startDate']),
    endDate: DateTime.fromMillisecondsSinceEpoch(j['endDate']),
    note: j['note'], isCompleted: j['isCompleted'] ?? false,
  );

  SpendingPlan copyWith({
    double? savedAmount, bool? isCompleted, String? title,
    double? targetAmount, String? note, DateTime? endDate,
  }) => SpendingPlan(
    id: id, title: title ?? this.title,
    targetAmount: targetAmount ?? this.targetAmount,
    savedAmount: savedAmount ?? this.savedAmount,
    period: period, category: category,
    startDate: startDate, endDate: endDate ?? this.endDate,
    note: note ?? this.note,
    isCompleted: isCompleted ?? this.isCompleted,
  );
}

// ──────────────────────────────────────────────────────────
//  PROVIDER / STORAGE
// ──────────────────────────────────────────────────────────

class PlanningProvider extends ChangeNotifier {
  List<SpendingPlan> _plans = [];
  List<SpendingPlan> get plans => _plans;
  List<SpendingPlan> get active =>
      _plans.where((p) => !p.isCompleted && !p.isOverdue).toList();
  List<SpendingPlan> get overdue =>
      _plans.where((p) => p.isOverdue).toList();
  List<SpendingPlan> get completed =>
      _plans.where((p) => p.isCompleted).toList();

  PlanningProvider() { _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('spending_plans');
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      _plans = list.map((e) => SpendingPlan.fromJson(e)).toList();
      notifyListeners();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'spending_plans', jsonEncode(_plans.map((p) => p.toJson()).toList()));
  }

  Future<void> addPlan(SpendingPlan plan) async {
    _plans.insert(0, plan);
    await _save();
    notifyListeners();
  }

  Future<void> deposit(String id, double amount) async {
    final idx = _plans.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    final p = _plans[idx];
    final newSaved = (p.savedAmount + amount).clamp(0.0, p.targetAmount);
    _plans[idx] = p.copyWith(
      savedAmount: newSaved,
      isCompleted: newSaved >= p.targetAmount,
    );
    await _save();
    notifyListeners();
  }

  Future<void> markComplete(String id) async {
    final idx = _plans.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _plans[idx] = _plans[idx].copyWith(isCompleted: true);
    await _save();
    notifyListeners();
  }

  Future<void> deletePlan(String id) async {
    _plans.removeWhere((p) => p.id == id);
    await _save();
    notifyListeners();
  }
}

// ──────────────────────────────────────────────────────────
//  MAIN SCREEN
// ──────────────────────────────────────────────────────────

class PlanningScreen extends StatelessWidget {
  const PlanningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PlanningProvider(),
      child: const _PlanningBody(),
    );
  }
}

class _PlanningBody extends StatelessWidget {
  const _PlanningBody();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: const Text('Планирование')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context),
        backgroundColor: AppTheme.neonGreen,
        foregroundColor: AppTheme.bg,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Новый план',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Consumer2<PlanningProvider, CurrencyService>(
        builder: (ctx, provider, svc, _) {
          final allEmpty = provider.plans.isEmpty;
          if (allEmpty) return _EmptyState(onAdd: () => _showAddSheet(ctx));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              // Summary header
              _SummaryHeader(provider: provider, svc: svc)
                  .animate().fadeIn(duration: 350.ms),
              const SizedBox(height: 20),

              // Active plans
              if (provider.active.isNotEmpty) ...[
                _SectionLabel('Активные планы (${provider.active.length})'),
                const SizedBox(height: 10),
                ...provider.active.asMap().entries.map((e) =>
                    _PlanCard(
                      plan: e.value, svc: svc,
                      onDeposit: (amt) => provider.deposit(e.value.id, amt),
                      onDelete: () => provider.deletePlan(e.value.id),
                      onComplete: () => provider.markComplete(e.value.id),
                    ).animate().fadeIn(delay: (e.key * 70).ms)
                        .slideY(begin: 0.15)),
                const SizedBox(height: 16),
              ],

              // Overdue
              if (provider.overdue.isNotEmpty) ...[
                _SectionLabel('⚠️ Просроченные (${provider.overdue.length})'),
                const SizedBox(height: 10),
                ...provider.overdue.map((p) => _PlanCard(
                  plan: p, svc: svc,
                  onDeposit: (amt) => provider.deposit(p.id, amt),
                  onDelete: () => provider.deletePlan(p.id),
                  onComplete: () => provider.markComplete(p.id),
                )),
                const SizedBox(height: 16),
              ],

              // Completed
              if (provider.completed.isNotEmpty) ...[
                _SectionLabel('✅ Выполнено (${provider.completed.length})'),
                const SizedBox(height: 10),
                ...provider.completed.map((p) => _PlanCard(
                  plan: p, svc: svc,
                  onDeposit: (_) {},
                  onDelete: () => provider.deletePlan(p.id),
                  onComplete: () {},
                  dimmed: true,
                )),
              ],
            ],
          );
        },
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<PlanningProvider>(),
        child: const _AddPlanSheet(),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
//  SUMMARY HEADER
// ──────────────────────────────────────────────────────────

class _SummaryHeader extends StatelessWidget {
  final PlanningProvider provider;
  final CurrencyService svc;
  const _SummaryHeader({required this.provider, required this.svc});

  @override
  Widget build(BuildContext context) {
    final totalTarget = provider.active
        .fold(0.0, (s, p) => s + p.targetAmount);
    final totalSaved = provider.active
        .fold(0.0, (s, p) => s + p.savedAmount);
    final totalRemaining = provider.active
        .fold(0.0, (s, p) => s + p.remaining);
    final totalDailyNeeded = provider.active
        .fold(0.0, (s, p) => s + p.dailyNeeded);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D1F35), Color(0xFF0A2440)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.neonBlue.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Общий план сбережений',
              style: TextStyle(
                color: AppTheme.neonBlue,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              )),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _HeaderStat(
                label: 'Всего нужно',
                value: svc.format(totalTarget),
                color: AppTheme.textPrimary,
              )),
              Expanded(child: _HeaderStat(
                label: 'Уже отложено',
                value: svc.format(totalSaved),
                color: AppTheme.neonGreen,
              )),
              Expanded(child: _HeaderStat(
                label: 'Осталось',
                value: svc.format(totalRemaining),
                color: AppTheme.neonYellow,
              )),
            ],
          ),
          const SizedBox(height: 14),
          // Overall progress bar
          if (totalTarget > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Прогресс: ${(totalSaved / totalTarget * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 11)),
                Text('Нужно в день: ${svc.format(totalDailyNeeded)}',
                    style: const TextStyle(
                        color: AppTheme.neonBlue, fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: totalTarget > 0 ? totalSaved / totalTarget : 0,
                backgroundColor: AppTheme.cardBorder,
                valueColor: const AlwaysStoppedAnimation(AppTheme.neonGreen),
                minHeight: 8,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _HeaderStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label,
          style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
      const SizedBox(height: 3),
      Text(value,
          style: TextStyle(
              color: color, fontSize: 13, fontWeight: FontWeight.w700)),
    ],
  );
}

// ──────────────────────────────────────────────────────────
//  PLAN CARD
// ──────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final SpendingPlan plan;
  final CurrencyService svc;
  final ValueChanged<double> onDeposit;
  final VoidCallback onDelete;
  final VoidCallback onComplete;
  final bool dimmed;

  const _PlanCard({
    required this.plan, required this.svc,
    required this.onDeposit, required this.onDelete,
    required this.onComplete, this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final isOverdue = p.isOverdue;
    final isCompleted = p.isCompleted;
    final accentColor = isCompleted
        ? AppTheme.neonGreen
        : isOverdue
        ? AppTheme.neonPink
        : p.category.color;

    return Opacity(
      opacity: dimmed ? 0.55 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentColor.withOpacity(isCompleted || isOverdue ? 0.4 : 0.2),
            width: isCompleted || isOverdue ? 1.5 : 0.5,
          ),
        ),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: isCompleted
                        ? const Icon(Icons.check_rounded,
                        size: 20, color: AppTheme.neonGreen)
                        : Icon(p.category.icon,
                        size: 20, color: accentColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            )),
                        const SizedBox(height: 2),
                        Row(children: [
                          Icon(p.period.icon,
                              size: 11, color: AppTheme.textMuted),
                          const SizedBox(width: 4),
                          Text(
                              isCompleted
                                  ? 'Выполнено!'
                                  : isOverdue
                                  ? 'Просрочено'
                                  : '${p.daysLeft} дн. осталось',
                              style: TextStyle(
                                color: isCompleted
                                    ? AppTheme.neonGreen
                                    : isOverdue
                                    ? AppTheme.neonPink
                                    : AppTheme.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              )),
                        ]),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded,
                        color: AppTheme.textMuted, size: 18),
                    color: AppTheme.card,
                    itemBuilder: (_) => [
                      if (!isCompleted) const PopupMenuItem(
                          value: 'complete',
                          child: Row(children: [
                            Icon(Icons.check_circle_rounded,
                                color: AppTheme.neonGreen, size: 16),
                            SizedBox(width: 8),
                            Text('Отметить выполненным',
                                style: TextStyle(
                                    color: AppTheme.textPrimary, fontSize: 13)),
                          ])),
                      const PopupMenuItem(
                          value: 'delete',
                          child: Row(children: [
                            Icon(Icons.delete_outline_rounded,
                                color: AppTheme.neonPink, size: 16),
                            SizedBox(width: 8),
                            Text('Удалить',
                                style: TextStyle(
                                    color: AppTheme.neonPink, fontSize: 13)),
                          ])),
                    ],
                    onSelected: (v) {
                      if (v == 'delete') onDelete();
                      if (v == 'complete') onComplete();
                    },
                  ),
                ],
              ),
            ),

            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                          '${svc.format(p.savedAmount)} из ${svc.format(p.targetAmount)}',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          )),
                      Text(
                          '${(p.progress * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          )),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: p.progress,
                      backgroundColor: AppTheme.cardBorder,
                      valueColor: AlwaysStoppedAnimation(accentColor),
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
            ),

            // Stats row
            if (!isCompleted) ...[
              const SizedBox(height: 10),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _MiniStat(
                      label: 'Нужно в день',
                      value: svc.format(p.dailyNeeded),
                      icon: Icons.today_rounded,
                      color: AppTheme.neonBlue,
                    ),
                    _divider(),
                    _MiniStat(
                      label: 'В месяц',
                      value: svc.format(p.monthlyNeeded),
                      icon: Icons.calendar_month_rounded,
                      color: AppTheme.neonYellow,
                    ),
                    _divider(),
                    _MiniStat(
                      label: 'Осталось',
                      value: svc.format(p.remaining),
                      icon: Icons.savings_rounded,
                      color: accentColor,
                    ),
                  ],
                ),
              ),
            ],

            // Note
            if (p.note != null && p.note!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: Row(children: [
                  const Icon(Icons.notes_rounded,
                      size: 12, color: AppTheme.textMuted),
                  const SizedBox(width: 6),
                  Expanded(child: Text(p.note!,
                      style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 11))),
                ]),
              ),

            // Deadline bar
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(children: [
                const Icon(Icons.schedule_rounded,
                    size: 11, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(
                    '${DateFormat('dd.MM.yyyy').format(p.startDate)} — '
                        '${DateFormat('dd.MM.yyyy').format(p.endDate)}',
                    style: const TextStyle(
                        color: AppTheme.textMuted, fontSize: 10)),
              ]),
            ),
            const SizedBox(height: 12),

            // Deposit button
            if (!isCompleted)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Отложить средства'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor.withOpacity(0.15),
                      foregroundColor: accentColor,
                      elevation: 0,
                      side: BorderSide(color: accentColor.withOpacity(0.3)),
                    ),
                    onPressed: () => _showDepositSheet(context, p),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
    width: 1, height: 30,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    color: AppTheme.cardBorder,
  );

  void _showDepositSheet(BuildContext context, SpendingPlan p) {
    final ctrl = TextEditingController();
    // Suggest daily needed amount
    ctrl.text = p.dailyNeeded.toStringAsFixed(0);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 20, 20,
            MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: AppTheme.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            )),
            const SizedBox(height: 16),
            Text('Отложить в «${p.title}»',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: 6),
            Text(
                'Осталось накопить: ${svc.format(p.remaining)}',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 13)),
            const SizedBox(height: 16),

            // Quick amounts
            Row(children: [
              for (final pct in [0.25, 0.5, 1.0]) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      ctrl.text = (p.remaining * pct)
                          .toStringAsFixed(0);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Text(
                          pct == 1.0
                              ? 'Всё (${svc.format(p.remaining, compact: true)})'
                              : '${(pct * 100).toInt()}%',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.neonGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 12),

            TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
              decoration: const InputDecoration(
                prefixText: '₸ ',
                prefixStyle: TextStyle(
                  color: AppTheme.neonGreen,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
                hintText: '0',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                onPressed: () {
                  final v = double.tryParse(
                      ctrl.text.replaceAll(',', '.')) ?? 0;
                  if (v > 0) { onDeposit(v); Navigator.pop(context); }
                },
                child: const Text('Добавить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _MiniStat(
      {required this.label, required this.value,
        required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(height: 3),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 1),
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted, fontSize: 9)),
      ],
    ),
  );
}

// ──────────────────────────────────────────────────────────
//  ADD PLAN SHEET
// ──────────────────────────────────────────────────────────

class _AddPlanSheet extends StatefulWidget {
  const _AddPlanSheet();

  @override
  State<_AddPlanSheet> createState() => _AddPlanSheetState();
}

class _AddPlanSheetState extends State<_AddPlanSheet> {
  final _uuid = const Uuid();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  PlanPeriod _period = PlanPeriod.month;
  ExpenseCategory _category = ExpenseCategory.other;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _setPeriod(PlanPeriod p) {
    setState(() {
      _period = p;
      _startDate = DateTime.now();
      switch (p) {
        case PlanPeriod.day:
          _endDate = DateTime.now().add(const Duration(days: 1));
        case PlanPeriod.week:
          _endDate = DateTime.now().add(const Duration(days: 7));
        case PlanPeriod.month:
          _endDate = DateTime.now().add(const Duration(days: 30));
        case PlanPeriod.custom:
          break;
      }
    });
  }

  /// Сколько нужно в день при текущих параметрах
  String get _dailyPreview {
    final amt = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amt == null || amt <= 0) return '—';
    final days = _endDate.difference(DateTime.now()).inDays.clamp(1, 9999);
    final daily = amt / days;
    return '₸${daily.toStringAsFixed(0)}/день';
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (title.isEmpty || amount == null || amount <= 0) return;

    setState(() => _saving = true);
    final plan = SpendingPlan(
      id: _uuid.v4(),
      title: title,
      targetAmount: amount,
      savedAmount: 0,
      period: _period,
      category: _category,
      startDate: _startDate,
      endDate: _endDate,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );
    await context.read<PlanningProvider>().addPlan(plan);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20,
          MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: AppTheme.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            )),
            const SizedBox(height: 16),
            const Text('Новый план расходов',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: 16),

            // Название
            TextField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: AppTheme.textPrimary),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Название цели',
                hintText: 'Телефон, отпуск, ремонт...',
                prefixIcon: Icon(Icons.flag_rounded,
                    color: AppTheme.neonGreen, size: 18),
              ),
            ),
            const SizedBox(height: 12),

            // Сумма
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Нужная сумма (₸)',
                prefixText: '₸ ',
                prefixStyle: TextStyle(
                  color: AppTheme.neonGreen,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
                hintText: '0',
              ),
            ),

            // Daily preview hint
            if (_amountCtrl.text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.neonGreen.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppTheme.neonGreen.withOpacity(0.2)),
                ),
                child: Row(children: [
                  const Icon(Icons.tips_and_updates_rounded,
                      size: 14, color: AppTheme.neonGreen),
                  const SizedBox(width: 8),
                  Text(
                      'Нужно откладывать $_dailyPreview',
                      style: const TextStyle(
                        color: AppTheme.neonGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      )),
                ]),
              ),
            ],
            const SizedBox(height: 14),

            // Period
            _SheetLabel('Период накопления'),
            const SizedBox(height: 8),
            Row(
              children: PlanPeriod.values.map((p) {
                final sel = p == _period;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _setPeriod(p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sel
                            ? AppTheme.neonGreen.withOpacity(0.15)
                            : AppTheme.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sel
                              ? AppTheme.neonGreen
                              : AppTheme.cardBorder,
                          width: sel ? 1.5 : 0.5,
                        ),
                      ),
                      child: Column(children: [
                        Icon(p.icon,
                            size: 16,
                            color: sel
                                ? AppTheme.neonGreen
                                : AppTheme.textMuted),
                        const SizedBox(height: 3),
                        Text(p.label,
                            style: TextStyle(
                              color: sel
                                  ? AppTheme.neonGreen
                                  : AppTheme.textMuted,
                              fontSize: 10,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            )),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Custom date range
            if (_period == PlanPeriod.custom) ...[
              Row(children: [
                Expanded(child: _DateBtn(
                  label: 'Начало',
                  date: _startDate,
                  onTap: () async {
                    final d = await _pickDate(context, _startDate);
                    if (d != null) setState(() => _startDate = d);
                  },
                )),
                const SizedBox(width: 10),
                Expanded(child: _DateBtn(
                  label: 'Конец',
                  date: _endDate,
                  onTap: () async {
                    final d = await _pickDate(context, _endDate,
                        first: _startDate);
                    if (d != null) setState(() => _endDate = d);
                  },
                )),
              ]),
              const SizedBox(height: 12),
            ] else ...[
              // Show computed end date
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(children: [
                  const Icon(Icons.event_rounded,
                      size: 14, color: AppTheme.textMuted),
                  const SizedBox(width: 8),
                  Text(
                      'До ${DateFormat('dd MMMM yyyy', 'ru').format(_endDate)}',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13)),
                ]),
              ),
              const SizedBox(height: 12),
            ],

            // Category
            _SheetLabel('Категория'),
            const SizedBox(height: 8),
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: ExpenseCategory.values.map((c) {
                  final sel = c == _category;
                  return GestureDetector(
                    onTap: () => setState(() => _category = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel
                            ? c.color.withOpacity(0.15)
                            : AppTheme.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sel ? c.color : AppTheme.cardBorder,
                          width: sel ? 1.5 : 0.5,
                        ),
                      ),
                      child: Row(children: [
                        Icon(c.icon, size: 14,
                            color: sel ? c.color : AppTheme.textMuted),
                        const SizedBox(width: 6),
                        Text(c.label,
                            style: TextStyle(
                              color: sel ? c.color : AppTheme.textMuted,
                              fontSize: 12,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            )),
                      ]),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            // Note
            TextField(
              controller: _noteCtrl,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Заметка (необязательно)',
                hintText: 'Зачем коплю...',
                prefixIcon: Icon(Icons.notes_rounded,
                    color: AppTheme.textMuted, size: 16),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppTheme.bg))
                    : const Text('Создать план'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime initial,
      {DateTime? first}) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
              primary: AppTheme.neonGreen, surface: AppTheme.card),
        ),
        child: child!,
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  final String text;
  const _SheetLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
        color: AppTheme.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ));
}

class _DateBtn extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;
  const _DateBtn(
      {required this.label, required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textMuted, fontSize: 10)),
        const SizedBox(height: 3),
        Text(DateFormat('dd.MM.yyyy').format(date),
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            )),
      ]),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
        color: AppTheme.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ));
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            color: AppTheme.neonGreen.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.savings_rounded,
              size: 40, color: AppTheme.neonGreen),
        ),
        const SizedBox(height: 20),
        const Text('Нет планов',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 8),
        const Text(
            'Создайте план чтобы рассчитать\nсколько нужно откладывать в день',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.5,
            )),
        const SizedBox(height: 28),
        ElevatedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Создать первый план'),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2),
  );
}