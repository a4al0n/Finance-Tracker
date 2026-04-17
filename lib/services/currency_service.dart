import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum Currency { kzt, usd, eur, rub, gbp, cny }

extension CurrencyExt on Currency {
  String get code {
    switch (this) {
      case Currency.kzt: return 'KZT';
      case Currency.usd: return 'USD';
      case Currency.eur: return 'EUR';
      case Currency.rub: return 'RUB';
      case Currency.gbp: return 'GBP';
      case Currency.cny: return 'CNY';
    }
  }

  String get symbol {
    switch (this) {
      case Currency.kzt: return '₸';
      case Currency.usd: return '\$';
      case Currency.eur: return '€';
      case Currency.rub: return '₽';
      case Currency.gbp: return '£';
      case Currency.cny: return '¥';
    }
  }

  String get label {
    switch (this) {
      case Currency.kzt: return 'Тенге';
      case Currency.usd: return 'Доллар США';
      case Currency.eur: return 'Евро';
      case Currency.rub: return 'Рубль';
      case Currency.gbp: return 'Фунт стерлингов';
      case Currency.cny: return 'Юань';
    }
  }

  String get flag {
    switch (this) {
      case Currency.kzt: return '🇰🇿';
      case Currency.usd: return '🇺🇸';
      case Currency.eur: return '🇪🇺';
      case Currency.rub: return '🇷🇺';
      case Currency.gbp: return '🇬🇧';
      case Currency.cny: return '🇨🇳';
    }
  }
}

class RateSnapshot {
  final Map<String, double> rates;
  final DateTime fetchedAt;
  final bool isLive; // false = from cache/fallback

  RateSnapshot({
    required this.rates,
    required this.fetchedAt,
    required this.isLive,
  });
}

class CurrencyService extends ChangeNotifier {
  Currency _displayCurrency = Currency.kzt;
  RateSnapshot? _snapshot;
  bool _isFetching = false;
  String _statusMessage = 'Загрузка курсов...';
  bool _isConnected = false;

  // Auto-refresh every 30 seconds
  Timer? _refreshTimer;
  static const _refreshInterval = Duration(seconds: 30);

  // Stream controller for live tick (blinking dot in UI)
  final _tickController = StreamController<DateTime>.broadcast();
  Stream<DateTime> get tickStream => _tickController.stream;

  // Fallback rates (1 KZT = X)
  static const Map<String, double> _fallback = {
    'KZT': 1.0,
    'USD': 0.002053,
    'EUR': 0.001887,
    'RUB': 0.19231,
    'GBP': 0.001613,
    'CNY': 0.014925,
  };

  Currency get displayCurrency => _displayCurrency;
  RateSnapshot? get snapshot => _snapshot;
  bool get isFetching => _isFetching;
  bool get isConnected => _isConnected;
  String get statusMessage => _statusMessage;
  DateTime? get lastUpdated => _snapshot?.fetchedAt;

  CurrencyService() {
    _init();
  }

