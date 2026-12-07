import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import 'analytics_service.dart';

typedef CsvShareHandler = Future<void> Function(
  String csvContent,
  String filename,
  String subject,
);

typedef PdfShareHandler = Future<void> Function(
  Uint8List pdfBytes,
  String filename,
);

class ExportService {
  ExportService({
    this.onShareCsv,
    this.onSharePdf,
  });

  final CsvShareHandler? onShareCsv;
  final PdfShareHandler? onSharePdf;

  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd HH:mm');
  static final DateFormat _shortDateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _fileStampFormat = DateFormat('yyyy-MM');

  static String buildCsv(
    List<TransactionModel> transactions, {
    required String currencyCode,
  }) {
    final sorted = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    final buffer = StringBuffer();
    buffer.writeln(
      'ID,Date,Title,Type,Category,Payment Method,Amount,Currency,Notes',
    );

    for (final tx in sorted) {
      final signedAmount = tx.isIncome ? tx.amount : -tx.amount;
      final row = [
        _escapeCsvField(tx.id),
        _escapeCsvField(_isoDateFormat.format(tx.date)),
        _escapeCsvField(_sanitizeFormula(tx.title)),
        _escapeCsvField(tx.type.name),
        _escapeCsvField(tx.category.label),
        _escapeCsvField(tx.paymentMethod.label),
        signedAmount.toStringAsFixed(2),
        _escapeCsvField(currencyCode),
        _escapeCsvField(_sanitizeFormula(tx.note)),
      ];
      buffer.writeln(row.join(','));
    }

    return buffer.toString();
  }

  static String _sanitizeFormula(String value) {
    final trimmed = value.trimLeft();
    if (trimmed.isEmpty) return value;
    final first = trimmed[0];
    final rawFirst = value.isNotEmpty ? value[0] : '';
    if (first == '=' ||
        first == '+' ||
        first == '-' ||
        first == '@' ||
        rawFirst == '\t' ||
        rawFirst == '\r') {
      return "'$value";
    }
    return value;
  }

  static String _escapeCsvField(String value) {
    final normalized = value.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (normalized.contains(',') ||
        normalized.contains('"') ||
        normalized.contains('\n')) {
      final escaped = normalized.replaceAll('"', '""');
      return '"$escaped"';
    }
    return normalized;
  }

  static String _pdfMoney(
    double amount,
    String currencyCode, {
    bool showPlus = false,
  }) {
    final absFormatted = NumberFormat('#,##0.00', 'en_US').format(amount.abs());
    final prefix = amount < 0
        ? '-'
        : (showPlus && amount > 0 ? '+' : '');
    return '$prefix$currencyCode $absFormatted';
  }

