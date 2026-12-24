import 'package:flutter/material.dart';

import '../../data/membership_repository.dart';
import '../pesos.dart';

class PaymentHistory extends StatelessWidget {
  const PaymentHistory(this.payments, {super.key});
  final List<Payment> payments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        backgroundColor: theme.colorScheme.surfaceContainerLow,
        collapsedBackgroundColor: theme.colorScheme.surfaceContainerLow,
        leading: Icon(
          Icons.receipt_long_outlined,
          color: theme.colorScheme.primary,
        ),
        title: const Text(
          'Payment history',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (payments.isEmpty) const Text('No payments yet.'),
          for (final payment in payments) ...[
            const Divider(height: 24),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(
                  "${payment.provider == 'cash' ? 'Cash' : 'PayMongo'} · ${payment.status}",
                ),
                Text(
                  pesos(payment.amount),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            if (payment.paidAt case final date?)
              Text(
                [
                  MaterialLocalizations.of(context).formatShortDate(date),
                  TimeOfDay.fromDateTime(date).format(context),
                  if (payment.receipt != null) '#${payment.receipt}',
                ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
          ],
        ],
      ),
    );
  }
}
