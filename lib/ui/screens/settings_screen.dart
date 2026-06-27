import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/finance_models.dart';
import '../../main.dart';
import 'setup_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.finance.profile!;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('Personal Details', [
            _tile('Full Name', profile.fullName),
            _tile('Address', profile.address),
            _tile('Email', profile.email),
            _tile('Phone', profile.phone),
          ]),
          _section('Financial Details', [
            _tile('NI Number', profile.niNumber),
            _tile('UTR', profile.utr),
            _tile('Bank Name', profile.bankName),
            _tile('Sort Code', profile.sortCode),
            _tile('Account Number', profile.accountNumber),
          ]),
          _section('Invoice Settings', [
            _tile(
              'Rate',
              profile.rateMode == RateMode.daily
                  ? _money(profile.dailyRate)
                  : '${_money(profile.hourlyRate)} / hour',
            ),
            _tile(
              'Invoice Prefix',
              profile.invoicePrefix.isEmpty
                  ? 'Week-based default'
                  : profile.invoicePrefix,
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit setup details'),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SetupScreen())),
            ),
          ]),
          _taxSection(context, profile),
          _section('Share Invoice Settings', [
            _tile('WhatsApp', profile.shareWhatsAppNumber),
            _tile('Email', profile.shareEmail),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Email sending disabled'),
              subtitle: Text(
                'This local test build does not send emails or sync to cloud.',
              ),
            ),
          ]),
          _section('Reports & Exports', [
            ListTile(
              leading: const Icon(Icons.table_view_outlined),
              title: const Text('Export CSV'),
              onTap: () => _export(context, pdf: false),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Export PDF Report'),
              onTap: () => _export(context, pdf: true),
            ),
          ]),
          _section('Data Management', [
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Clear data'),
              subtitle: const Text(
                'Requires local password confirmation. Profile/account stays.',
              ),
              onTap: () => _clearData(context),
            ),
          ]),
          _section('Other', [
            ListTile(
              leading: const Icon(Icons.feedback_outlined),
              title: const Text('Send feedback'),
              onTap: () => Share.share('FinanceFlow feedback: '),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () => context.auth.logout(),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _taxSection(BuildContext context, UserProfile profile) {
    final range = context.finance.currentUkTaxYear();
    final invoices = context.finance.invoicesInRange(range);
    final expenses = context.finance.expensesInRange(range);
    final income = invoices.fold<double>(
      0,
      (total, item) => total + item.grossTotal,
    );
    final expenseTotal = expenses.fold<double>(
      0,
      (total, item) => total + item.amount,
    );
    final profit = income - expenseTotal;
    final owed = profit <= 0 ? 0.0 : profit * (profile.taxRate / 100);
    return _section('Tax Settings', [
      _tile('Tax Rate', '${profile.taxRate.toStringAsFixed(1)}%'),
      _tile('Tax Year', '6 Apr - 5 Apr'),
      _tile('Total Income', _money(income)),
      _tile('Total Expenses', _money(expenseTotal)),
      _tile('Taxable Profit', _money(profit)),
      _tile('Estimated Tax Owed', _money(owed)),
    ]);
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _tile(String label, String value) {
    return ListTile(
      dense: true,
      title: Text(label),
      subtitle: Text(value.isEmpty ? '-' : value),
    );
  }

  Future<void> _export(BuildContext context, {required bool pdf}) async {
    final finance = context.finance;
    final exports = context.exports;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (range == null) return;
    final appRange = AppDateRange(start: range.start, end: range.end);
    final invoices = finance.invoicesInRange(appRange);
    final expenses = finance.expensesInRange(appRange);
    final bytes = pdf
        ? await exports.buildReportPdf(
            start: range.start,
            end: range.end,
            invoices: invoices,
            expenses: expenses,
          )
        : exports.buildCsv(invoices: invoices, expenses: expenses);
    await Share.shareXFiles([
      XFile.fromData(
        bytes,
        name: pdf ? 'financeflow-report.pdf' : 'financeflow-report.csv',
        mimeType: pdf ? 'application/pdf' : 'text/csv',
      ),
    ]);
  }

  Future<void> _clearData(BuildContext context) async {
    final finance = context.finance;
    final messenger = ScaffoldMessenger.of(context);
    final password = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear data'),
        content: TextField(
          controller: password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await finance.clearBusinessData(password.text);
      } catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
    password.dispose();
  }
}

String _money(double value) =>
    NumberFormat.currency(locale: 'en_GB', symbol: '£').format(value);
