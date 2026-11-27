import 'package:flutter/material.dart';
import 'package:societybox/core/design_system/app_theme.dart';

/// Card rendered off-screen and captured as a PNG when sharing Interest &
/// Confirmation counts.
class InterestConfirmationShareCard extends StatelessWidget {
  const InterestConfirmationShareCard({
    super.key,
    required this.societyName,
    required this.campaignTitle,
    required this.interestedCount,
    required this.maybeCount,
    required this.confirmedCount,
  });

  final String societyName;
  final String campaignTitle;
  final int interestedCount;
  final int maybeCount;
  final int confirmedCount;

  @override
  Widget build(BuildContext context) {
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
              'Interest & Confirmation',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
            ),
            const SizedBox(height: SbSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Interest',
                    count: interestedCount,
                    color: Colors.blue.shade700,
                  ),
                ),
                const SizedBox(width: SbSpacing.sm),
                Expanded(
                  child: _StatTile(
                    label: 'Maybe',
                    count: maybeCount,
                    color: Colors.orange.shade700,
                  ),
                ),
                const SizedBox(width: SbSpacing.sm),
                Expanded(
                  child: _StatTile(
                    label: 'Confirmed',
                    count: confirmedCount,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SbSpacing.sm,
        vertical: SbSpacing.md,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
