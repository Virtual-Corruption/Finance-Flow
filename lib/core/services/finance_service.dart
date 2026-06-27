import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../models/finance_models.dart';
import 'auth_service.dart';
import 'local_store.dart';

class FinanceService extends ChangeNotifier {
  final LocalStore _store;
  final AuthService _auth;

  UserProfile? _profile;
  List<Workday> _workdays = [];
  List<Expense> _expenses = [];
  List<Invoice> _invoices = [];
  Map<String, int> _invoiceCounters = {};

  FinanceService(this._store, this._auth);

  UserProfile? get profile => _profile;
  List<Workday> get workdays => List.unmodifiable(_workdays);
  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<Invoice> get invoices => List.unmodifiable(_invoices);
  bool get hasCompletedProfile => _profile?.completed ?? false;

  Future<void> init() async {
    await reload();
    _auth.addListener(reload);
  }

  Future<void> reload() async {
    final user = _auth.currentUser;
    if (user == null) {
      _profile = null;
      _workdays = [];
      _expenses = [];
      _invoices = [];
      _invoiceCounters = {};
      notifyListeners();
      return;
    }

    final data = _store.readUserData(user.id);
    _profile = data['profile'] == null
        ? UserProfile.empty(user.email)
        : UserProfile.fromJson(Map<String, dynamic>.from(data['profile']));
    _workdays = _readList(data, 'workdays').map(Workday.fromJson).toList();
    _expenses = _readList(data, 'expenses').map(Expense.fromJson).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    _invoices = _readList(data, 'invoices').map(Invoice.fromJson).toList()
      ..sort((a, b) => b.issueDate.compareTo(a.issueDate));
    _invoiceCounters = Map<String, int>.from(data['invoiceCounters'] ?? {});
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile.copyWith(completed: true);
    await _persist();
  }

  Future<void> setWorkday({
    required DateTime date,
    required DayStatus status,
    double customHours = 0,
  }) async {
    final profile = _requireProfile();
    final normalized = normalizeDate(date);
    final id = dateId(normalized);
    final existingIndex = _workdays.indexWhere((item) => item.id == id);
    if (existingIndex >= 0 && _workdays[existingIndex].invoiced) return;

    final workday = Workday(
      id: id,
      date: normalized,
      status: status,
      dailyRateSnapshot: profile.effectiveDailyRate,
      hourlyRateSnapshot: profile.effectiveHourlyRate,
      customHours: customHours,
      invoiced: false,
    );
    if (existingIndex >= 0) {
      _workdays[existingIndex] = workday;
    } else {
      _workdays.add(workday);
    }
    _workdays.sort((a, b) => a.date.compareTo(b.date));
    await _persist();
  }

  Future<void> addExpense(Expense expense) async {
    _expenses.add(expense);
    _expenses.sort((a, b) => b.date.compareTo(a.date));
    await _persist();
  }

  Future<Invoice> createInvoice({
    required List<Workday> selectedWorkdays,
    required double reimbursements,
    required double deductions,
  }) async {
    final profile = _requireProfile();
    final payable =
        selectedWorkdays
            .where((item) => !item.invoiced && item.amount > 0)
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    if (payable.isEmpty) {
      throw Exception('Select at least one payable workday.');
    }

    final label = _periodLabel(payable.first.date);
    final count = (_invoiceCounters[label] ?? 0) + 1;
    _invoiceCounters[label] = count;
    final invoiceNumber = count == 1 ? label : '$label - I$count';
    final subtotal = payable.fold<double>(
      0,
      (total, item) => total + item.amount,
    );
    final grossTotal = subtotal + reimbursements - deductions;
    final estimatedTax = grossTotal * (profile.taxRate / 100);
    final now = DateTime.now();
    final invoice = Invoice(
      id: now.microsecondsSinceEpoch.toString(),
      number: invoiceNumber,
      issueDate: now,
      periodStart: payable.first.date,
      periodEnd: payable.last.date,
      workdayIds: payable.map((item) => item.id).toList(),
      subtotal: subtotal,
      reimbursements: reimbursements,
      deductions: deductions,
      grossTotal: grossTotal,
      estimatedTax: estimatedTax,
      netAfterTax: grossTotal - estimatedTax,
      pdfName: '$invoiceNumber.pdf',
    );
    _invoices.insert(0, invoice);
    _workdays = _workdays.map((workday) {
      if (!invoice.workdayIds.contains(workday.id)) return workday;
      return workday.copyWith(invoiced: true, invoiceId: invoice.id);
    }).toList();
    await _persist();
    return invoice;
  }

