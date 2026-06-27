import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/models/finance_models.dart';
import '../../core/services/finance_service.dart';
import '../../main.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    month = DateTime(now.year, now.month);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.finance;
    final days = _daysFor(month);
    final today = FinanceService.normalizeDate(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Work Calendar'),
        actions: [
          IconButton(
            onPressed: () =>
                setState(() => month = DateTime(month.year, month.month - 1)),
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            onPressed: () =>
                setState(() => month = DateTime(month.year, month.month + 1)),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            DateFormat('MMMM yyyy').format(month),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: const [
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
              'Sun',
            ].map((day) => Expanded(child: Center(child: Text(day)))).toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final date = days[index];
              final workday = finance.workdayFor(date);
              final color = _color(workday?.status);
              final currentMonth = date.month == month.month;
              final isToday = FinanceService.normalizeDate(date) == today;
              return InkWell(
                onTap: currentMonth ? () => _setStatus(date, workday) : null,
                child: Container(
                  decoration: BoxDecoration(
                    color: color ?? Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isToday ? Colors.blue : const Color(0xFFE5E7EB),
                      width: isToday ? 2 : 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      color: color == null
                          ? currentMonth
                                ? Colors.black
                                : Colors.grey
                          : Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          const Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _Legend('Green - Full day', Colors.green),
              _Legend('Yellow - Half day', Colors.amber),
              _Legend('Red - Not worked', Colors.red),
              _Legend('Purple - Custom hours', Colors.purple),
              _Legend('Blue - Today', Colors.blue, outline: true),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _setStatus(DateTime date, Workday? existing) async {
    final hours = TextEditingController(
      text: existing?.customHours.toString() ?? '',
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DateFormat('EEEE, dd MMM yyyy').format(date),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            _StatusOption(
              'Full day',
              Icons.check_circle_outline,
              Colors.green,
              () => _save(date, DayStatus.full),
            ),
            _StatusOption(
              'Half day',
              Icons.timelapse_outlined,
              Colors.amber,
              () => _save(date, DayStatus.half),
            ),
            _StatusOption(
              'Not worked',
              Icons.cancel_outlined,
              Colors.red,
              () => _save(date, DayStatus.notWorked),
            ),
            TextField(
              controller: hours,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Custom hours'),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save custom hours'),
                onPressed: () => _save(
                  date,
                  DayStatus.custom,
                  double.tryParse(hours.text) ?? 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    hours.dispose();
  }

  Future<void> _save(
    DateTime date,
    DayStatus status, [
    double customHours = 0,
  ]) async {
    await context.finance.setWorkday(
      date: date,
      status: status,
      customHours: customHours,
    );
    if (mounted) Navigator.pop(context);
  }

  List<DateTime> _daysFor(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final offset = first.weekday - 1;
    final last = DateTime(month.year, month.month + 1, 0);
    final days = <DateTime>[];
    for (var i = 0; i < offset; i++) {
      days.add(first.subtract(Duration(days: offset - i)));
    }
    for (var i = 0; i < last.day; i++) {
      days.add(first.add(Duration(days: i)));
    }
    while (days.length % 7 != 0) {
      days.add(days.last.add(const Duration(days: 1)));
    }
    return days;
  }

  Color? _color(DayStatus? status) {
    return switch (status) {
      DayStatus.full => Colors.green,
      DayStatus.half => Colors.amber,
      DayStatus.notWorked => Colors.red,
      DayStatus.custom => Colors.purple,
      null => null,
    };
  }
}

class _StatusOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatusOption(this.label, this.icon, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label),
      onTap: onTap,
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  final bool outline;

  const _Legend(this.label, this.color, {this.outline = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: outline ? Colors.white : color,
            border: Border.all(color: color, width: outline ? 2 : 1),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}
