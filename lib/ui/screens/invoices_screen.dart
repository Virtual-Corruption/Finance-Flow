import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/finance_models.dart';
import '../../main.dart';
import '../widgets/app_card.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  final search = TextEditingController();
  DateTimeRange? range;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invoices = _filtered(context.finance.invoices);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoices'),
        actions: [
          IconButton(
            onPressed: _pickRange,
            icon: const Icon(Icons.filter_alt_outlined),
          ),
          IconButton(onPressed: _createInvoice, icon: const Icon(Icons.add)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search invoices',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: invoices.isEmpty
                ? const Center(child: Text('No invoices yet'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: invoices.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final invoice = invoices[index];
                      return ListTile(
                        tileColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        leading: const Icon(Icons.description_outlined),
                        title: Text(invoice.number),
                        subtitle: Text(
                          '${_date(invoice.periodStart)} - ${_date(invoice.periodEnd)}',
                        ),
                        trailing: Text(_money(invoice.grossTotal)),
                        onTap: () => _showInvoice(invoice),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createInvoice,
        icon: const Icon(Icons.add),
        label: const Text('Invoice'),
      ),
    );
  }

  List<Invoice> _filtered(List<Invoice> source) {
    final query = search.text.trim().toLowerCase();
    return source.where((invoice) {
      final matchesSearch =
          query.isEmpty || invoice.number.toLowerCase().contains(query);
      final matchesRange =
          range == null ||
          (!invoice.issueDate.isBefore(range!.start) &&
              !invoice.issueDate.isAfter(range!.end));
      return matchesSearch && matchesRange;
    }).toList();
  }

  Future<void> _pickRange() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 5),
      initialDateRange: range,
    );
    if (selected != null) setState(() => range = selected);
  }

  Future<void> _createInvoice() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _InvoiceCreator(),
    );
  }

  Future<void> _showInvoice(Invoice invoice) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              invoice.number,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _row('Gross total', _money(invoice.grossTotal)),
            _row('Estimated tax', _money(invoice.estimatedTax)),
            _row('Net after tax', _money(invoice.netAfterTax)),
            _row('PDF', invoice.pdfName),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final finance = context.finance;
                await Share.share(
                  'Hello, here is my invoice: ${invoice.number}',
                );
                if (context.mounted) {
                  await finance.markInvoiceShared(invoice.id, email: false);
                }
              },
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share again'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Email sending is disabled in local testing mode.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.email_outlined),
              label: const Text('Email disabled for testing'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceCreator extends StatefulWidget {
  const _InvoiceCreator();

  @override
  State<_InvoiceCreator> createState() => _InvoiceCreatorState();
}

class _InvoiceCreatorState extends State<_InvoiceCreator> {
  final selected = <String>{};
  final reimbursements = TextEditingController(text: '0');
  final deductions = TextEditingController(text: '0');
  int page = 0;

  @override
  void dispose() {
    reimbursements.dispose();
    deductions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final workdays = context.finance.workdays
        .where((item) => item.amount > 0 && !item.invoiced)
        .toList();
    final selectedWorkdays = workdays
        .where((item) => selected.contains(item.id))
        .toList();
    final subtotal = selectedWorkdays.fold<double>(
      0,
      (total, item) => total + item.amount,
    );
    final reimb = double.tryParse(reimbursements.text) ?? 0;
    final ded = double.tryParse(deductions.text) ?? 0;
    final gross = subtotal + reimb - ded;
    final profile = context.finance.profile!;
    final tax = gross * profile.taxRate / 100;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Column(
          children: [
            LinearProgressIndicator(value: (page + 1) / 3),
            const SizedBox(height: 12),
            Expanded(
              child: IndexedStack(
                index: page,
                children: [
                  ListView(
                    children: [
                      const Text(
                        'Page 1 - Select Days',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (workdays.isEmpty)
                        const Text('Add workdays in the calendar first.'),
                      ...workdays.map(
                        (item) => CheckboxListTile(
                          value: selected.contains(item.id),
                          title: Text(_date(item.date)),
                          subtitle: Text(
                            '${item.status.name} - ${_money(item.amount)}',
                          ),
                          onChanged: (value) => setState(() {
                            value == true
                                ? selected.add(item.id)
                                : selected.remove(item.id);
                          }),
                        ),
                      ),
                    ],
                  ),
                  ListView(
                    children: [
                      const Text(
                        'Page 2 - Invoice Display',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _row('Selected total', _money(subtotal)),
                      TextField(
                        controller: reimbursements,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Reimbursements',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: deductions,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Deductions',
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Suggested expenses'),
                      ...context.finance.expenses.map(
                        (expense) => ListTile(
                          title: Text(
                            expense.description.isEmpty
                                ? expense.category.name
                                : expense.description,
                          ),
                          trailing: Text(_money(expense.amount)),
                        ),
                      ),
                    ],
                  ),
                  ListView(
                    children: [
                      const Text(
                        'Page 3 - Invoice Generated',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(profile.address),
                            Text(profile.email),
                            Text(profile.phone),
                            const Divider(),
                            _row('Gross total', _money(gross)),
                            _row('Estimated tax', _money(tax)),
                            _row('Net after tax', _money(gross - tax)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Row(
              children: [
                if (page > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => page--),
                      child: const Text('Back'),
                    ),
                  ),
                if (page > 0) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: selected.isEmpty
                        ? null
                        : page < 2
                        ? () => setState(() => page++)
                        : () => _finish(selectedWorkdays, reimb, ded),
                    child: Text(page < 2 ? 'Next' : 'Finish and share'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _finish(List<Workday> days, double reimb, double ded) async {
    final invoice = await context.finance.createInvoice(
      selectedWorkdays: days,
      reimbursements: reimb,
      deductions: ded,
    );
    if (!mounted) return;
    final share = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share invoice?'),
        content: const Text(
          'Email is disabled for local testing. The share button will open device sharing only.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("No, don't share"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, share'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (share == true) {
      final finance = context.finance;
      await Share.share('Hello, here is my invoice: ${invoice.number}');
      await finance.markInvoiceShared(invoice.id, email: false);
    }
    if (mounted) Navigator.pop(context);
  }
}

Widget _row(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: Colors.grey)),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

String _money(double value) =>
    NumberFormat.currency(locale: 'en_GB', symbol: '£').format(value);
String _date(DateTime value) => DateFormat('dd MMM yyyy').format(value);
