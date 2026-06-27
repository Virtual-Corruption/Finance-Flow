import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/finance_models.dart';

class ExportService {
  final _money = NumberFormat.currency(locale: 'en_GB', symbol: '£');
  final _date = DateFormat('dd MMM yyyy');

  Uint8List buildCsv({
    required List<Invoice> invoices,
    required List<Expense> expenses,
  }) {
    final rows = <List<String>>[
      ['type', 'date', 'reference', 'category', 'amount', 'taxDeductible'],
      ...invoices.map(
        (invoice) => [
          'income',
          invoice.issueDate.toIso8601String(),
          invoice.number,
          'invoice',
          invoice.grossTotal.toStringAsFixed(2),
          '',
        ],
      ),
      ...expenses.map(
        (expense) => [
          'expense',
          expense.date.toIso8601String(),
          expense.description,
          expense.category.name,
          expense.amount.toStringAsFixed(2),
          expense.taxDeductible.toString(),
        ],
      ),
    ];
    return Uint8List.fromList(
      utf8.encode(rows.map((row) => row.map(_escape).join(',')).join('\n')),
    );
  }

  Future<Uint8List> buildReportPdf({
    required DateTime start,
    required DateTime end,
    required List<Invoice> invoices,
    required List<Expense> expenses,
  }) {
    final income = invoices.fold<double>(
      0,
      (total, item) => total + item.grossTotal,
    );
    final expenseTotal = expenses.fold<double>(
      0,
      (total, item) => total + item.amount,
    );
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text('FinanceFlow Report', style: pw.TextStyle(fontSize: 24)),
          pw.Text('${_date.format(start)} - ${_date.format(end)}'),
          pw.SizedBox(height: 18),
          pw.TableHelper.fromTextArray(
            headers: ['Metric', 'Amount'],
            data: [
              ['Income', _money.format(income)],
              ['Expenses', _money.format(expenseTotal)],
              ['Net profit', _money.format(income - expenseTotal)],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Invoices'),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Invoice', 'Gross', 'Tax', 'Net after tax'],
            data: invoices
                .map(
                  (invoice) => [
                    _date.format(invoice.issueDate),
                    invoice.number,
                    _money.format(invoice.grossTotal),
                    _money.format(invoice.estimatedTax),
                    _money.format(invoice.netAfterTax),
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    return doc.save();
  }

  Future<Uint8List> buildInvoicePdf({
    required Invoice invoice,
    required UserProfile profile,
  }) {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text('Invoice', style: pw.TextStyle(fontSize: 28)),
          pw.Text(invoice.number),
          pw.Text(
            '${_date.format(invoice.periodStart)} - ${_date.format(invoice.periodEnd)}',
          ),
          pw.SizedBox(height: 16),
          pw.Text(profile.fullName),
          pw.Text(profile.address),
          pw.Text(profile.email),
          pw.Text(profile.phone),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Summary', 'Amount'],
            data: [
              ['Subtotal', _money.format(invoice.subtotal)],
              ['Reimbursements', _money.format(invoice.reimbursements)],
              ['Deductions', _money.format(invoice.deductions)],
              ['Gross total payable', _money.format(invoice.grossTotal)],
              ['Estimated tax', _money.format(invoice.estimatedTax)],
              ['Net after tax', _money.format(invoice.netAfterTax)],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Payment details'),
          pw.Text('Bank: ${profile.bankName}'),
          pw.Text('Sort code: ${profile.sortCode}'),
          pw.Text('Account number: ${profile.accountNumber}'),
          pw.Text('UTR: ${profile.utr}'),
          pw.Text('NI: ${profile.niNumber}'),
        ],
      ),
    );
    return doc.save();
  }

  String _escape(String value) => '"${value.replaceAll('"', '""')}"';
}
