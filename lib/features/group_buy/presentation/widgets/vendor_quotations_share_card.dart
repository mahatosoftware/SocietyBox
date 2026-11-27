import 'package:flutter/material.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';

/// Card rendered off-screen and captured as a PNG when sharing vendor
/// quotations.
class VendorQuotationsShareCard extends StatelessWidget {
  const VendorQuotationsShareCard({
    super.key,
    required this.societyName,
    required this.campaignTitle,
    required this.quotes,
  });

  final String societyName;
  final String campaignTitle;
  final List<VendorQuotation> quotes;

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
              'Vendor Quotations (${quotes.length})',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
            ),
            const SizedBox(height: SbSpacing.md),
            for (var i = 0; i < quotes.length; i++) ...[
              if (i > 0) Divider(height: SbSpacing.md, color: Colors.grey.shade200),
              _QuotationShareRow(quote: quotes[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuotationShareRow extends StatelessWidget {
  const _QuotationShareRow({required this.quote});

  final VendorQuotation quote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                quote.vendorName,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
            ),
            if (quote.isSelected) ...[
              const SbStatusBadge(label: 'SELECTED', color: Colors.green),
              const SizedBox(width: SbSpacing.sm),
            ],
            Text(
              '₹${quote.netTotal.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Base: ₹${quote.baseTotal} • GST: ₹${quote.gstAmount} • Delivery: ${quote.deliveryDays}d • Warranty: ${quote.warranty}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.black54,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          'Votes: ${quote.voteCount}',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.blueGrey.shade700,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
