import 'package:flutter/material.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';

/// Card rendered off-screen and captured as a PNG when sharing confirmed
/// participants and payment data.
class ConfirmedParticipantsShareCard extends StatelessWidget {
  const ConfirmedParticipantsShareCard({
    super.key,
    required this.societyName,
    required this.campaignTitle,
    required this.participants,
  });

  final String societyName;
  final String campaignTitle;
  final List<PurchaseParticipant> participants;

  @override
  Widget build(BuildContext context) {
    final totalDue = participants.fold<double>(
      0,
      (sum, p) => sum + p.allocatedAmount,
    );
    final totalPaid = participants.fold<double>(
      0,
      (sum, p) => sum + p.paidAmount,
    );
    final resolvedSociety =
        societyName.trim().isEmpty ? 'Society' : societyName.trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(SbSpacing.lg),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              resolvedSociety,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.blueGrey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              campaignTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              'Confirmed Participants & Payments (${participants.length})',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
            ),
            const SizedBox(height: SbSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: SbSpacing.md,
                vertical: SbSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: SbSpacing.md,
                runSpacing: SbSpacing.xs,
                children: [
                  Text(
                    'Total Due: ₹${totalDue.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    'Total Paid: ₹${totalPaid.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SbSpacing.md),
            for (var i = 0; i < participants.length; i++) ...[
              if (i > 0) Divider(height: SbSpacing.md, color: Colors.grey.shade200),
              _ParticipantShareRow(participant: participants[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _ParticipantShareRow extends StatelessWidget {
  const _ParticipantShareRow({required this.participant});

  final PurchaseParticipant participant;

  @override
  Widget build(BuildContext context) {
    final flatSuffix = participant.flatNumber.trim().isEmpty
        ? ''
        : ' (${participant.flatNumber.trim()})';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${participant.displayName}$flatSuffix',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Due: ₹${participant.allocatedAmount.toStringAsFixed(2)} • Paid: ₹${participant.paidAmount.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.black54,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(width: SbSpacing.sm),
        SbStatusBadge.fromStatus(participant.paymentStatus),
      ],
    );
  }
}
