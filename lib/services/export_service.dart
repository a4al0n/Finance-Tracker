// lib/services/export_service.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

class ExportService {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'ru_KZ',
    symbol: '₸',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  static Future<void> exportToPdf({
    required List<Transaction> transactions,
    required DateTime month,
    required double totalIncome,
    required double totalExpenses,
    required Map<ExpenseCategory, double> byCategory,
  }) async {
    final pdf = pw.Document();
    final monthLabel = DateFormat('MMMM yyyy', 'ru').format(month);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        // Header
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            color: const PdfColor.fromInt(0xFF1A1A2E),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Финансовый отчёт',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  )),
              pw.SizedBox(height: 4),
              pw.Text(monthLabel,
                  style: const pw.TextStyle(
                    fontSize: 14,
                    color: PdfColors.grey300,
                  )),
            ],
          ),
        ),

        pw.SizedBox(height: 24),

        // Summary Cards
        pw.Row(children: [
          _pdfCard('Доходы', _currencyFormat.format(totalIncome),
              PdfColors.green100, PdfColors.green800),
          pw.SizedBox(width: 12),
          _pdfCard('Расходы', _currencyFormat.format(totalExpenses),
              PdfColors.red100, PdfColors.red800),
          pw.SizedBox(width: 12),
          _pdfCard('Баланс',
              _currencyFormat.format(totalIncome - totalExpenses),
              totalIncome >= totalExpenses ? PdfColors.blue100 : PdfColors.orange100,
              totalIncome >= totalExpenses ? PdfColors.blue800 : PdfColors.orange800),
        ]),

        pw.SizedBox(height: 24),

        // Category breakdown
        pw.Text('Расходы по категориям',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _tableCell('Категория', bold: true),
                _tableCell('Сумма', bold: true),
                _tableCell('% от расходов', bold: true),
              ],
            ),
            ...byCategory.entries.map((e) {
              final pct = totalExpenses > 0
                  ? (e.value / totalExpenses * 100).toStringAsFixed(1)
                  : '0';
              return pw.TableRow(children: [
                _tableCell(e.key.label),
                _tableCell(_currencyFormat.format(e.value)),
                _tableCell('$pct%'),
              ]);
            }),
          ],
        ),

        pw.SizedBox(height: 24),

        // Transactions
        pw.Text('Список транзакций',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(2),
            1: const pw.FlexColumnWidth(1),
            2: const pw.FlexColumnWidth(1.5),
            3: const pw.FlexColumnWidth(1),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _tableCell('Название', bold: true),
                _tableCell('Дата', bold: true),
                _tableCell('Сумма', bold: true),
                _tableCell('Тип', bold: true),
              ],
            ),
            ...transactions.map((t) => pw.TableRow(children: [
              _tableCell(t.title),
              _tableCell(_dateFormat.format(t.date)),
              _tableCell(_currencyFormat.format(t.amount)),
              _tableCell(t.type == TransactionType.income ? 'Доход' : 'Расход'),
            ])),
          ],
        ),
      ],
    ));

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/report_${month.year}_${month.month}.pdf');
    await file.writeAsBytes(await pdf.save());
    await Share.shareXFiles([XFile(file.path)],
        text: 'Финансовый отчёт $monthLabel');
  }

  static pw.Widget _pdfCard(String title, String value,
      PdfColor bg, PdfColor textColor) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: pw.TextStyle(color: textColor, fontSize: 11)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: pw.TextStyle(
              color: textColor,
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            )),
          ],
        ),
      ),
    );
  }

  static pw.Widget _tableCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          )),
    );
  }

  static Future<void> exportToExcel({
    required List<Transaction> transactions,
    required DateTime month,
    required double totalIncome,
    required double totalExpenses,
    required Map<ExpenseCategory, double> byCategory,
  }) async {
    final excel = Excel.createExcel();
    final monthLabel = DateFormat('MM_yyyy').format(month);

    // Sheet 1: Transactions
    final txSheet = excel['Транзакции'];
    txSheet.appendRow([
      TextCellValue('Название'),
      TextCellValue('Дата'),
      TextCellValue('Сумма'),
      TextCellValue('Тип'),
      TextCellValue('Категория'),
      TextCellValue('Заметка'),
    ]);
    for (final t in transactions) {
      txSheet.appendRow([
        TextCellValue(t.title),
        TextCellValue(_dateFormat.format(t.date)),
        DoubleCellValue(t.amount),
        TextCellValue(t.type == TransactionType.income ? 'Доход' : 'Расход'),
        TextCellValue(t.category.label),
        TextCellValue(t.note ?? ''),
      ]);
    }

    // Sheet 2: Summary
    final sumSheet = excel['Сводка'];
    sumSheet.appendRow([TextCellValue('Показатель'), TextCellValue('Сумма')]);
    sumSheet.appendRow([TextCellValue('Доходы'), DoubleCellValue(totalIncome)]);
    sumSheet.appendRow([TextCellValue('Расходы'), DoubleCellValue(totalExpenses)]);
    sumSheet.appendRow([TextCellValue('Баланс'), DoubleCellValue(totalIncome - totalExpenses)]);
    sumSheet.appendRow([TextCellValue('')]);
    sumSheet.appendRow([TextCellValue('Расходы по категориям'), TextCellValue('')]);
    for (final e in byCategory.entries) {
      sumSheet.appendRow([TextCellValue(e.key.label), DoubleCellValue(e.value)]);
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/report_$monthLabel.xlsx');
    final bytes = excel.save();
    if (bytes != null) {
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)],
          text: 'Финансовый отчёт $monthLabel');
    }
  }

  static Future<void> exportGroupReport(TripGroup group) async {
    final pdf = pw.Document();
    final debts = group.getDebtSummaries();

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        pw.Text('${group.emoji} ${group.name}',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text('Создана: ${_dateFormat.format(group.createdAt)}',
            style: const pw.TextStyle(color: PdfColors.grey600)),
        pw.SizedBox(height: 16),

        pw.Text('Участники',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Wrap(
          spacing: 8,
          children: group.members.map((m) => pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue100,
              borderRadius: pw.BorderRadius.circular(16),
            ),
            child: pw.Text(m.name,
                style: const pw.TextStyle(color: PdfColors.blue800)),
          )).toList(),
        ),

        pw.SizedBox(height: 20),
        pw.Text('Расходы',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _tableCell('Описание', bold: true),
                _tableCell('Сумма', bold: true),
                _tableCell('Оплатил', bold: true),
                _tableCell('Делится между', bold: true),
              ],
            ),
            ...group.expenses.map((e) {
              final payer = group.members.firstWhere((m) => m.id == e.paidById).name;
              final splitNames = e.splitBetween.map((id) =>
              group.members.firstWhere((m) => m.id == id).name).join(', ');
              return pw.TableRow(children: [
                _tableCell(e.description),
                _tableCell(_currencyFormat.format(e.totalAmount)),
                _tableCell(payer),
                _tableCell(splitNames),
              ]);
            }),
          ],
        ),

        pw.SizedBox(height: 20),
        pw.Text('Итого: ${_currencyFormat.format(group.totalExpenses)}',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),

        if (debts.isNotEmpty) ...[
          pw.SizedBox(height: 20),
          pw.Text('Кто кому должен',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          ...debts.map((d) => pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 6),
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.orange50,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              '${d.fromName} → ${d.toName}: ${_currencyFormat.format(d.amount)}',
              style: const pw.TextStyle(color: PdfColors.orange900),
            ),
          )),
        ],
      ],
    ));

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/group_${group.name}.pdf');
    await file.writeAsBytes(await pdf.save());
    await Share.shareXFiles([XFile(file.path)],
        text: 'Отчёт по группе "${group.name}"');
  }
}