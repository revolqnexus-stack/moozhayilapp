import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moozhayil/core/models/installment_ledger.dart';
import 'package:moozhayil/features/goals/widgets/installment_ledger_section.dart';

Map<String, dynamic> _ledgerJson() => {
  'goal_id': 'g-1',
  'scheme_type': 'aura',
  'open_ended': false,
  'summary': {
    'total_installments': 11,
    'paid_count': 1,
    'remaining_count': 10,
    'paid_amount_paise': 3200000,
    'grams_paid': '5.1282',
    'next_due_date': '2026-12-01',
    'overdue_count': 1,
    'has_payment_processing': false,
    'plan_status': 'contribution_due',
  },
  'installments': [
    {
      'number': 1,
      'due_date': '2026-11-01',
      'status': 'paid',
      'amount_due_paise': 3200000,
      'amount_paid_paise': 3200000,
      'days_overdue': 0,
      'receipts': [
        {
          'receipt_number': 'MZ-20261102-AAAAAAA1',
          'contribution_id': 'c-1',
          'amount_paise': 3200000,
          'grams_credited': '5.1282',
          'gold_rate_per_gram_paise': 624000,
          'paid_at': '2026-11-02T05:00:00.000Z',
          'channel': 'app',
          'transaction_id': 'tx-1',
          'provider_payment_id': 'pay_123',
          'provider_order_id': 'order_123',
        },
      ],
      'last_failure': null,
    },
    {
      'number': 2,
      'due_date': '2026-12-01',
      'status': 'overdue',
      'amount_due_paise': 3200000,
      'amount_paid_paise': 0,
      'days_overdue': 4,
      'receipts': <Map<String, dynamic>>[],
      'last_failure': {'at': '2026-12-02T05:00:00.000Z', 'reason': 'Declined'},
    },
  ],
  'receipts': <Map<String, dynamic>>[],
};

void main() {
  test('parses the server ledger', () {
    final ledger = InstallmentLedger.fromJson(_ledgerJson());
    expect(ledger.summary.paidCount, 1);
    expect(
      ledger.installments.first.receipts.first.providerPaymentId,
      'pay_123',
    );
    expect(ledger.installments.last.lastFailure?.reason, 'Declined');
  });

  test('formats dates in IST', () {
    expect(formatLedgerDate('2026-12-01'), '1 Dec 2026');
    // 18:45 UTC on 31 Oct is 00:15 IST on 1 Nov.
    expect(
      formatIstInstant('2026-10-31T18:45:00.000Z'),
      '1 Nov 2026, 12:15 am IST',
    );
  });

  testWidgets('shows paid, overdue and the receipt', (tester) async {
    final ledger = InstallmentLedger.fromJson(_ledgerJson());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: InstallmentLedgerSection(
              ledger: ledger,
              goalName: 'Wedding',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 of 11 paid'), findsOneWidget);
    // Summary stat label + the paid row's status pill.
    expect(find.text('PAID'), findsNWidgets(2));
    expect(find.text('OVERDUE · 4D'), findsOneWidget);
    expect(find.text('1 installment is overdue.'), findsOneWidget);
    expect(find.textContaining('did not go through'), findsOneWidget);

    await tester.tap(find.text('Installment 1'));
    await tester.pumpAndSettle();
    expect(find.text('PAYMENT RECEIPT'), findsOneWidget);
    expect(find.text('MZ-20261102-AAAAAAA1'), findsOneWidget);
    expect(find.text('pay_123'), findsOneWidget);
  });
}
