// lib/services/ocr_service.dart
import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ReceiptData {
  final String rawText;
  final double? totalAmount;
  final String? storeName;
  final DateTime? date;
  final List<ReceiptItem> items;

  ReceiptData({
    required this.rawText,
    this.totalAmount,
    this.storeName,
    this.date,
    required this.items,
  });
}

class ReceiptItem {
  final String name;
  final double? price;
  final int? quantity;

  ReceiptItem({required this.name, this.price, this.quantity});

  @override
  String toString() => quantity != null
      ? '$name x$quantity - ${price?.toStringAsFixed(2) ?? "?"}'
      : '$name - ${price?.toStringAsFixed(2) ?? "?"}';
}

class OcrService {
  static final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  static Future<ReceiptData> processReceipt(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognized = await _recognizer.processImage(inputImage);
    final text = recognized.text;

    return ReceiptData(
      rawText: text,
      totalAmount: _extractTotal(text),
      storeName: _extractStoreName(text),
      date: _extractDate(text),
      items: _extractItems(text),
    );
  }

  static double? _extractTotal(String text) {
    // Match patterns: ИТОГО, TOTAL, СУММА followed by amount
    final patterns = [
      RegExp(r'(?:итого|total|сумма|к оплате|sum|к\s*оплате)[:\s]*(\d+[.,]\d{2})', caseSensitive: false),
      RegExp(r'(?:итого|total|сумма)[:\s]*(\d+)', caseSensitive: false),
      // Last large number pattern as fallback
      RegExp(r'(\d{1,6}[.,]\d{2})(?:\s*₸|\s*тг|\s*руб|\s*KZT)?', caseSensitive: false),
    ];

    for (final pattern in patterns.take(2)) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final numStr = match.group(1)!.replaceAll(',', '.');
        return double.tryParse(numStr);
      }
    }

    // Fallback: find the largest amount in the receipt
    final allAmounts = <double>[];
    final amountPattern = RegExp(r'\b(\d{1,6}[.,]\d{2})\b');
    for (final match in amountPattern.allMatches(text)) {
      final val = double.tryParse(match.group(1)!.replaceAll(',', '.'));
      if (val != null && val > 0) allAmounts.add(val);
    }
    if (allAmounts.isNotEmpty) {
      allAmounts.sort();
      return allAmounts.last;
    }
    return null;
  }

  static String? _extractStoreName(String text) {
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return null;
    // Usually the store name is in the first 1-3 lines
    for (int i = 0; i < lines.length && i < 3; i++) {
      final line = lines[i].trim();
      if (line.length > 3 && line.length < 50 &&
          !RegExp(r'^\d').hasMatch(line) &&
          !line.contains('ИНН') &&
          !line.contains('БИН')) {
        return _capitalizeFirst(line);
      }
    }
    return lines.first.trim();
  }

  static DateTime? _extractDate(String text) {
    final patterns = [
      RegExp(r'(\d{2})[./\-](\d{2})[./\-](\d{4})'),
      RegExp(r'(\d{4})[./\-](\d{2})[./\-](\d{2})'),
      RegExp(r'(\d{2})[./\-](\d{2})[./\-](\d{2})'),
    ];

    for (final p in patterns) {
      final match = p.firstMatch(text);
      if (match != null) {
        try {
          if (p == patterns[1]) {
            return DateTime(
              int.parse(match.group(1)!),
              int.parse(match.group(2)!),
              int.parse(match.group(3)!),
            );
          } else {
            final year = int.parse(match.group(3)!);
            return DateTime(
              year < 100 ? 2000 + year : year,
              int.parse(match.group(2)!),
              int.parse(match.group(1)!),
            );
          }
        } catch (_) {}
      }
    }
    return null;
  }

  static List<ReceiptItem> _extractItems(String text) {
    final items = <ReceiptItem>[];
    final lines = text.split('\n');

    // Pattern: item name followed by price
    final itemPattern = RegExp(
      r'^(.{3,30}?)\s+(\d+)\s*[xх]\s*(\d+[.,]\d{2})\s*=?\s*(\d+[.,]\d{2})',
    );
    final simpleItemPattern = RegExp(
      r'^(.{3,40}?)\s+(\d+[.,]\d{2})\s*$',
    );

    final skipWords = ['итого', 'total', 'сумма', 'оплата', 'сдача',
      'скидка', 'налог', 'nds', 'ндс', 'кассир', 'чек', 'спасибо'];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final lower = trimmed.toLowerCase();
      if (skipWords.any((w) => lower.contains(w))) continue;

      final match1 = itemPattern.firstMatch(trimmed);
      if (match1 != null) {
        final price = double.tryParse(match1.group(4)!.replaceAll(',', '.'));
        final qty = int.tryParse(match1.group(2)!);
        items.add(ReceiptItem(
          name: _cleanItemName(match1.group(1)!),
          price: price,
          quantity: qty,
        ));
        continue;
      }

      final match2 = simpleItemPattern.firstMatch(trimmed);
      if (match2 != null) {
        final price = double.tryParse(match2.group(2)!.replaceAll(',', '.'));
        if (price != null && price < 1000000) {
          items.add(ReceiptItem(
            name: _cleanItemName(match2.group(1)!),
            price: price,
          ));
        }
      }
    }

    return items.take(20).toList();
  }

  static String _cleanItemName(String name) {
    return name
        .replaceAll(RegExp(r'[*#@]+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _capitalizeFirst(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  static void dispose() {
    _recognizer.close();
  }
}