  Future<void> _init() async {
    await _loadPrefs();
    await _loadCache();
    await fetchRates();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) async {
      await fetchRates();
    });
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('display_currency');
    if (saved != null) {
      try {
        _displayCurrency =
            Currency.values.firstWhere((c) => c.code == saved);
      } catch (_) {}
    }
  }

  Future<void> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('rates_cache');
    final ts = prefs.getInt('rates_cache_ts');
    if (raw != null && ts != null) {
      final map = Map<String, double>.from(
          jsonDecode(raw).map((k, v) => MapEntry(k as String, (v as num).toDouble())));
      _snapshot = RateSnapshot(
        rates: map,
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(ts),
        isLive: false,
      );
      _statusMessage = 'Кеш от ${_fmtTime(_snapshot!.fetchedAt)}';
      notifyListeners();
    } else {
      // Use hardcoded fallback
      _snapshot = RateSnapshot(
        rates: Map.from(_fallback),
        fetchedAt: DateTime.now(),
        isLive: false,
      );
      _statusMessage = 'Резервные курсы';
      notifyListeners();
    }
  }

  /// Main fetch — tries two free APIs with fallback chain
  Future<void> fetchRates() async {
    if (_isFetching) return;
    _isFetching = true;
    notifyListeners();

    Map<String, double>? rates;

    // --- API 1: exchangerate-api.com (free tier, no key) ---
    rates ??= await _tryExchangeRateApi();

    // --- API 2: frankfurter.app (ECB data, no key) ---
    rates ??= await _tryFrankfurter();

    // --- Fallback ---
    if (rates == null) {
      _isConnected = false;
      _statusMessage = _snapshot?.isLive == true
          ? 'Нет сети — последнее обновление ${_fmtTime(_snapshot!.fetchedAt)}'
          : 'Нет интернета, резервные курсы';
      _isFetching = false;
      notifyListeners();
      return;
    }

    _snapshot = RateSnapshot(
      rates: rates,
      fetchedAt: DateTime.now(),
      isLive: true,
    );
    _isConnected = true;
    _statusMessage = 'Обновлено ${_fmtTime(_snapshot!.fetchedAt)}';

    // Cache
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('rates_cache', jsonEncode(rates));
    await prefs.setInt(
        'rates_cache_ts', _snapshot!.fetchedAt.millisecondsSinceEpoch);

    // Emit tick so UI can animate
    _tickController.add(_snapshot!.fetchedAt);

    _isFetching = false;
    notifyListeners();
  }

  Future<Map<String, double>?> _tryExchangeRateApi() async {
    try {
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/KZT'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['result'] == 'success') {
          final raw = data['rates'] as Map;
          return {
            for (final c in Currency.values)
              c.code: (raw[c.code] as num?)?.toDouble() ??
                  _fallback[c.code] ?? 1.0,
          };
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, double>?> _tryFrankfurter() async {
    try {
      // Frankfurter uses EUR base, so we convert: KZT→EUR→others
      final res = await http
          .get(Uri.parse('https://api.frankfurter.app/latest?from=EUR'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final raw = data['rates'] as Map;
        // Get EUR/KZT rate first
        final eurToKzt = (raw['KZT'] as num?)?.toDouble();
        if (eurToKzt == null || eurToKzt == 0) return null;

        final result = <String, double>{'KZT': 1.0};
        // 1 KZT = 1/eurToKzt EUR
        result['EUR'] = 1.0 / eurToKzt;
        for (final c in Currency.values) {
          if (c == Currency.kzt || c == Currency.eur) continue;
          final eurToTarget = (raw[c.code] as num?)?.toDouble();
          if (eurToTarget != null) {
            // 1 KZT = (1/eurToKzt) EUR = (1/eurToKzt)*eurToTarget target
            result[c.code] = eurToTarget / eurToKzt;
          } else {
            result[c.code] = _fallback[c.code] ?? 1.0;
          }
        }
        return result;
      }
    } catch (_) {}
    return null;
  }

  String _fmtTime(DateTime dt) {
    final now = DateTime.now();
    if (now.difference(dt).inSeconds < 60) return 'только что';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  double _rate(String code) =>
      _snapshot?.rates[code] ?? _fallback[code] ?? 1.0;

  /// Convert KZT amount → display currency
  double convert(double kztAmount) {
    if (_displayCurrency == Currency.kzt) return kztAmount;
    return kztAmount * _rate(_displayCurrency.code);
  }

  /// Format in display currency
  String format(double kztAmount, {bool compact = false}) {
    final v = convert(kztAmount);
    final sym = _displayCurrency.symbol;
    if (compact) {
      if (v.abs() >= 1000000) return '$sym${(v / 1000000).toStringAsFixed(1)}M';
      if (v.abs() >= 1000) return '$sym${(v / 1000).toStringAsFixed(1)}K';
      return '$sym${v.toStringAsFixed(0)}';
    }
    return '$sym${v.toStringAsFixed(2)}';
  }

  /// Cross-rate: how many KZT per 1 unit of display currency
  double get inverseRate {
    final r = _rate(_displayCurrency.code);
    return r > 0 ? 1 / r : 0;
  }

  String get inverseRateString {
    if (_displayCurrency == Currency.kzt) return '1 ₸ = 1 ₸';
    return '1 ${_displayCurrency.symbol} = ₸${inverseRate.toStringAsFixed(0)}';
  }

  String get rateString {
    if (_displayCurrency == Currency.kzt) return '1 ₸ = 1 ₸';
    final r = _rate(_displayCurrency.code);
    return '1 ₸ = ${_displayCurrency.symbol}${r.toStringAsFixed(4)}';
  }

  /// Convert between any two currencies (not just KZT base)
  double crossConvert(double amount, Currency from, Currency to) {
    if (from == to) return amount;
    final fromRate = _rate(from.code); // 1 KZT = X from
    final toRate = _rate(to.code);    // 1 KZT = Y to
    if (from == Currency.kzt) return amount * toRate;
    if (to == Currency.kzt) return fromRate > 0 ? amount / fromRate : 0;
    // from→KZT→to
    final inKzt = fromRate > 0 ? amount / fromRate : 0;
    return inKzt * toRate;
  }

  Future<void> setDisplayCurrency(Currency c) async {
    _displayCurrency = c;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('display_currency', c.code);
    notifyListeners();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tickController.close();
    super.dispose();
  }
}