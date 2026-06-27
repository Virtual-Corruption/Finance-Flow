enum RateMode { daily, hourly }

enum DayStatus { full, half, notWorked, custom }

enum ExpenseCategory { fuel, tools, food, travel, equipment, other }

class AppDateRange {
  final DateTime start;
  final DateTime end;

  const AppDateRange({required this.start, required this.end});
}

class LocalUser {
  final String id;
  final String email;
  final String password;

  const LocalUser({
    required this.id,
    required this.email,
    required this.password,
  });

  factory LocalUser.fromJson(Map<String, dynamic> json) {
    return LocalUser(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'password': password,
  };
}

class UserProfile {
  final String fullName;
  final String address;
  final String email;
  final String phone;
  final String niNumber;
  final String utr;
  final String bankName;
  final String sortCode;
  final String accountNumber;
  final RateMode rateMode;
  final double dailyRate;
  final double hourlyRate;
  final double taxRate;
  final String invoicePrefix;
  final String shareEmail;
  final String shareWhatsAppNumber;
  final bool completed;

  const UserProfile({
    required this.fullName,
    required this.address,
    required this.email,
    required this.phone,
    required this.niNumber,
    required this.utr,
    required this.bankName,
    required this.sortCode,
    required this.accountNumber,
    required this.rateMode,
    required this.dailyRate,
    required this.hourlyRate,
    required this.taxRate,
    required this.invoicePrefix,
    required this.shareEmail,
    required this.shareWhatsAppNumber,
    required this.completed,
  });

  double get effectiveDailyRate =>
      rateMode == RateMode.hourly ? hourlyRate * 8 : dailyRate;

  double get effectiveHourlyRate =>
      rateMode == RateMode.hourly ? hourlyRate : dailyRate / 8;

  factory UserProfile.empty(String email) => UserProfile(
    fullName: '',
    address: '',
    email: email,
    phone: '',
    niNumber: '',
    utr: '',
    bankName: '',
    sortCode: '',
    accountNumber: '',
    rateMode: RateMode.daily,
    dailyRate: 0,
    hourlyRate: 0,
    taxRate: 20,
    invoicePrefix: '',
    shareEmail: '',
    shareWhatsAppNumber: '',
    completed: false,
  );

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final daily = (json['dailyRate'] as num?)?.toDouble() ?? 0;
    return UserProfile(
      fullName: json['fullName'] ?? '',
      address: json['address'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      niNumber: json['niNumber'] ?? '',
      utr: json['utr'] ?? '',
      bankName: json['bankName'] ?? '',
      sortCode: json['sortCode'] ?? '',
      accountNumber: json['accountNumber'] ?? '',
      rateMode: RateMode.values.firstWhere(
        (mode) => mode.name == (json['rateMode'] ?? RateMode.daily.name),
        orElse: () => RateMode.daily,
      ),
      dailyRate: daily,
      hourlyRate:
          (json['hourlyRate'] as num?)?.toDouble() ??
          (daily > 0 ? daily / 8 : 0),
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 20,
      invoicePrefix: json['invoicePrefix'] ?? '',
      shareEmail: json['shareEmail'] ?? '',
      shareWhatsAppNumber: json['shareWhatsAppNumber'] ?? '',
      completed: json['completed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'address': address,
    'email': email,
    'phone': phone,
    'niNumber': niNumber,
    'utr': utr,
    'bankName': bankName,
    'sortCode': sortCode,
    'accountNumber': accountNumber,
    'rateMode': rateMode.name,
    'dailyRate': dailyRate,
    'hourlyRate': hourlyRate,
    'taxRate': taxRate,
    'invoicePrefix': invoicePrefix,
    'shareEmail': shareEmail,
    'shareWhatsAppNumber': shareWhatsAppNumber,
    'completed': completed,
  };

  UserProfile copyWith({
    String? fullName,
    String? address,
    String? email,
    String? phone,
    String? niNumber,
    String? utr,
    String? bankName,
    String? sortCode,
    String? accountNumber,
    RateMode? rateMode,
    double? dailyRate,
    double? hourlyRate,
    double? taxRate,
    String? invoicePrefix,
    String? shareEmail,
    String? shareWhatsAppNumber,
    bool? completed,
  }) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      address: address ?? this.address,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      niNumber: niNumber ?? this.niNumber,
      utr: utr ?? this.utr,
      bankName: bankName ?? this.bankName,
      sortCode: sortCode ?? this.sortCode,
      accountNumber: accountNumber ?? this.accountNumber,
      rateMode: rateMode ?? this.rateMode,
      dailyRate: dailyRate ?? this.dailyRate,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      taxRate: taxRate ?? this.taxRate,
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      shareEmail: shareEmail ?? this.shareEmail,
      shareWhatsAppNumber: shareWhatsAppNumber ?? this.shareWhatsAppNumber,
      completed: completed ?? this.completed,
    );
  }
}

class Workday {
  final String id;
  final DateTime date;
  final DayStatus status;
  final double dailyRateSnapshot;
  final double hourlyRateSnapshot;
  final double customHours;
  final bool invoiced;
  final String? invoiceId;

  const Workday({
    required this.id,
    required this.date,
    required this.status,
    required this.dailyRateSnapshot,
    required this.hourlyRateSnapshot,
    required this.customHours,
    required this.invoiced,
    this.invoiceId,
  });

  double get hours {
    switch (status) {
      case DayStatus.full:
        return 8;
      case DayStatus.half:
        return 4;
      case DayStatus.notWorked:
        return 0;
      case DayStatus.custom:
        return customHours;
    }
  }

