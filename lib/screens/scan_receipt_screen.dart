// lib/screens/scan_receipt_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/ocr_service.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'add_transaction_screen.dart';

class ScanReceiptScreen extends StatefulWidget {
  const ScanReceiptScreen({super.key});

  @override
  State<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  String? _imagePath;
  ReceiptData? _receiptData;
  bool _scanning = false;
  String _statusText = '';

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2000,
    );
    if (picked == null) return;

    setState(() {
      _imagePath = picked.path;
      _scanning = true;
      _receiptData = null;
      _statusText = 'Распознаём текст...';
    });

    try {
      setState(() => _statusText = 'Извлекаем данные чека...');
      final data = await OcrService.processReceipt(picked.path);
      setState(() {
        _receiptData = data;
        _scanning = false;
        _statusText = '';
      });
    } catch (e) {
      setState(() {
        _scanning = false;
        _statusText = 'Ошибка распознавания. Попробуйте ещё раз.';
      });
    }
  }

  void _proceed() {
    if (_receiptData == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          prefilledAmount: _receiptData!.totalAmount,
          prefilledTitle: _receiptData!.storeName ?? 'Чек',
          receiptItems: _receiptData!.items.map((i) => i.toString()).toList(),
          receiptImagePath: _imagePath,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: const Text('Сканировать чек')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Instruction card
          if (_imagePath == null) _buildInstructions(),
          if (_imagePath != null) _buildImagePreview(),
          const SizedBox(height: 20),
          if (_scanning) _buildScanningIndicator(),
          if (_receiptData != null) _buildResults(),
          const SizedBox(height: 20),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.neonBlue.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: AppTheme.neonBlue.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.document_scanner_rounded,
                size: 32, color: AppTheme.neonBlue),
          ),
          const SizedBox(height: 16),
          const Text('Сфотографируйте чек',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              )),
          const SizedBox(height: 8),
          const Text(
            'Приложение автоматически распознает сумму, '
                'название магазина и позиции товаров',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          _buildTips(),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.2);
  }

  Widget _buildTips() {
    final tips = [
      ('💡', 'Держите камеру ровно над чеком'),
      ('🌟', 'Убедитесь в хорошем освещении'),
      ('📐', 'Чек должен полностью попасть в кадр'),
    ];
    return Column(
      children: tips.map((t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text(t.$1, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 10),
            Text(t.$2,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                )),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildImagePreview() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.file(
            File(_imagePath!),
            width: double.infinity,
            height: 300,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 8, right: 8,
          child: GestureDetector(
            onTap: () => setState(() {
              _imagePath = null;
              _receiptData = null;
            }),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.bg.withOpacity(0.8),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded,
                  size: 18, color: AppTheme.textPrimary),
            ),
          ),
        ),
      ],
    ).animate().fadeIn();
  }

  Widget _buildScanningIndicator() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(color: AppTheme.neonGreen),
          const SizedBox(height: 16),
          Text(_statusText,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              )),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildResults() {
    final data = _receiptData!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Результат распознавания',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            )),
        const SizedBox(height: 12),

        // Summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.neonGreen.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              if (data.storeName != null)
                _ResultRow(Icons.store_rounded, 'Магазин', data.storeName!),
              if (data.totalAmount != null)
                _ResultRow(Icons.attach_money_rounded, 'Сумма',
                    '₸${data.totalAmount!.toStringAsFixed(2)}',
                    highlight: true),
              if (data.date != null)
                _ResultRow(Icons.calendar_today_rounded, 'Дата',
                    '${data.date!.day.toString().padLeft(2, '0')}.'
                        '${data.date!.month.toString().padLeft(2, '0')}.'
                        '${data.date!.year}'),
            ],
          ),
        ),

        if (data.items.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Позиции (${data.items.length})',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    )),
                const SizedBox(height: 10),
                ...data.items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      const Icon(Icons.circle,
                          size: 5, color: AppTheme.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(item.name,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 12,
                            )),
                      ),
                      if (item.price != null)
                        Text('₸${item.price!.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            )),
                    ],
                  ),
                )),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.check_rounded),
            label: const Text('Создать запись'),
            onPressed: _proceed,
          ),
        ),
      ],
    ).animate().fadeIn().slideY(begin: 0.2);
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _ScanButton(
            icon: Icons.camera_alt_rounded,
            label: 'Камера',
            color: AppTheme.neonGreen,
            onTap: () => _pickImage(ImageSource.camera),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ScanButton(
            icon: Icons.photo_library_rounded,
            label: 'Галерея',
            color: AppTheme.neonBlue,
            onTap: () => _pickImage(ImageSource.gallery),
          ),
        ),
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  const _ResultRow(this.icon, this.label, this.value, {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16,
              color: highlight ? AppTheme.neonGreen : AppTheme.textSecondary),
          const SizedBox(width: 10),
          Text('$label: ',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              )),
          Expanded(
            child: Text(value,
                style: TextStyle(
                  color: highlight ? AppTheme.neonGreen : AppTheme.textPrimary,
                  fontSize: highlight ? 18 : 13,
                  fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                )),
          ),
        ],
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ScanButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                )),
          ],
        ),
      ),
    );
  }
}