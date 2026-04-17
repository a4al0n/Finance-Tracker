// lib/screens/groups_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/finance_provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../services/export_service.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: const Text('Групповые счета')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateGroupDialog(context),
        backgroundColor: AppTheme.neonGreen,
        foregroundColor: AppTheme.bg,
        icon: const Icon(Icons.group_add_rounded),
        label: const Text('Новая группа',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Consumer<FinanceProvider>(
        builder: (ctx, provider, _) {
          if (provider.groups.isEmpty) {
            return _buildEmptyState(context);
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: provider.groups.length,
            itemBuilder: (ctx, i) => _GroupCard(
              group: provider.groups[i],
              onDelete: () => provider.deleteGroup(provider.groups[i].id),
            ).animate().fadeIn(delay: (i * 80).ms).slideX(begin: -0.1),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppTheme.neonYellow.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.group_rounded,
                size: 40, color: AppTheme.neonYellow),
          ),
          const SizedBox(height: 20),
          const Text('Нет групп',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 8),
          const Text(
            'Создайте группу для совместной\nпоездки или мероприятия',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }

  void _showCreateGroupDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateGroupSheet(),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final TripGroup group;
  final VoidCallback onDelete;

  const _GroupCard({required this.group, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final debts = group.getDebtSummaries();

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => _GroupDetailScreen(group: group),
      )),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
                Text(group.emoji,
                    style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(group.name,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          )),
                      Text('${group.members.length} участников',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          )),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('₸${group.totalExpenses.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: AppTheme.neonGreen,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        )),
                    const Text('итого',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                        )),
                  ],
                ),
              ],
            ),

            if (debts.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(color: AppTheme.cardBorder, height: 1),
              const SizedBox(height: 10),
              const Text('Долги:',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  )),
              const SizedBox(height: 6),
              ...debts.take(2).map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.neonPink.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(d.fromName,
                          style: const TextStyle(
                            color: AppTheme.neonPink,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.arrow_forward_rounded,
                          size: 12, color: AppTheme.textMuted),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.neonGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(d.toName,
                          style: const TextStyle(
                            color: AppTheme.neonGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                    const Spacer(),
                    Text('₸${d.amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        )),
                  ],
                ),
              )),
              if (debts.length > 2)
                Text('и ещё ${debts.length - 2}...',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                    )),
            ],
          ],
        ),
      ),
    );
  }
}

class _CreateGroupSheet extends StatefulWidget {
  const _CreateGroupSheet();

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final _nameCtrl = TextEditingController();
  final _memberCtrl = TextEditingController();
  String _selectedEmoji = '✈️';
  List<String> _members = [];
  bool _saving = false;

  final _emojis = ['✈️', '🏖️', '🏔️', '🎉', '🍽️', '🏠', '🎭', '⚽'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _memberCtrl.dispose();
    super.dispose();
  }

  void _addMember() {
    final name = _memberCtrl.text.trim();
    if (name.isEmpty || _members.contains(name)) return;
    setState(() {
      _members.add(name);
      _memberCtrl.clear();
    });
  }

  Future<void> _create() async {
    if (_nameCtrl.text.trim().isEmpty || _members.length < 2) return;
    setState(() => _saving = true);
    await context.read<FinanceProvider>().createGroup(
      name: _nameCtrl.text.trim(),
      emoji: _selectedEmoji,
      memberNames: _members,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: AppTheme.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Новая группа',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 16),

          // Emoji selector
          Row(
            children: _emojis.map((e) => GestureDetector(
              onTap: () => setState(() => _selectedEmoji = e),
              child: Container(
                width: 38, height: 38,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: _selectedEmoji == e
                      ? AppTheme.neonGreen.withOpacity(0.15)
                      : AppTheme.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _selectedEmoji == e
                        ? AppTheme.neonGreen
                        : AppTheme.cardBorder,
                  ),
                ),
                child: Center(child: Text(e,
                    style: const TextStyle(fontSize: 18))),
              ),
            )).toList(),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Название группы',
              hintText: 'Поездка в Алма-Ату',
            ),
          ),
          const SizedBox(height: 12),

          // Members
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _memberCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Участник',
                    hintText: 'Имя',
                  ),
                  onSubmitted: (_) => _addMember(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _addMember,
                icon: const Icon(Icons.add_circle_rounded,
                    color: AppTheme.neonGreen),
              ),
            ],
          ),

          if (_members.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8, runSpacing: 6,
              children: _members.map((m) => Chip(
                label: Text(m,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                    )),
                backgroundColor: AppTheme.card,
                deleteIconColor: AppTheme.textMuted,
                side: const BorderSide(color: AppTheme.cardBorder),
                onDeleted: () => setState(() => _members.remove(m)),
              )).toList(),
            ),
          ],

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _saving ? null : _create,
              child: _saving
                  ? const CircularProgressIndicator(
                  color: AppTheme.bg, strokeWidth: 2)
                  : const Text('Создать группу'),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupDetailScreen extends StatelessWidget {
  final TripGroup group;
  const _GroupDetailScreen({required this.group});

  @override
  Widget build(BuildContext context) {
    final debts = group.getDebtSummaries();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        title: Text('${group.emoji} ${group.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded,
                color: AppTheme.neonPink),
            onPressed: () => ExportService.exportGroupReport(group),
            tooltip: 'Экспорт PDF',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddExpenseSheet(context),
        backgroundColor: AppTheme.neonGreen,
        foregroundColor: AppTheme.bg,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Расход',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Stats
          Row(
            children: [
              _StatCard('Итого', '₸${group.totalExpenses.toStringAsFixed(0)}',
                  AppTheme.neonGreen),
              const SizedBox(width: 12),
              _StatCard('Расходов', '${group.expenses.length}',
                  AppTheme.neonBlue),
              const SizedBox(width: 12),
              _StatCard('Участников', '${group.members.length}',
                  AppTheme.neonYellow),
            ],
          ),
          const SizedBox(height: 20),

          // Debts
          if (debts.isNotEmpty) ...[
            const Text('Кто кому должен',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                )),
            const SizedBox(height: 10),
            ...debts.map((d) => _DebtTile(debt: d)),
            const SizedBox(height: 20),
          ],

          // Expenses List
          const Text('Расходы',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              )),
          const SizedBox(height: 10),
          if (group.expenses.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Нет расходов',
                    style: TextStyle(color: AppTheme.textMuted)),
              ),
            )
          else
            ...group.expenses.map((e) {
              final payer = group.members
                  .firstWhere((m) => m.id == e.paidById).name;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder, width: 0.5),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: e.category.color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(e.category.icon,
                          size: 18, color: e.category.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.description,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              )),
                          Text('Платил: $payer · ${e.splitBetween.length} чел.',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 11,
                              )),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('₸${e.totalAmount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            )),
                        Text('₸${e.perPerson.toStringAsFixed(0)}/чел',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                            )),
                      ],
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  void _showAddExpenseSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddGroupExpenseSheet(group: group),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: color.withOpacity(0.7), fontSize: 11)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
      ),
    );
  }
}

