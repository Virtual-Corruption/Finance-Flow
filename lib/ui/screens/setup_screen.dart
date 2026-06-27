import 'package:flutter/material.dart';

import '../../core/models/finance_models.dart';
import '../../main.dart';
import '../widgets/app_card.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final controller = PageController();
  int step = 0;
  RateMode rateMode = RateMode.daily;

  final fullName = TextEditingController();
  final address = TextEditingController();
  final phone = TextEditingController();
  final ni = TextEditingController();
  final utr = TextEditingController();
  final bank = TextEditingController();
  final sortCode = TextEditingController();
  final account = TextEditingController();
  final daily = TextEditingController();
  final hourly = TextEditingController();
  final tax = TextEditingController(text: '20');
  final prefix = TextEditingController();
  final shareEmail = TextEditingController();
  final whatsapp = TextEditingController();

  @override
  void initState() {
    super.initState();
    final profile = context.finance.profile;
    if (profile != null) {
      fullName.text = profile.fullName;
      address.text = profile.address;
      phone.text = profile.phone;
      ni.text = profile.niNumber;
      utr.text = profile.utr;
      bank.text = profile.bankName;
      sortCode.text = profile.sortCode;
      account.text = profile.accountNumber;
      rateMode = profile.rateMode;
      daily.text = _num(profile.dailyRate);
      hourly.text = _num(profile.hourlyRate);
      tax.text = _num(profile.taxRate);
      prefix.text = profile.invoicePrefix;
      shareEmail.text = profile.shareEmail;
      whatsapp.text = profile.shareWhatsAppNumber;
    }
  }

  @override
  void dispose() {
    for (final item in [
      fullName,
      address,
      phone,
      ni,
      utr,
      bank,
      sortCode,
      account,
      daily,
      hourly,
      tax,
      prefix,
      shareEmail,
      whatsapp,
    ]) {
      item.dispose();
    }
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm your details')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: LinearProgressIndicator(value: (step + 1) / 4),
            ),
            Expanded(
              child: PageView(
                controller: controller,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (value) => setState(() => step = value),
                children: [
                  _page('Personal Details', [
                    _field(fullName, 'Full Name *'),
                    _field(address, 'Address'),
                    _field(phone, 'Phone'),
                  ]),
                  _page('Financial Details', [
                    _field(ni, 'NI Number *'),
                    _field(utr, 'UTR *'),
                    _field(bank, 'Bank Name'),
                    _field(sortCode, 'Sort Code'),
                    _field(account, 'Account Number'),
                  ]),
                  _page('Work and Tax', [
                    SegmentedButton<RateMode>(
                      segments: const [
                        ButtonSegment(
                          value: RateMode.daily,
                          icon: Icon(Icons.today_outlined),
                          label: Text('Daily'),
                        ),
                        ButtonSegment(
                          value: RateMode.hourly,
                          icon: Icon(Icons.schedule_outlined),
                          label: Text('Hourly'),
                        ),
                      ],
                      selected: {rateMode},
                      onSelectionChanged: (value) =>
                          setState(() => rateMode = value.first),
                    ),
                    _field(
                      rateMode == RateMode.daily ? daily : hourly,
                      rateMode == RateMode.daily
                          ? 'Daily Rate (£) *'
                          : 'Hourly Rate (£) *',
                      number: true,
                    ),
                    _field(tax, 'Tax Rate (%) *', number: true),
                  ]),
                  _page('Invoice Sharing', [
                    _field(prefix, 'Invoice Prefix'),
                    _field(shareEmail, 'Client Email'),
                    _field(whatsapp, 'WhatsApp Number'),
                  ]),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _back,
                        child: const Text('Back'),
                      ),
                    ),
                  if (step > 0) const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: step == 3 ? _finish : _next,
                      child: Text(step == 3 ? 'Confirm' : 'Next'),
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

  Widget _page(String title, List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ...children.expand((item) => [item, const SizedBox(height: 12)]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool number = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label),
    );
  }

  void _next() {
    controller.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _back() {
    controller.previousPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _finish() async {
    final selectedRate = double.tryParse(
      rateMode == RateMode.daily ? daily.text : hourly.text,
    );
    if (fullName.text.trim().isEmpty ||
        ni.text.trim().isEmpty ||
        utr.text.trim().isEmpty ||
        selectedRate == null ||
        selectedRate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complete required fields first.')),
      );
      return;
    }
    final profile = UserProfile(
      fullName: fullName.text.trim(),
      address: address.text.trim(),
      email: context.auth.currentUser?.email ?? '',
      phone: phone.text.trim(),
      niNumber: ni.text.trim(),
      utr: utr.text.trim(),
      bankName: bank.text.trim(),
      sortCode: sortCode.text.trim(),
      accountNumber: account.text.trim(),
      rateMode: rateMode,
      dailyRate: rateMode == RateMode.daily ? selectedRate : selectedRate * 8,
      hourlyRate: rateMode == RateMode.hourly ? selectedRate : selectedRate / 8,
      taxRate: double.tryParse(tax.text) ?? 20,
      invoicePrefix: prefix.text.trim(),
      shareEmail: shareEmail.text.trim(),
      shareWhatsAppNumber: whatsapp.text.trim(),
      completed: true,
    );
    await context.finance.saveProfile(profile);
  }

  String _num(double value) {
    if (value <= 0) return '';
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }
}
