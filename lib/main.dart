// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'providers/finance_provider.dart';
import 'providers/theme_provider.dart';
import 'services/currency_service.dart';
import 'screens/dashboard_screen.dart';
import 'screens/groups_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/currency_screen.dart';
import 'screens/planning_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru', null);
  runApp(const FinanceTrackerApp());
}

class FinanceTrackerApp extends StatelessWidget {
  const FinanceTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => FinanceProvider()..loadData()),
        ChangeNotifierProvider(create: (_) => CurrencyService()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, themeProvider, __) {
          // Sync status bar color with theme
          final isDark = themeProvider.mode == ThemeMode.dark ||
              (themeProvider.mode == ThemeMode.system &&
                  WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                      Brightness.dark);
          SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
          ));
          return MaterialApp(
            title: 'Finance Tracker',
            themeMode: themeProvider.mode,
            theme: AppTheme.buildLight(),
            darkTheme: AppTheme.buildDark(),
            debugShowCheckedModeBanner: false,
            home: const MainNavigation(),
          );
        },
      ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final _screens = const [
    DashboardScreen(),
    PlanningScreen(),
    GroupsScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: ct.surfaceColor,
          border: Border(
              top: BorderSide(color: ct.borderColor, width: 0.5)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(icon: Icons.home_rounded,    label: 'Главная',
                    selected: _currentIndex == 0,
                    onTap: () => setState(() => _currentIndex = 0)),
                _NavItem(icon: Icons.savings_rounded, label: 'Планы',
                    selected: _currentIndex == 1,
                    onTap: () => setState(() => _currentIndex = 1)),
                _NavItem(icon: Icons.group_rounded,   label: 'Группы',
                    selected: _currentIndex == 2,
                    onTap: () => setState(() => _currentIndex = 2)),
                _NavItem(icon: Icons.bar_chart_rounded, label: 'Отчёты',
                    selected: _currentIndex == 3,
                    onTap: () => setState(() => _currentIndex = 3)),
                _NavItem(icon: Icons.settings_rounded, label: 'Настройки',
                    selected: _currentIndex == 4,
                    onTap: () => setState(() => _currentIndex = 4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({required this.icon, required this.label,
    required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.neonGreen.withOpacity(0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 22,
                  color: selected ? AppColors.neonGreen : ct.textMuted),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  color: selected ? AppColors.neonGreen : ct.textMuted,
                )),
          ],
        ),
      ),
    );
  }
}