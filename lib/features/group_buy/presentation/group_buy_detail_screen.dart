import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/design_system/widgets/sb_widgets.dart';
import 'package:societybox/core/providers/core_providers.dart';
import 'package:societybox/features/admin_dashboard/data/admin_repository.dart';
import 'package:societybox/features/auth/domain/user_session.dart';
import 'package:societybox/features/auth/providers/auth_providers.dart';
import 'package:societybox/features/group_buy/domain/group_buy_entities.dart';
import 'package:societybox/features/group_buy/presentation/widgets/confirmed_participants_share_card.dart';
import 'package:societybox/features/group_buy/presentation/widgets/interest_confirmation_share_card.dart';
import 'package:societybox/features/group_buy/presentation/widgets/vendor_quotations_share_card.dart';
import 'package:societybox/features/group_buy/providers/group_buy_providers.dart';
import 'package:societybox/features/module_registry/domain/module_definition.dart';
import 'package:societybox/features/module_registry/providers/module_registry_providers.dart';

/// Formats Interest & Confirmation counts with the society name for sharing.
String buildInterestConfirmationShareText({
  required String societyName,
  required String campaignTitle,
  required int interestedCount,
  required int maybeCount,
  required int confirmedCount,
}) {
  final resolvedSociety =
      societyName.trim().isEmpty ? 'Society' : societyName.trim();
  return '$campaignTitle - Interest & Confirmation\n'
      'Society: $resolvedSociety\n'
      'Interest: $interestedCount\n'
      'Maybe: $maybeCount\n'
      'Confirmed: $confirmedCount';
}

class GroupBuyDetailScreen extends ConsumerWidget {
  const GroupBuyDetailScreen({
    super.key,
    required this.campaignId,
    this.initialCampaign,
  });

  final String campaignId;
  final PurchaseCampaign? initialCampaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    final campaigns = ref.watch(groupBuyCampaignsProvider).value ?? const [];
    final campaign = campaigns.cast<PurchaseCampaign?>().firstWhere(
          (c) => c?.id == campaignId,
          orElse: () => initialCampaign,
        );
    final quotes = ref.watch(groupBuyQuotationsProvider(campaignId)).value ?? const [];
    final participants =
        ref.watch(groupBuyParticipantsProvider(campaignId)).value ?? const [];
    final interests =
        ref.watch(groupBuyInterestsProvider(campaignId)).value ?? const {};
    final evaluator = ref.watch(permissionEvaluatorProvider);
    final repo = ref.read(groupBuyRepositoryProvider);