  Future<void> markInvoiceShared(
    String invoiceId, {
    required bool email,
  }) async {
    _invoices = _invoices.map((invoice) {
      if (invoice.id != invoiceId) return invoice;
      return Invoice(
        id: invoice.id,
        number: invoice.number,
        issueDate: invoice.issueDate,
        periodStart: invoice.periodStart,
        periodEnd: invoice.periodEnd,
        workdayIds: invoice.workdayIds,
        subtotal: invoice.subtotal,
        reimbursements: invoice.reimbursements,
        deductions: invoice.deductions,
        grossTotal: invoice.grossTotal,
        estimatedTax: invoice.estimatedTax,
        netAfterTax: invoice.netAfterTax,
        pdfName: invoice.pdfName,
        emailSharedAt: email ? DateTime.now() : invoice.emailSharedAt,
        whatsappSharedAt: email ? invoice.whatsappSharedAt : DateTime.now(),
      );
    }).toList();
    await _persist();
  }

  Future<void> clearBusinessData(String password) async {
    if (!_auth.validatePassword(password)) {
      throw Exception('Password confirmation failed.');
    }
    final user = _auth.currentUser;
    if (user == null) return;
    await _store.clearUserBusinessData(user.id);
    await reload();
  }

  AppDateRange currentUkTaxYear() {
    final now = DateTime.now();
    final startYear = now.isBefore(DateTime(now.year, 4, 6))
        ? now.year - 1
        : now.year;
    return AppDateRange(
      start: DateTime(startYear, 4, 6),
      end: DateTime(startYear + 1, 4, 5, 23, 59),
    );
  }

  List<Invoice> invoicesInRange(AppDateRange range) {
    return _invoices.where((item) => _inRange(item.issueDate, range)).toList();
  }

  List<Expense> expensesInRange(AppDateRange range) {
    return _expenses.where((item) => _inRange(item.date, range)).toList();
  }

  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static String dateId(DateTime date) {
    final normalized = normalizeDate(date);
    return DateFormat('yyyy-MM-dd').format(normalized);
  }

  Workday? workdayFor(DateTime date) {
    final id = dateId(date);
    final matches = _workdays.where((item) => item.id == id);
    return matches.isEmpty ? null : matches.first;
  }

  Future<void> _persist() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _store.writeUserData(user.id, {
      'profile': _profile?.toJson(),
      'workdays': _workdays.map((item) => item.toJson()).toList(),
      'expenses': _expenses.map((item) => item.toJson()).toList(),
      'invoices': _invoices.map((item) => item.toJson()).toList(),
      'invoiceCounters': _invoiceCounters,
    });
    notifyListeners();
  }

  UserProfile _requireProfile() {
    final profile = _profile;
    if (profile == null) throw Exception('Profile is required.');
    return profile;
  }

  List<Map<String, dynamic>> _readList(Map<String, dynamic> data, String key) {
    return ((data[key] as List<dynamic>?) ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  String _periodLabel(DateTime date) {
    return 'Week ${_isoWeekNumber(date)} - ${DateFormat('MMM yy').format(date)}';
  }

  int _isoWeekNumber(DateTime date) {
    final firstThursday = date.add(Duration(days: 3 - (date.weekday + 6) % 7));
    final firstWeekOfYear = DateTime(firstThursday.year, 1, 4);
    return 1 + ((firstThursday.difference(firstWeekOfYear).inDays) / 7).floor();
  }

  bool _inRange(DateTime date, AppDateRange range) {
    return !date.isBefore(range.start) && !date.isAfter(range.end);
  }
}
