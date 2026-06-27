import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/finance_models.dart';
import '../../main.dart';
import '../widgets/app_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.finance;
    final invoices = finance.invoices;
    final expenses = finance.expenses;
    final income = invoices.fold<double>(
      0,
      (total, item) => total + item.grossTotal,
    );
    final expenseTotal = expenses.fold<double>(
      0,
      (total, item) => total + item.amount,
    );
    final now = DateTime.now();
    final monthWorkdays = finance.workdays
        .where(
          (item) => item.date.year == now.year && item.date.month == now.month,
        )
        .toList();
    final money = NumberFormat.currency(locale: 'en_GB', symbol: '£');

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final twoColumns = constraints.maxWidth > 680;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Metric(
                    title: 'Last invoice',
                    value: invoices.isEmpty
                        ? 'Not sent yet'
                        : _ago(invoices.first.issueDate),
                    icon: Icons.schedule_outlined,
                    wide: twoColumns,
                  ),
                  _Metric(
                    title: 'Income',
                    value: money.format(income),
                    icon: Icons.trending_up,
                    wide: twoColumns,
                  ),
                  _Metric(
                    title: 'Expenses',
                    value: money.format(expenseTotal),
                    icon: Icons.trending_down,
                    wide: twoColumns,
                  ),
                  _Metric(
                    title: 'Net Profit',
                    value: money.format(income - expenseTotal),
                    icon: Icons.account_balance_wallet_outlined,
                    wide: twoColumns,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Income vs Expenses',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 170,
                      child: BarChart(
                        BarChartData(
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          barGroups: [
                            BarChartGroupData(
                              x: 0,
                              barRods: [
                                BarChartRodData(
                                  toY: income,
                                  color: Colors.green,
                                  width: 36,
                                ),
                              ],
                            ),
                            BarChartGroupData(
                              x: 1,
                              barRods: [
                                BarChartRodData(
                                  toY: expenseTotal,
                                  color: Colors.red,
                                  width: 36,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'This Month Worked Days',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatusChip(
                          'Full',
                          monthWorkdays
                              .where((w) => w.status == DayStatus.full)
                              .length,
                          Colors.green,
                        ),
                        _StatusChip(
                          'Half',
                          monthWorkdays
                              .where((w) => w.status == DayStatus.half)
                              .length,
                          Colors.amber,
                        ),
                        _StatusChip(
                          'Not worked',
                          monthWorkdays
                              .where((w) => w.status == DayStatus.notWorked)
                              .length,
                          Colors.red,
                        ),
                        _StatusChip(
                          'Custom',
                          monthWorkdays
                              .where((w) => w.status == DayStatus.custom)
                              .length,
                          Colors.purple,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _ago(DateTime date) {
    final days = DateTime.now().difference(date).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return '1 day ago';
    return '$days days ago';
  }
}

class _Metric extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool wide;

  const _Metric({
    required this.title,
    required this.value,
    required this.icon,
    required this.wide,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: wide ? 260 : double.infinity,
      child: AppCard(
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF155DFC)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.grey)),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatusChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: CircleAvatar(radius: 5, backgroundColor: color),
      label: Text('$label: $value'),
    );
  }
}
