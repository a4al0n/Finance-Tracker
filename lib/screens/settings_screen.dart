// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/theme_provider.dart';
import '../services/currency_service.dart';
import '../theme/app_theme.dart';
import 'currency_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    return Scaffold(
      backgroundColor: ct.bgColor,
      appBar: AppBar(
        title: const Text('Настройки'),
        backgroundColor: ct.bgColor,
      ),
      body: Consumer2<ThemeProvider, CurrencyService>(
        builder: (ctx, themeProvider, svc, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [

            // ── Внешний вид ────────────────────────────────────
            _SectionHeader('Внешний вид'),
            const SizedBox(height: 10),

            _ThemeToggleCard(themeProvider: themeProvider)
                .animate().fadeIn(duration: 300.ms),

            const SizedBox(height: 8),

            _SettingTile(
              icon: Icons.contrast_rounded,
              title: 'Автоматически (системная)',
              subtitle: 'Следовать теме устройства',
              trailing: Switch(
                value: themeProvider.mode == ThemeMode.system,
                activeColor: AppColors.neonGreen,
                onChanged: (v) => themeProvider.setMode(
                    v ? ThemeMode.system : ThemeMode.dark),
              ),
            ),

            const SizedBox(height: 20),

            // ── Валюта ─────────────────────────────────────────
            _SectionHeader('Валюта'),
            const SizedBox(height: 10),

            _SettingTile(
              icon: Icons.currency_exchange_rounded,
              title: 'Валюта отображения',
              subtitle: '${svc.displayCurrency.flag} '
                  '${svc.displayCurrency.label} (${svc.displayCurrency.code})',
              trailing: const Icon(Icons.chevron_right_rounded,
                  color: AppColors.neonGreen),
              onTap: () => Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const CurrencyScreen())),
            ),

            const SizedBox(height: 8),

            // Mini rate card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ct.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ct.borderColor, width: 0.5),
              ),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.neonBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.sync_rounded,
                      size: 18, color: AppColors.neonBlue),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(svc.inverseRateString,
                        style: TextStyle(
                          color: ct.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        )),
                    Text(svc.statusMessage,
                        style: TextStyle(
                            color: ct.textMuted, fontSize: 11)),
                  ],
                )),
                TextButton(
                  onPressed: svc.isFetching ? null : svc.fetchRates,
                  child: Text(
                      svc.isFetching ? 'Обновление...' : 'Обновить',
                      style: const TextStyle(
                        color: AppColors.neonGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      )),
                ),
              ]),
            ),

            const SizedBox(height: 20),

            // ── О приложении ───────────────────────────────────
            _SectionHeader('О приложении'),
            const SizedBox(height: 10),

            _SettingTile(
              icon: Icons.info_outline_rounded,
              title: 'Finance Tracker',
              subtitle: 'Версия 1.0.0',
            ),
            _SettingTile(
              icon: Icons.code_rounded,
              title: 'Технологии',
              subtitle: 'Flutter · ML Kit OCR · SQLite · open.er-api.com',
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ── Theme Toggle Card ────────────────────────────────────────────────────────

class _ThemeToggleCard extends StatelessWidget {
  final ThemeProvider themeProvider;
  const _ThemeToggleCard({required this.themeProvider});

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    final isDark = themeProvider.mode == ThemeMode.dark ||
        (themeProvider.mode == ThemeMode.system && ct.isDark);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ct.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ct.borderColor, width: 0.5),
      ),
      child: Row(
        children: [
          _ThemeOption(
            icon: Icons.dark_mode_rounded,
            label: 'Тёмная',
            selected: themeProvider.mode == ThemeMode.dark,
            selectedColor: const Color(0xFF4DFFEF),
            bgColor: isDark ? const Color(0xFF1E2235) : Colors.transparent,
            onTap: () => themeProvider.setMode(ThemeMode.dark),
          ),
          _ThemeOption(
            icon: Icons.light_mode_rounded,
            label: 'Светлая',
            selected: themeProvider.mode == ThemeMode.light,
            selectedColor: const Color(0xFFFFB300),
            bgColor: !isDark ? const Color(0xFFEEF0FB) : Colors.transparent,
            onTap: () => themeProvider.setMode(ThemeMode.light),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color selectedColor;
  final Color bgColor;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.icon, required this.label, required this.selected,
    required this.selectedColor, required this.bgColor, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? selectedColor.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: selectedColor.withOpacity(0.4), width: 1.5)
                : Border.all(color: Colors.transparent),
          ),
          child: Column(
            children: [
              // Preview mini-card
              Container(
                width: 56, height: 36,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: bgColor == Colors.transparent
                      ? (ct.isDark
                      ? const Color(0xFF0D0F1A)
                      : const Color(0xFFF4F6FF))
                      : bgColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected
                        ? selectedColor.withOpacity(0.4)
                        : ct.borderColor,
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 4,
                      width: 32,
                      decoration: BoxDecoration(
                        color: selected
                            ? selectedColor.withOpacity(0.6)
                            : ct.textMuted.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 3,
                      width: 20,
                      decoration: BoxDecoration(
                        color: ct.textMuted.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(icon, size: 18,
                  color: selected ? selectedColor : ct.textMuted),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                    color: selected ? selectedColor : ct.textMuted,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(text,
          style: TextStyle(
            color: ct.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          )),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    return GestureDetector(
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
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: AppColors.neonGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.neonGreen),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                    color: ct.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  )),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: TextStyle(color: ct.textSecondary, fontSize: 11)),
            ],
          )),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ]),
      ),
    );
  }
}