  static Future<Uint8List> buildPdfBytes({
    required List<TransactionModel> transactions,
    required MonthlySummary summary,
    required List<CategoryBreakdown> breakdown,
    required DateTime month,
    required String currencyCode,
    String? ownerLabel,
  }) async {
    final doc = pw.Document(
      title: '${AppStrings.appName} - ${AppFormatters.monthYear(month)}',
      author: ownerLabel ?? AppStrings.appName,
    );

    final sortedTx = [...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final generatedLabel = DateFormat('MMM d, yyyy HH:mm').format(DateTime.now());
    final monthLabel = AppFormatters.monthYear(month);
    final savingsPct = (summary.savingsRate * 100).round();

    const tealPrimary = PdfColor.fromInt(0xFF0F766E);
    const tealLight = PdfColor.fromInt(0xFFF0FDFA);
    const slateBorder = PdfColor.fromInt(0xFFCBD5E1);
    const slateMuted = PdfColor.fromInt(0xFF64748B);
    const incomeGreen = PdfColor.fromInt(0xFF0E9F6E);
    const expenseRed = PdfColor.fromInt(0xFFE11D48);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              '${AppStrings.appName} Financial Report - $monthLabel',
              style: const pw.TextStyle(fontSize: 9, color: slateMuted),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: slateMuted),
            ),
          ],
        ),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: tealLight,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: tealPrimary, width: 1),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      AppStrings.appName,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: tealPrimary,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Monthly Statement - $monthLabel',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (ownerLabel != null && ownerLabel.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Account: ${ownerLabel.trim()}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: slateMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Generated',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: slateMuted,
                      ),
                    ),
                    pw.Text(
                      generatedLabel,
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Entries: ${sortedTx.length}',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: slateMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: _pdfMetricBox(
                  title: AppStrings.totalIncome,
                  value: _pdfMoney(summary.totalIncome, currencyCode),
                  valueColor: incomeGreen,
                  borderColor: slateBorder,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _pdfMetricBox(
                  title: AppStrings.totalExpenses,
                  value: _pdfMoney(summary.totalExpense, currencyCode),
                  valueColor: expenseRed,
                  borderColor: slateBorder,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _pdfMetricBox(
                  title: 'Net Balance',
                  value: _pdfMoney(summary.netBalance, currencyCode),
                  valueColor: summary.netBalance >= 0 ? tealPrimary : expenseRed,
                  borderColor: slateBorder,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _pdfMetricBox(
                  title: AppStrings.savingsRate,
                  value: '$savingsPct%',
                  valueColor: tealPrimary,
                  borderColor: slateBorder,
                ),
              ),
            ],
          ),
          if (breakdown.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              AppStrings.spendingBreakdown,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: tealPrimary),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              border: pw.TableBorder.all(color: slateBorder, width: 0.5),
              headers: const ['Category', 'Count', 'Share', 'Total'],
              data: breakdown.map((item) {
                return [
                  item.category.label,
                  '${item.count}',
                  '${(item.percentage * 100).toStringAsFixed(1)}%',
                  _pdfMoney(item.amount, currencyCode),
                ];
              }).toList(),
            ),
          ],
          pw.SizedBox(height: 18),
          pw.Text(
            AppStrings.titleTransactions,
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          if (sortedTx.isEmpty)
            pw.Text(
              AppStrings.noTransactionsThisMonth,
              style: const pw.TextStyle(fontSize: 10, color: slateMuted),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: tealPrimary),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 5,
              ),
              border: pw.TableBorder.all(color: slateBorder, width: 0.5),
              headers: const ['Date', 'Title', 'Category', 'Method', 'Amount'],
              data: sortedTx.map((tx) {
                return [
                  _shortDateFormat.format(tx.date),
                  tx.title,
                  tx.category.label,
                  tx.paymentMethod.label,
                  _pdfMoney(tx.signedAmount, currencyCode, showPlus: true),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _pdfMetricBox({
    required String title,
    required String value,
    required PdfColor valueColor,
    required PdfColor borderColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: borderColor, width: 0.7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColor.fromInt(0xFF64748B),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> exportTransactionsCsv({
    required List<TransactionModel> transactions,
    required String currencyCode,
    DateTime? month,
  }) async {
    final csv = buildCsv(transactions, currencyCode: currencyCode);
    final stamp = month != null ? _fileStampFormat.format(month) : 'all';
    final filename = 'budgetly_transactions_$stamp.csv';
    final subject = month != null
        ? '${AppStrings.appName} Transactions (${AppFormatters.monthYear(month)})'
        : '${AppStrings.appName} All Transactions';

    if (onShareCsv != null) {
      await onShareCsv!(csv, filename, subject);
      return;
    }

    final rootDir = await getTemporaryDirectory();
    final exportDir = Directory('${rootDir.path}/budgetly_exports');
    await _cleanupStaleExports(exportDir);
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    final file = File('${exportDir.path}/$filename');
    await file.writeAsBytes(utf8.encode(csv), flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv', name: filename)],
        subject: subject,
      ),
    );
  }

  Future<void> _cleanupStaleExports(Directory exportDir) async {
    try {
      if (!await exportDir.exists()) return;
      final cutoff = DateTime.now().subtract(const Duration(minutes: 5));
      await for (final entity in exportDir.list()) {
        if (entity is File) {
          final stat = await entity.stat();
          if (stat.modified.isBefore(cutoff)) {
            await entity.delete();
          }
        }
      }
    } catch (_) {
      // Best-effort temp cleanup should not block export.
    }
  }

  Future<void> exportMonthlyPdf({
    required List<TransactionModel> transactions,
    required MonthlySummary summary,
    required List<CategoryBreakdown> breakdown,
    required DateTime month,
    required String currencyCode,
    String? ownerLabel,
  }) async {
    final bytes = await buildPdfBytes(
      transactions: transactions,
      summary: summary,
      breakdown: breakdown,
      month: month,
      currencyCode: currencyCode,
      ownerLabel: ownerLabel,
    );
    final filename = 'budgetly_report_${_fileStampFormat.format(month)}.pdf';

    if (onSharePdf != null) {
      await onSharePdf!(bytes, filename);
      return;
    }

    await Printing.sharePdf(bytes: bytes, filename: filename);
  }
}