    if (campaign == null || session?.activeSocietyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Campaign Details')),
        body: const SbSkeletonList(),
      );
    }

    final societyId = session!.activeSocietyId!;
    final isOrganizer = campaign.organizerUid == session.uid ||
        evaluator.hasPermission(AppPermissions.groupBuyManage);
    final myInterest = interests[session.uid];
    final interestedCount =
        interests.values.where((r) => r == 'interested').length;
    final maybeCount = interests.values.where((r) => r == 'maybe').length;
    final societyName = (session.activeSociety?.name ?? '').trim().isNotEmpty
        ? session.activeSociety!.name.trim()
        : societyId;

    Future<void> shareCardAsPng({
      required BuildContext originContext,
      required Widget card,
      required String fileName,
      required String subject,
      String? fallbackText,
    }) async {
      Rect? shareOrigin;
      final box = originContext.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        shareOrigin = box.localToGlobal(Offset.zero) & box.size;
      }

      try {
        final pngBytes = await _captureWidgetPng(context, card);
        final result = await ref.read(shareCampaignDataProvider)(
          ShareParams(
            files: [
              XFile.fromData(
                pngBytes,
                mimeType: 'image/png',
                name: fileName,
              ),
            ],
            fileNameOverrides: [fileName],
            subject: subject,
            sharePositionOrigin: shareOrigin,
          ),
        );
        if (result.status == ShareResultStatus.unavailable &&
            fallbackText != null &&
            context.mounted) {
          await Clipboard.setData(ClipboardData(text: fallbackText));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Interest & Confirmation data copied to clipboard.'),
              ),
            );
          }
        }
      } catch (e) {
        if (fallbackText != null) {
          await Clipboard.setData(ClipboardData(text: fallbackText));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Interest & Confirmation data copied to clipboard.'),
              ),
            );
          }
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not share image: $e')),
          );
        }
      }
    }

    Future<void> handleShare(BuildContext originContext) async {
      final fallbackText = buildInterestConfirmationShareText(
        societyName: societyName,
        campaignTitle: campaign.title,
        interestedCount: interestedCount,
        maybeCount: maybeCount,
        confirmedCount: participants.length,
      );
      await shareCardAsPng(
        originContext: originContext,
        card: InterestConfirmationShareCard(
          societyName: societyName,
          campaignTitle: campaign.title,
          interestedCount: interestedCount,
          maybeCount: maybeCount,
          confirmedCount: participants.length,
        ),
        fileName: 'interest_confirmation.png',
        subject: '${campaign.title} - Interest & Confirmation',
        fallbackText: fallbackText,
      );
    }

    Future<void> handleShareParticipantsImage(BuildContext originContext) async {
      if (participants.isEmpty) return;
      await shareCardAsPng(
        originContext: originContext,
        card: ConfirmedParticipantsShareCard(
          societyName: societyName,
          campaignTitle: campaign.title,
          participants: participants,
        ),
        fileName: 'confirmed_participants.png',
        subject: '${campaign.title} - Confirmed Participants & Payments',
      );
    }

    Future<void> handleShareQuotationsImage(BuildContext originContext) async {
      if (quotes.isEmpty) return;
      await shareCardAsPng(
        originContext: originContext,
        card: VendorQuotationsShareCard(
          societyName: societyName,
          campaignTitle: campaign.title,
          quotes: quotes,
        ),
        fileName: 'vendor_quotations.png',
        subject: '${campaign.title} - Vendor Quotations',
      );
    }

    Future<void> handleInterest(String response, String label) async {
      try {
        await repo.submitInterest(
          societyId: societyId,
          campaignId: campaign.id,
          uid: session.uid,
          response: response,
          quantity: 1,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Marked as "$label".')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save response: $e')),
          );
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(campaign.title)),
      body: ListView(
        padding: const EdgeInsets.all(SbSpacing.lg),
        children: [
          SbCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        campaign.category,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    SbStatusBadge.fromStatus(campaign.status),
                  ],
                ),
                const SizedBox(height: SbSpacing.sm),
                Text(campaign.description),
                const SizedBox(height: SbSpacing.sm),
                Text(
                  'Estimated Budget: ₹${campaign.estimatedBudget.toStringAsFixed(2)} • ${campaign.allocationModel.label}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: SbSpacing.lg),
          SbSectionHeader(
            title: '1. Interest & Confirmation',
            trailing: Builder(
              builder: (buttonContext) => TextButton.icon(
                onPressed: () => handleShare(buttonContext),
                icon: const Icon(Icons.share_outlined, size: 18),
                label: const Text('Share'),
              ),
            ),
          ),
          const SizedBox(height: SbSpacing.xs),
          Text(
            '$interestedCount interested • $maybeCount maybe • ${participants.length} confirmed',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: SbSpacing.sm),
          Wrap(
            spacing: SbSpacing.sm,
            runSpacing: SbSpacing.sm,
            children: [
              if (myInterest == 'interested')
                FilledButton.tonalIcon(
                  onPressed: () => handleInterest('interested', 'Interested'),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Interested'),
                )
              else
                OutlinedButton(
                  onPressed: () => handleInterest('interested', 'Interested'),
                  child: const Text('Interested'),
                ),
              if (myInterest == 'maybe')
                FilledButton.tonalIcon(
                  onPressed: () => handleInterest('maybe', 'Maybe'),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Maybe'),
                )
              else
                OutlinedButton(
                  onPressed: () => handleInterest('maybe', 'Maybe'),
                  child: const Text('Maybe'),
                ),
              FilledButton(
                onPressed: () async {
                  try {
                    await repo.confirmParticipation(
                      societyId: societyId,
                      campaignId: campaign.id,
                      units: 1,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Participation confirmed.')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Confirmation failed: $e')),
                      );
                    }
                  }
                },
                child: const Text('Confirm Participation'),
              ),
            ],
          ),
          const SizedBox(height: SbSpacing.xl),
          SbSectionHeader(
            title: '2. Vendor Quotations (${quotes.length})',
            trailing: (quotes.isNotEmpty || isOrganizer)
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (quotes.isNotEmpty)
                        Builder(
                          builder: (buttonContext) => TextButton.icon(
                            key: const Key('share_quotations_image_button'),
                            onPressed: () =>
                                handleShareQuotationsImage(buttonContext),
                            icon: const Icon(Icons.share_outlined, size: 18),
                            label: const Text('Share'),
                          ),
                        ),
                      if (isOrganizer)
                        TextButton.icon(
                          onPressed: () =>
                              _addQuoteDialog(context, ref, societyId),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Quote'),
                        ),
                    ],
                  )
                : null,
          ),
          const SizedBox(height: SbSpacing.sm),
          if (quotes.isEmpty)
            const SbCard(child: Text('No vendor quotations added yet.'))
          else
            ...quotes.map(
              (q) => Padding(
                padding: const EdgeInsets.only(bottom: SbSpacing.sm),
                child: SbCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              q.vendorName,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            '₹${q.netTotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      Text(
                        'Base: ₹${q.baseTotal} • GST: ₹${q.gstAmount} • Delivery: ${q.deliveryDays}d • Warranty: ${q.warranty}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: SbSpacing.sm),
                      Row(
                        children: [
                          Text('Votes: ${q.voteCount}'),
                          const Spacer(),
                          TextButton(
                            onPressed: () => repo.castVendorVote(
                              societyId: societyId,
                              campaignId: campaign.id,
                              quotationId: q.id,
                            ),
                            child: const Text('Vote'),
                          ),
                          if (isOrganizer && campaign.status != 'finalized' && campaign.status != 'completed')
                            FilledButton.tonal(
                              onPressed: () => repo.finalizeCampaign(
                                societyId: societyId,
                                campaignId: campaign.id,
                                quotationId: q.id,
                              ),
                              child: const Text('Select & Finalize'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: SbSpacing.xl),
          SbSectionHeader(
            title: '3. Confirmed Participants & Payments (${participants.length})',
            trailing: participants.isEmpty
                ? null
                : Builder(
                    builder: (buttonContext) => TextButton.icon(
                      key: const Key('share_participants_image_button'),
                      onPressed: () =>
                          handleShareParticipantsImage(buttonContext),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('Share'),
                    ),
                  ),
          ),
          const SizedBox(height: SbSpacing.sm),
          SbCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.account_balance_wallet_outlined, size: 20),
                const SizedBox(width: SbSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (campaign.payeeName ?? '').isNotEmpty
                            ? 'Pay to: ${campaign.payeeName}'
                            : 'Pay to: Not set yet',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if ((campaign.payeePaymentDetails ?? '').isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          campaign.payeePaymentDetails!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                if (isOrganizer)
                  TextButton(
                    key: const Key('set_payee_button'),
                    onPressed: () =>
                        _setPayeeDialog(context, ref, societyId, campaign),
                    child: Text(
                      (campaign.payeeUid ?? '').isNotEmpty
                          ? 'Change'
                          : 'Set Payee',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: SbSpacing.sm),
          if (participants.isEmpty)
            const SbCard(child: Text('No confirmed participants yet.'))
          else
            ...participants.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: SbSpacing.sm),
                child: SbCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p.displayName} (${p.flatNumber})',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Due: ₹${p.allocatedAmount.toStringAsFixed(2)} • Paid: ₹${p.paidAmount.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      SbStatusBadge.fromStatus(p.paymentStatus),
                      if (p.uid == session.uid &&
                          p.paymentStatus != 'paid' &&
                          p.allocatedAmount > 0)
                        TextButton(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(paymentServiceProvider)
                                  .submitAndVerifyPayment(
                                    societyId: societyId,
                                    moduleId: ModuleIds.groupBuy,
                                    referenceId: campaign.id,
                                    amount: p.allocatedAmount - p.paidAmount,
                                    gatewayProvider: 'upi',
                                    gatewayTransactionRef:
                                        'UPI-${DateTime.now().millisecondsSinceEpoch}',
                                  );
                              if (context.mounted) {
                                final payeeLabel =
                                    (campaign.payeeName ?? '').isNotEmpty
                                        ? campaign.payeeName!
                                        : 'the organizer';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Payment claim submitted to $payeeLabel for verification.',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Payment claim failed: $e'),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Pay'),
                        ),
                      if (campaign.payeeUid == session.uid &&
                          p.paymentStatus != 'paid' &&
                          p.allocatedAmount > 0)
                        FilledButton.tonal(
                          key: Key('verify_payment_${p.uid}'),
                          onPressed: () async {
                            try {
                              await repo.verifyParticipantPayment(
                                societyId: societyId,
                                campaignId: campaign.id,
                                participant: p,
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Payment verified for ${p.displayName}.',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Verification failed: $e'),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Verify'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (isOrganizer && campaign.status == 'finalized') ...[
            const SizedBox(height: SbSpacing.xl),
            Builder(
              builder: (context) {
                final unverifiedCount = participants
                    .where((p) => p.allocatedAmount > 0 && p.paymentStatus != 'paid')
                    .length;
                final canComplete =
                    participants.isNotEmpty && unverifiedCount == 0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      key: const Key('complete_campaign_button'),
                      onPressed: canComplete
                          ? () async {
                              try {
                                await repo.completeCampaign(
                                  societyId: societyId,
                                  campaign: campaign,
                                  actualAmount: campaign.estimatedBudget,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Campaign completed.'),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text('Could not complete campaign: $e'),
                                    ),
                                  );
                                }
                              }
                            }
                          : null,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Complete Purchase & Reconcile'),
                    ),
                    if (!canComplete) ...[
                      const SizedBox(height: SbSpacing.xs),
                      Text(
                        participants.isEmpty
                            ? 'At least one confirmed participant is required to complete the campaign.'
                            : 'Verify all participant payments ($unverifiedCount remaining) before completing the campaign.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _addQuoteDialog(
    BuildContext context,
    WidgetRef ref,
    String societyId,
  ) async {
    final result = await showDialog<({String vendor, double base, double gst})>(
      context: context,
      builder: (_) => const _AddQuoteDialog(),
    );

    if (result != null && result.vendor.isNotEmpty) {
      try {
        await ref.read(groupBuyRepositoryProvider).addVendorQuotation(
              societyId: societyId,
              campaignId: campaignId,
              vendorName: result.vendor,
              baseTotal: result.base,
              gstAmount: result.gst,
              deliveryCharge: 0,
              discount: 0,
              warranty: '1 Year',
              deliveryDays: 5,
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vendor quotation added.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to add quote: $e')),
          );
        }
      }
    }
  }

  Future<void> _setPayeeDialog(
    BuildContext context,
    WidgetRef ref,
    String societyId,
    PurchaseCampaign campaign,
  ) async {
    final result = await showDialog<
        ({String uid, String name, String details})>(
      context: context,
      builder: (_) => _SetPayeeDialog(
        initialPayeeUid: campaign.payeeUid,
        initialDetails: campaign.payeePaymentDetails ?? '',
      ),
    );

    if (result != null && result.uid.isNotEmpty) {
      try {
        await ref.read(groupBuyRepositoryProvider).setCampaignPayee(
              societyId: societyId,
              campaignId: campaign.id,
              payeeUid: result.uid,
              payeeName: result.name,
              payeePaymentDetails: result.details,
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Payee set to ${result.name}.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to set payee: $e')),
          );
        }
      }
    }
  }
}

class _SetPayeeDialog extends ConsumerStatefulWidget {
  const _SetPayeeDialog({
    this.initialPayeeUid,
    this.initialDetails = '',
  });

  final String? initialPayeeUid;
  final String initialDetails;

  @override
  ConsumerState<_SetPayeeDialog> createState() => _SetPayeeDialogState();
}

class _SetPayeeDialogState extends ConsumerState<_SetPayeeDialog> {
  String? _selectedUid;
  late final TextEditingController _detailsCtrl;

  @override
  void initState() {
    super.initState();
    _selectedUid = widget.initialPayeeUid;
    _detailsCtrl = TextEditingController(text: widget.initialDetails);
  }

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(societyMembersProvider);
    final activeMembers = (membersAsync.value ?? const <SocietyMember>[])
        .where((m) => m.isActive)
        .toList();

    final selectedMember = activeMembers.cast<SocietyMember?>().firstWhere(
          (m) => m?.uid == _selectedUid,
          orElse: () => activeMembers.isNotEmpty ? activeMembers.first : null,
        );
    final effectiveUid = selectedMember?.uid;

    return AlertDialog(
      title: const Text('Set Whom to Pay'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (membersAsync.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: SbSpacing.md),
              child: CircularProgressIndicator(),
            )
          else if (activeMembers.isEmpty)
            const Text('No active society members found.')
          else
            DropdownButtonFormField<String>(
              initialValue: effectiveUid,
              decoration: const InputDecoration(labelText: 'Payee Member'),
              items: activeMembers
                  .map(
                    (m) => DropdownMenuItem(
                      value: m.uid,
                      child: Text(
                        m.flatNumber.trim().isEmpty
                            ? m.displayName
                            : '${m.displayName} (${m.flatNumber})',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedUid = v),
            ),
          const SizedBox(height: SbSpacing.sm),
          TextField(
            controller: _detailsCtrl,
            decoration: const InputDecoration(
              labelText: 'UPI / Payment Details (optional)',
              hintText: 'e.g. name@upi or phone number',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: selectedMember == null
              ? null
              : () {
                  final label = selectedMember.flatNumber.trim().isEmpty
                      ? selectedMember.displayName
                      : '${selectedMember.displayName} (${selectedMember.flatNumber})';
                  Navigator.pop(
                    context,
                    (
                      uid: selectedMember.uid,
                      name: label,
                      details: _detailsCtrl.text.trim(),
                    ),
                  );
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AddQuoteDialog extends StatefulWidget {
  const _AddQuoteDialog();

  @override
  State<_AddQuoteDialog> createState() => _AddQuoteDialogState();
}

class _AddQuoteDialogState extends State<_AddQuoteDialog> {
  final _vendorCtrl = TextEditingController();
  final _baseCtrl = TextEditingController();
  final _gstCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _vendorCtrl.dispose();
    _baseCtrl.dispose();
    _gstCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Vendor Quotation'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _vendorCtrl,
            decoration: const InputDecoration(labelText: 'Vendor Name'),
          ),
          const SizedBox(height: SbSpacing.sm),
          TextField(
            controller: _baseCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Base Amount (₹)'),
          ),
          const SizedBox(height: SbSpacing.sm),
          TextField(
            controller: _gstCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'GST (₹)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (
              vendor: _vendorCtrl.text.trim(),
              base: double.tryParse(_baseCtrl.text) ?? 0,
              gst: double.tryParse(_gstCtrl.text) ?? 0,
            ),
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

Future<Uint8List> _captureWidgetPng(
  BuildContext context,
  Widget child,
) async {
  final boundaryKey = GlobalKey();
  final overlay = Overlay.of(context);
  final entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: Transform.translate(
        offset: const Offset(100000, 0),
        child: Align(
          alignment: Alignment.topLeft,
          child: SingleChildScrollView(
            child: RepaintBoundary(
              key: boundaryKey,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  WidgetsBinding.instance.scheduleFrame();
  try {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw StateError('Failed to render share image.');
    }
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) {
      throw StateError('Failed to encode share image.');
    }
    return byteData.buffer.asUint8List();
  } finally {
    entry.remove();
  }
}
