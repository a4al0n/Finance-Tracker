// lib/screens/currency_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/currency_service.dart';
import '../theme/app_theme.dart';

class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key});

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  StreamSubscription<DateTime>? _tickSub;
  bool _justUpdated = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final svc = context.read<CurrencyService>();
      _tickSub = svc.tickStream.listen((_) {
        if (mounted) {
          setState(() => _justUpdated = true);
          Future.delayed(const Duration(seconds: 2),
                  () { if (mounted) setState(() => _justUpdated = false); });
        }
      });
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _tickSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        title: const Text('Курсы валют'),
        actions: [
          Consumer<CurrencyService>(
            builder: (_, svc, __) => GestureDetector(
              onTap: svc.isFetching ? null : svc.fetchRates,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: svc.isConnected
                              ? Color.lerp(AppTheme.neonGreen,
                              AppTheme.neonGreen.withOpacity(0.2),
                              _pulseCtrl.value)!
                              : AppTheme.neonPink,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        svc.isConnected ? 'Live' : 'Offline',
                        style: TextStyle(
                          color: svc.isConnected
                              ? AppTheme.neonGreen
                              : AppTheme.neonPink,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<CurrencyService>(
        builder: (ctx, svc, _) => RefreshIndicator(
          color: AppTheme.neonGreen,
          backgroundColor: AppTheme.card,
          onRefresh: svc.fetchRates,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _LiveStatusCard(svc: svc, justUpdated: _justUpdated,
                  pulseCtrl: _pulseCtrl),
              const SizedBox(height: 16),
              _CurrencyConverter(svc: svc),
              const SizedBox(height: 20),
              _label('Валюта отображения'),
              const SizedBox(height: 10),
              ...Currency.values.asMap().entries.map((e) => _CurrencyTile(
                currency: e.value,
                svc: svc,
                isSelected: svc.displayCurrency == e.value,
              ).animate().fadeIn(delay: (e.key * 50).ms).slideX(begin: -0.08)),
              const SizedBox(height: 20),
              _RatesGrid(svc: svc),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Text(t,
      style: const TextStyle(
        color: AppTheme.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ));
}

// ─── Live Status Card ────────────────────────────────────────────────────────

class _LiveStatusCard extends StatelessWidget {
  final CurrencyService svc;
  final bool justUpdated;
  final AnimationController pulseCtrl;

  const _LiveStatusCard({
    required this.svc,
    required this.justUpdated,
    required this.pulseCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: justUpdated
              ? [const Color(0xFF0D2B1E), const Color(0xFF0A3020)]
              : [const Color(0xFF0D1A2B), const Color(0xFF0F2035)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: justUpdated
              ? AppTheme.neonGreen.withOpacity(0.6)
              : AppTheme.neonBlue.withOpacity(0.3),
          width: justUpdated ? 1.5 : 0.5,
        ),
        boxShadow: justUpdated
            ? [BoxShadow(
          color: AppTheme.neonGreen.withOpacity(0.15),
          blurRadius: 20,
          spreadRadius: 2,
        )]
            : [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Animated live indicator
              AnimatedBuilder(
                animation: pulseCtrl,
                builder: (_, __) => Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: svc.isConnected
                        ? Color.lerp(AppTheme.neonGreen,
                        AppTheme.neonGreen.withOpacity(0.1),
                        pulseCtrl.value)!
                        : AppTheme.neonYellow,
                    boxShadow: svc.isConnected
                        ? [BoxShadow(
                      color: AppTheme.neonGreen.withOpacity(
                          0.6 * (1 - pulseCtrl.value)),
                      blurRadius: 8,
                    )]
                        : [],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                svc.isConnected
                    ? 'Онлайн · обновление каждые 30 сек'
                    : 'Офлайн · кешированные данные',
                style: TextStyle(
                  color: svc.isConnected
                      ? AppTheme.neonGreen
                      : AppTheme.neonYellow,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (svc.isFetching)
                const SizedBox(
                  width: 14, height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: AppTheme.neonBlue,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          // Big rate
          Text(
            svc.inverseRateString,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 2),
          Text(svc.rateString,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              )),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.access_time_rounded,
                  size: 12, color: AppTheme.textMuted),
              const SizedBox(width: 4),
              Text(svc.statusMessage,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Converter ───────────────────────────────────────────────────────────────

class _CurrencyConverter extends StatefulWidget {
  final CurrencyService svc;
  const _CurrencyConverter({required this.svc});

  @override
  State<_CurrencyConverter> createState() => _CurrencyConverterState();
}

class _CurrencyConverterState extends State<_CurrencyConverter> {
  final _ctrl = TextEditingController(text: '1000');
  Currency _from = Currency.kzt;
  Currency _to = Currency.usd;
  StreamSubscription<DateTime>? _sub;

  @override
  void initState() {
    super.initState();
    // Re-render whenever rates update
    _sub = widget.svc.tickStream.listen((_) { if (mounted) setState(() {}); });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _sub?.cancel();
    super.dispose();
  }

  double get _result {
    final input = double.tryParse(_ctrl.text.replaceAll(',', '.')) ?? 0;
    return widget.svc.crossConvert(input, _from, _to);
  }

  void _swap() => setState(() {
    final t = _from; _from = _to; _to = t;
  });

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
          const Text('Конвертер',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              )),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _CurrencyDropdown(
                value: _from,
                onChanged: (c) => setState(() => _from = c),
              )),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _swap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.neonGreen.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppTheme.neonGreen.withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.swap_horiz_rounded,
                      size: 18, color: AppTheme.neonGreen),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _CurrencyDropdown(
                value: _to,
                onChanged: (c) => setState(() => _to = c),
              )),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              prefixText: '${_from.symbol} ',
              prefixStyle: const TextStyle(
                color: AppTheme.neonBlue,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
              hintText: '0',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.neonGreen.withOpacity(0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.neonGreen.withOpacity(0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '= ${_to.symbol}${_result.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppTheme.neonGreen,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(_to.label,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyDropdown extends StatelessWidget {
  final Currency value;
  final ValueChanged<Currency> onChanged;
  const _CurrencyDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Currency>(
          value: value,
          dropdownColor: AppTheme.card,
          isDense: true,
          isExpanded: true,
          icon: const Icon(Icons.expand_more_rounded,
              size: 15, color: AppTheme.textMuted),
          items: Currency.values.map((c) => DropdownMenuItem(
            value: c,
            child: Row(children: [
              Text(c.flag, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 6),
              Text(c.code,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  )),
            ]),
          )).toList(),
          onChanged: (c) { if (c != null) onChanged(c); },
        ),
      ),
    );
  }
}

// ─── Currency Tile ───────────────────────────────────────────────────────────

class _CurrencyTile extends StatefulWidget {
  final Currency currency;
  final CurrencyService svc;
  final bool isSelected;
  const _CurrencyTile({
    required this.currency, required this.svc, required this.isSelected});

  @override
  State<_CurrencyTile> createState() => _CurrencyTileState();
}

class _CurrencyTileState extends State<_CurrencyTile> {
  StreamSubscription<DateTime>? _sub;
  bool _flash = false;

  @override
  void initState() {
    super.initState();
    _sub = widget.svc.tickStream.listen((_) async {
      if (!mounted) return;
      setState(() => _flash = true);
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) setState(() => _flash = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = widget.svc;
    final c = widget.currency;
    final isSelected = widget.isSelected;
    final rate = svc.snapshot?.rates[c.code] ?? 0;
    final inverse = (c != Currency.kzt && rate > 0) ? 1 / rate : 0.0;

    return GestureDetector(
      onTap: () => svc.setDisplayCurrency(c),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: _flash
              ? AppTheme.neonGreen.withOpacity(0.05)
              : isSelected
              ? AppTheme.neonGreen.withOpacity(0.08)
              : AppTheme.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppTheme.neonGreen.withOpacity(0.5)
                : _flash
                ? AppTheme.neonGreen.withOpacity(0.2)
                : AppTheme.cardBorder,
            width: isSelected ? 1.5 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Text(c.flag, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.label,
                      style: TextStyle(
                        color: isSelected
                            ? AppTheme.neonGreen
                            : AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      )),
                  Text(c.code,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                      )),
                ],
              ),
            ),
            if (c == Currency.kzt)
              const Text('Базовая',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12))
            else
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.3),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: Column(
                  key: ValueKey('${c.code}_${rate.toStringAsFixed(4)}'),
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '1 ${c.symbol} = ₸${inverse.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '1 ₸ = ${c.symbol}${rate.toStringAsFixed(4)}',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            if (isSelected) ...[
              const SizedBox(width: 10),
              const Icon(Icons.check_circle_rounded,
                  size: 18, color: AppTheme.neonGreen),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Rates Grid ──────────────────────────────────────────────────────────────

class _RatesGrid extends StatefulWidget {
  final CurrencyService svc;
  const _RatesGrid({required this.svc});

  @override
  State<_RatesGrid> createState() => _RatesGridState();
}

class _RatesGridState extends State<_RatesGrid> {
  StreamSubscription<DateTime>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.svc.tickStream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = widget.svc;
    final foreignCurrencies =
    Currency.values.where((c) => c != Currency.kzt).toList();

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
              const Text('Таблица курсов к ₸',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  )),
              const Spacer(),
              if (svc.isFetching)
                const SizedBox(
                  width: 12, height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: AppTheme.neonGreen,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.0,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: foreignCurrencies.length,
            itemBuilder: (_, i) {
              final c = foreignCurrencies[i];
              final rate = svc.snapshot?.rates[c.code] ?? 0;
              final inverse = rate > 0 ? 1 / rate : 0.0;
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(c.flag, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 6),
                        Text(c.code,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            )),
                      ],
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: Column(
                        key: ValueKey('${c.code}_${inverse.toStringAsFixed(0)}'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '₸${inverse.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '= 1 ${c.symbol}',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}