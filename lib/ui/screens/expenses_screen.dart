import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/finance_models.dart';
import '../../main.dart';
import '../widgets/app_card.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final search = TextEditingController();
  ExpenseCategory? category;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expenses = _filtered(context.finance.expenses);
    final total = expenses.fold<double>(0, (sum, item) => sum + item.amount);
    final deductible = expenses
        .where((item) => item.taxDeductible)
        .fold<double>(0, (sum, item) => sum + item.amount);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(onPressed: _addExpense, icon: const Icon(Icons.add)),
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
                hintText: 'Search expenses',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: category == null,
                  onSelected: (_) => setState(() => category = null),
                ),
                const SizedBox(width: 8),
                ...ExpenseCategory.values.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.name),
                      selected: category == item,
                      onSelected: (_) => setState(() => category = item),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        child: _summary('Total expenses', _money(total)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppCard(
                        child: _summary('Tax deductible', _money(deductible)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (expenses.isEmpty)
                  const Center(child: Text('No expenses found'))
                else
                  ...expenses.map(
                    (expense) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        tileColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        leading: const Icon(Icons.receipt_outlined),
                        title: Text(
                          expense.description.isEmpty
                              ? expense.category.name
                              : expense.description,
                        ),
                        subtitle: Text(
                          '${expense.category.name} - ${DateFormat('dd MMM yyyy').format(expense.date)}${expense.taxDeductible ? ' - deductible' : ''}',
                        ),
                        trailing: Text(_money(expense.amount)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExpense,
        icon: const Icon(Icons.add),
        label: const Text('Expense'),
      ),
    );
  }

  List<Expense> _filtered(List<Expense> source) {
    final query = search.text.trim().toLowerCase();
    return source.where((expense) {
      final matchesSearch =
          query.isEmpty ||
          expense.description.toLowerCase().contains(query) ||
          expense.category.name.contains(query);
      final matchesCategory = category == null || expense.category == category;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Widget _summary(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Future<void> _addExpense() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _ExpenseForm(),
    );
  }
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm();

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final amount = TextEditingController();
  final description = TextEditingController();
  ExpenseCategory category = ExpenseCategory.other;
  DateTime date = DateTime.now();
  bool taxDeductible = true;
  String? receiptName;

  @override
  void dispose() {
    amount.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Add Expense',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<ExpenseCategory>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: ExpenseCategory.values
                  .map(
                    (item) =>
                        DropdownMenuItem(value: item, child: Text(item.name)),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => category = value ?? category),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: description,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            SwitchListTile(
              value: taxDeductible,
              onChanged: (value) => setState(() => taxDeductible = value),
              title: const Text('Tax deductible'),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(DateFormat('dd MMM yyyy').format(date)),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(DateTime.now().year + 5),
                  initialDate: date,
                );
                if (picked != null) setState(() => date = picked);
              },
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await FilePicker.platform.pickFiles(
                  type: FileType.image,
                );
                if (picked != null && picked.files.isNotEmpty) {
                  setState(() => receiptName = picked.files.first.name);
                }
              },
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(receiptName ?? 'Upload receipt photo'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Save expense'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final parsed = double.tryParse(amount.text);
    if (parsed == null || parsed <= 0) return;
    await context.finance.addExpense(
      Expense(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        category: category,
        amount: parsed,
        date: date,
        description: description.text.trim(),
        taxDeductible: taxDeductible,
        receiptName: receiptName,
      ),
    );
    if (mounted) Navigator.pop(context);
  }
}

String _money(double value) =>
    NumberFormat.currency(locale: 'en_GB', symbol: '£').format(value);
