import 'package:flutter_test/flutter_test.dart';
import 'package:finance_flow_102/core/models/finance_models.dart';

void main() {
  test('daily profile derives hourly rate from an eight hour day', () {
    final profile = _profile(rateMode: RateMode.daily, daily: 240, hourly: 30);

    expect(profile.effectiveDailyRate, 240);
    expect(profile.effectiveHourlyRate, 30);
  });

  test('hourly profile derives full day from eight hours', () {
    final profile = _profile(rateMode: RateMode.hourly, daily: 0, hourly: 35);

    expect(profile.effectiveDailyRate, 280);
    expect(profile.effectiveHourlyRate, 35);
  });

  test('custom workday calculates hours and amount', () {
    final day = Workday(
      id: '2026-01-04',
      date: DateTime(2026, 1, 4),
      status: DayStatus.custom,
      dailyRateSnapshot: 240,
      hourlyRateSnapshot: 30,
      customHours: 6.5,
      invoiced: false,
    );

    expect(day.hours, 6.5);
    expect(day.amount, 195);
  });
}

UserProfile _profile({
  required RateMode rateMode,
  required double daily,
  required double hourly,
}) {
  return UserProfile(
    fullName: 'Test User',
    address: '1 Test Street',
    email: 'test@example.com',
    phone: '07123456789',
    niNumber: 'AB123456C',
    utr: '1234567890',
    bankName: 'Test Bank',
    sortCode: '123456',
    accountNumber: '12345678',
    rateMode: rateMode,
    dailyRate: daily,
    hourlyRate: hourly,
    taxRate: 20,
    invoicePrefix: '',
    shareEmail: '',
    shareWhatsAppNumber: '',
    completed: true,
  );
}