  double get amount {
    switch (status) {
      case DayStatus.full:
        return dailyRateSnapshot;
      case DayStatus.half:
        return dailyRateSnapshot / 2;
      case DayStatus.notWorked:
        return 0;
      case DayStatus.custom:
        return customHours * hourlyRateSnapshot;
    }
  }

  factory Workday.fromJson(Map<String, dynamic> json) {
    return Workday(
      id: json['id'] ?? '',
      date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
      status: DayStatus.values.firstWhere(
        (status) => status.name == (json['status'] ?? DayStatus.full.name),
        orElse: () => DayStatus.full,
      ),
      dailyRateSnapshot: (json['dailyRateSnapshot'] as num?)?.toDouble() ?? 0,
      hourlyRateSnapshot: (json['hourlyRateSnapshot'] as num?)?.toDouble() ?? 0,
      customHours: (json['customHours'] as num?)?.toDouble() ?? 0,
      invoiced: json['invoiced'] ?? false,
      invoiceId: json['invoiceId'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'status': status.name,
    'dailyRateSnapshot': dailyRateSnapshot,
    'hourlyRateSnapshot': hourlyRateSnapshot,
    'customHours': customHours,
    'invoiced': invoiced,
    'invoiceId': invoiceId,
  };

  Workday copyWith({
    DayStatus? status,
    double? dailyRateSnapshot,
    double? hourlyRateSnapshot,
    double? customHours,
    bool? invoiced,
    String? invoiceId,
  }) {
    return Workday(
      id: id,
      date: date,
      status: status ?? this.status,
      dailyRateSnapshot: dailyRateSnapshot ?? this.dailyRateSnapshot,
      hourlyRateSnapshot: hourlyRateSnapshot ?? this.hourlyRateSnapshot,
      customHours: customHours ?? this.customHours,
      invoiced: invoiced ?? this.invoiced,
      invoiceId: invoiceId ?? this.invoiceId,
    );
  }
}

class Expense {
  final String id;
  final ExpenseCategory category;
  final double amount;
  final DateTime date;
  final String description;
  final bool taxDeductible;
  final String? receiptName;

  const Expense({
    required this.id,
    required this.category,
    required this.amount,
    required this.date,
    required this.description,
    required this.taxDeductible,
    this.receiptName,
  });

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] ?? '',
    category: ExpenseCategory.values.firstWhere(
      (category) =>
          category.name == (json['category'] ?? ExpenseCategory.other.name),
      orElse: () => ExpenseCategory.other,
    ),
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
    description: json['description'] ?? '',
    taxDeductible: json['taxDeductible'] ?? true,
    receiptName: json['receiptName'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.name,
    'amount': amount,
    'date': date.toIso8601String(),
    'description': description,
    'taxDeductible': taxDeductible,
    'receiptName': receiptName,
  };
}

class Invoice {
  final String id;
  final String number;
  final DateTime issueDate;
  final DateTime periodStart;
  final DateTime periodEnd;
  final List<String> workdayIds;
  final double subtotal;
  final double reimbursements;
  final double deductions;
  final double grossTotal;
  final double estimatedTax;
  final double netAfterTax;
  final String pdfName;
  final DateTime? emailSharedAt;
  final DateTime? whatsappSharedAt;

  const Invoice({
    required this.id,
    required this.number,
    required this.issueDate,
    required this.periodStart,
    required this.periodEnd,
    required this.workdayIds,
    required this.subtotal,
    required this.reimbursements,
    required this.deductions,
    required this.grossTotal,
    required this.estimatedTax,
    required this.netAfterTax,
    required this.pdfName,
    this.emailSharedAt,
    this.whatsappSharedAt,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
    id: json['id'] ?? '',
    number: json['number'] ?? '',
    issueDate: DateTime.tryParse(json['issueDate'] ?? '') ?? DateTime.now(),
    periodStart: DateTime.tryParse(json['periodStart'] ?? '') ?? DateTime.now(),
    periodEnd: DateTime.tryParse(json['periodEnd'] ?? '') ?? DateTime.now(),
    workdayIds: List<String>.from(json['workdayIds'] ?? []),
    subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
    reimbursements: (json['reimbursements'] as num?)?.toDouble() ?? 0,
    deductions: (json['deductions'] as num?)?.toDouble() ?? 0,
    grossTotal: (json['grossTotal'] as num?)?.toDouble() ?? 0,
    estimatedTax: (json['estimatedTax'] as num?)?.toDouble() ?? 0,
    netAfterTax: (json['netAfterTax'] as num?)?.toDouble() ?? 0,
    pdfName: json['pdfName'] ?? '',
    emailSharedAt: DateTime.tryParse(json['emailSharedAt'] ?? ''),
    whatsappSharedAt: DateTime.tryParse(json['whatsappSharedAt'] ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'issueDate': issueDate.toIso8601String(),
    'periodStart': periodStart.toIso8601String(),
    'periodEnd': periodEnd.toIso8601String(),
    'workdayIds': workdayIds,
    'subtotal': subtotal,
    'reimbursements': reimbursements,
    'deductions': deductions,
    'grossTotal': grossTotal,
    'estimatedTax': estimatedTax,
    'netAfterTax': netAfterTax,
    'pdfName': pdfName,
    'emailSharedAt': emailSharedAt?.toIso8601String(),
    'whatsappSharedAt': whatsappSharedAt?.toIso8601String(),
  };
}