class _DebtTile extends StatelessWidget {
  final DebtSummary debt;
  const _DebtTile({required this.debt});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.neonPink.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.neonPink.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Text(debt.fromName,
              style: const TextStyle(
                color: AppTheme.neonPink,
                fontWeight: FontWeight.w600,
              )),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.arrow_forward_rounded,
                size: 16, color: AppTheme.textMuted),
          ),
          Text(debt.toName,
              style: const TextStyle(
                color: AppTheme.neonGreen,
                fontWeight: FontWeight.w600,
              )),
          const Spacer(),
          Text('₸${debt.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              )),
        ],
      ),
    );
  }
}

class _AddGroupExpenseSheet extends StatefulWidget {
  final TripGroup group;
  const _AddGroupExpenseSheet({required this.group});

  @override
  State<_AddGroupExpenseSheet> createState() => _AddGroupExpenseSheetState();
}

class _AddGroupExpenseSheetState extends State<_AddGroupExpenseSheet> {
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String? _paidById;
  Set<String> _splitBetween = {};
  ExpenseCategory _category = ExpenseCategory.other;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _paidById = widget.group.members.first.id;
    _splitBetween = widget.group.members.map((m) => m.id).toSet();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_descCtrl.text.trim().isEmpty ||
        _amountCtrl.text.isEmpty ||
        _paidById == null ||
        _splitBetween.isEmpty) return;

    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) return;

    setState(() => _saving = true);
    await context.read<FinanceProvider>().addGroupExpense(
      group: widget.group,
      description: _descCtrl.text.trim(),
      amount: amount,
      paidById: _paidById!,
      splitBetween: _splitBetween.toList(),
      category: _category,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Добавить расход',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: 16),

            TextField(
              controller: _descCtrl,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(labelText: 'Описание'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Сумма (₸)',
                prefixText: '₸ ',
              ),
            ),
            const SizedBox(height: 14),

            const Text('Кто платил',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8, runSpacing: 6,
              children: widget.group.members.map((m) {
                final selected = m.id == _paidById;
                return GestureDetector(
                  onTap: () => setState(() => _paidById = m.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.neonGreen.withOpacity(0.15)
                          : AppTheme.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? AppTheme.neonGreen
                            : AppTheme.cardBorder,
                      ),
                    ),
                    child: Text(m.name,
                        style: TextStyle(
                          color: selected
                              ? AppTheme.neonGreen
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        )),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 14),
            const Text('Делить между',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8, runSpacing: 6,
              children: widget.group.members.map((m) {
                final selected = _splitBetween.contains(m.id);
                return GestureDetector(
                  onTap: () => setState(() {
                    if (selected) {
                      _splitBetween.remove(m.id);
                    } else {
                      _splitBetween.add(m.id);
                    }
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.neonBlue.withOpacity(0.15)
                          : AppTheme.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? AppTheme.neonBlue
                            : AppTheme.cardBorder,
                      ),
                    ),
                    child: Text(m.name,
                        style: TextStyle(
                          color: selected
                              ? AppTheme.neonBlue
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        )),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator(
                    color: AppTheme.bg, strokeWidth: 2)
                    : const Text('Добавить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}