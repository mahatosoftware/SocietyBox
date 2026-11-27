import 'package:flutter/material.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/shared_engines/amenity_rules.dart';
import 'package:societybox/core/shared_engines/resource_repository.dart';

/// Full-featured per-amenity rules configuration dialog grouped into:
/// General, A. Window, B. Limits, C. Slots & Hours, D. Eligibility, E. Cancellation.
class AmenityRulesEditorDialog extends StatefulWidget {
  const AmenityRulesEditorDialog({
    super.key,
    required this.resource,
  });

  final SharedResource resource;

  @override
  State<AmenityRulesEditorDialog> createState() =>
      _AmenityRulesEditorDialogState();
}

class _AmenityRulesEditorDialogState extends State<AmenityRulesEditorDialog> {
  late AmenityRules _rules;

  @override
  void initState() {
    super.initState();
    _rules = AmenityRules.fromResourceMetadata(widget.resource.metadata);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: DefaultTabController(
        length: 5,
        child: Scaffold(
          appBar: AppBar(
            title: Text('Rules: ${widget.resource.title}'),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              TextButton(
                key: const Key('save_amenity_rules_button'),
                onPressed: () => Navigator.pop(context, _rules),
                child: const Text('Save'),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              tabs: [
                Tab(text: 'A. Window'),
                Tab(text: 'B. Limits'),
                Tab(text: 'C. Slots'),
                Tab(text: 'D. Eligibility'),
                Tab(text: 'E. Cancellation'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildWindowTab(),
              _buildLimitsTab(),
              _buildSlotsTab(),
              _buildEligibilityTab(),
              _buildCancellationTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWindowTab() {
    final w = _rules.window;
    const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return ListView(
      padding: const EdgeInsets.all(SbSpacing.lg),
      children: [
        SwitchListTile(
          key: const Key('rule_requires_confirmation'),
          title: const Text('Booking confirmation required'),
          subtitle: const Text('New bookings start as pending until admin confirms'),
          value: _rules.requiresConfirmation,
          onChanged: (v) => setState(() => _rules = _rules.copyWith(requiresConfirmation: v)),
        ),
        SwitchListTile(
          title: const Text('Active residents only'),
          value: _rules.activeResidentsOnly,
          onChanged: (v) => setState(() => _rules = _rules.copyWith(activeResidentsOnly: v)),
        ),
        SwitchListTile(
          title: const Text('Prevent overlapping bookings'),
          value: _rules.preventOverlapping,
          onChanged: (v) => setState(() => _rules = _rules.copyWith(preventOverlapping: v)),
        ),
        const Divider(),
        _IntTile(
          label: 'Max advance booking (days)',
          value: w.maxAdvanceDays,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(window: w.copyWith(maxAdvanceDays: v)),
          ),
        ),
        _IntTile(
          label: 'Minimum advance time (minutes)',
          value: w.minAdvanceMinutes,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(window: w.copyWith(minAdvanceMinutes: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Allow same-day booking'),
          value: w.allowSameDayBooking,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(window: w.copyWith(allowSameDayBooking: v)),
          ),
        ),
        _IntTile(
          label: 'Booking opening hour (0-23)',
          value: w.bookingOpeningHour,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(window: w.copyWith(bookingOpeningHour: v.clamp(0, 23))),
          ),
        ),
        _IntTile(
          label: 'Booking closing hour (1-24)',
          value: w.bookingClosingHour,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(window: w.copyWith(bookingClosingHour: v.clamp(1, 24))),
          ),
        ),
        SwitchListTile(
          title: const Text('Allow booking on holidays'),
          value: w.allowHolidays,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(window: w.copyWith(allowHolidays: v)),
          ),
        ),
        ListTile(
          title: const Text('Booking period'),
          trailing: DropdownButton<String>(
            value: w.bookingPeriodType,
            items: const [
              DropdownMenuItem(value: 'rolling', child: Text('Rolling window')),
              DropdownMenuItem(value: 'fixed_calendar', child: Text('Fixed calendar')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(
                  () => _rules = _rules.copyWith(window: w.copyWith(bookingPeriodType: v)),
                );
              }
            },
          ),
        ),
        const SizedBox(height: SbSpacing.sm),
        const Text('Allowed booking days'),
        const SizedBox(height: SbSpacing.xs),
        Wrap(
          spacing: SbSpacing.xs,
          children: List.generate(7, (i) {
            final day = i + 1;
            final selected = w.allowedWeekdays.contains(day);
            return FilterChip(
              label: Text(weekdayLabels[i]),
              selected: selected,
              onSelected: (on) {
                final next = [...w.allowedWeekdays];
                if (on && !next.contains(day)) {
                  next.add(day);
                } else if (!on && next.length > 1) {
                  next.remove(day);
                }
                setState(
                  () => _rules = _rules.copyWith(window: w.copyWith(allowedWeekdays: next)),
                );
              },
            );
          }),
        ),
      ],
    );
  }

  Widget _buildLimitsTab() {
    final l = _rules.limits;
    return ListView(
      padding: const EdgeInsets.all(SbSpacing.lg),
      children: [
        ListTile(
          title: const Text('Limit scope'),
          trailing: DropdownButton<String>(
            value: l.limitScope,
            items: const [
              DropdownMenuItem(value: 'resident', child: Text('Individual resident')),
              DropdownMenuItem(value: 'household', child: Text('Household / family')),
              DropdownMenuItem(value: 'flat', child: Text('Flat / apartment')),
              DropdownMenuItem(value: 'category', child: Text('Member category')),
              DropdownMenuItem(value: 'society', child: Text('Society-wide')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() => _rules = _rules.copyWith(limits: l.copyWith(limitScope: v)));
              }
            },
          ),
        ),
        _IntTile(
          label: 'Max bookings per day',
          value: l.maxBookingsPerDay,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(maxBookingsPerDay: v)),
          ),
        ),
        _IntTile(
          label: 'Max bookings per week',
          value: l.maxBookingsPerWeek,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(maxBookingsPerWeek: v)),
          ),
        ),
        _IntTile(
          label: 'Max bookings per month',
          value: l.maxBookingsPerMonth,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(maxBookingsPerMonth: v)),
          ),
        ),
        _IntTile(
          label: 'Max active/future bookings',
          value: l.maxActiveFutureBookings,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(maxActiveFutureBookings: v)),
          ),
        ),
        _IntTile(
          label: 'Max total hours per week',
          value: l.maxTotalHoursPerWeek,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(maxTotalHoursPerWeek: v)),
          ),
        ),
        _IntTile(
          label: 'Max bookings per household',
          value: l.maxBookingsPerHousehold,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(maxBookingsPerHousehold: v)),
          ),
        ),
        _IntTile(
          label: 'Min gap between bookings (minutes)',
          value: l.minGapMinutes,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(minGapMinutes: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Allow consecutive slots'),
          value: l.allowConsecutiveSlots,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(limits: l.copyWith(allowConsecutiveSlots: v)),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotsTab() {
    final s = _rules.slot;
    return ListView(
      padding: const EdgeInsets.all(SbSpacing.lg),
      children: [
        ListTile(
          title: const Text('Slot duration'),
          trailing: DropdownButton<int>(
            value: [15, 30, 60, 120].contains(s.slotDurationMinutes)
                ? s.slotDurationMinutes
                : 60,
            items: const [
              DropdownMenuItem(value: 15, child: Text('15 min')),
              DropdownMenuItem(value: 30, child: Text('30 min')),
              DropdownMenuItem(value: 60, child: Text('60 min')),
              DropdownMenuItem(value: 120, child: Text('120 min')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(
                  () => _rules = _rules.copyWith(slot: s.copyWith(slotDurationMinutes: v)),
                );
              }
            },
          ),
        ),
        _IntTile(
          label: 'Min booking duration (minutes)',
          value: s.minDurationMinutes,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(minDurationMinutes: v)),
          ),
        ),
        _IntTile(
          label: 'Max booking duration (minutes)',
          value: s.maxDurationMinutes,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(maxDurationMinutes: v)),
          ),
        ),
        _IntTile(
          label: 'Buffer time between bookings (minutes)',
          value: s.bufferMinutes,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(bufferMinutes: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Allow custom duration'),
          value: s.allowCustomDuration,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(allowCustomDuration: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Allow consecutive slot booking'),
          value: s.allowConsecutiveSlots,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(allowConsecutiveSlots: v)),
          ),
        ),
        _IntTile(
          label: 'Weekday open hour (0-23)',
          value: s.weekdayStartHour,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(weekdayStartHour: v.clamp(0, 23))),
          ),
        ),
        _IntTile(
          label: 'Weekday close hour (1-24)',
          value: s.weekdayEndHour,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(weekdayEndHour: v.clamp(1, 24))),
          ),
        ),
        _IntTile(
          label: 'Weekend open hour (0-23)',
          value: s.weekendStartHour,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(weekendStartHour: v.clamp(0, 23))),
          ),
        ),
        _IntTile(
          label: 'Weekend close hour (1-24)',
          value: s.weekendEndHour,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(weekendEndHour: v.clamp(1, 24))),
          ),
        ),
        ListTile(
          title: const Text('Seasonal schedule'),
          trailing: DropdownButton<String>(
            value: s.seasonalSchedule,
            items: const [
              DropdownMenuItem(value: 'standard', child: Text('Standard')),
              DropdownMenuItem(value: 'summer', child: Text('Summer')),
              DropdownMenuItem(value: 'winter', child: Text('Winter')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(
                  () => _rules = _rules.copyWith(slot: s.copyWith(seasonalSchedule: v)),
                );
              }
            },
          ),
        ),
        SwitchListTile(
          title: const Text('Allow recurring bookings'),
          value: s.allowRecurringBookings,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(slot: s.copyWith(allowRecurringBookings: v)),
          ),
        ),
      ],
    );
  }

  Widget _buildEligibilityTab() {
    final e = _rules.eligibility;
    return ListView(
      padding: const EdgeInsets.all(SbSpacing.lg),
      children: [
        SwitchListTile(
          title: const Text('Only approved residents can book'),
          value: e.approvedResidentsOnly,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(eligibility: e.copyWith(approvedResidentsOnly: v)),
          ),
        ),
        ListTile(
          title: const Text('Resident type'),
          trailing: DropdownButton<String>(
            value: e.residentType,
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All residents')),
              DropdownMenuItem(value: 'owners_only', child: Text('Owners only')),
              DropdownMenuItem(value: 'tenants_only', child: Text('Tenants only')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(
                  () => _rules = _rules.copyWith(eligibility: e.copyWith(residentType: v)),
                );
              }
            },
          ),
        ),
        _IntTile(
          label: 'Minimum age requirement (0 = none)',
          value: e.minAge,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(eligibility: e.copyWith(minAge: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Allow family members'),
          value: e.allowFamilyMembers,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(eligibility: e.copyWith(allowFamilyMembers: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Allow guest bookings'),
          value: e.allowGuests,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(eligibility: e.copyWith(allowGuests: v)),
          ),
        ),
        _IntTile(
          label: 'Guest limit per booking',
          value: e.maxGuestsPerBooking,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(eligibility: e.copyWith(maxGuestsPerBooking: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Membership dues must be paid'),
          value: e.requireDuesPaid,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(eligibility: e.copyWith(requireDuesPaid: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Restrict residents with outstanding penalties'),
          value: e.restrictOutstandingPenalties,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              eligibility: e.copyWith(restrictOutstandingPenalties: v),
            ),
          ),
        ),
        SwitchListTile(
          title: const Text('Admin approval required for exceptions'),
          value: e.requireAdminApprovalForExceptions,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              eligibility: e.copyWith(requireAdminApprovalForExceptions: v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCancellationTab() {
    final c = _rules.cancellation;
    return ListView(
      padding: const EdgeInsets.all(SbSpacing.lg),
      children: [
        _IntTile(
          label: 'Cancellation cutoff (hours before)',
          value: c.cancellationCutoffHours,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              cancellation: c.copyWith(cancellationCutoffHours: v),
            ),
          ),
        ),
        _IntTile(
          label: 'Max cancellations per month',
          value: c.maxCancellationsPerMonth,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              cancellation: c.copyWith(maxCancellationsPerMonth: v),
            ),
          ),
        ),
        _IntTile(
          label: 'No-show grace period (minutes)',
          value: c.noShowGraceMinutes,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              cancellation: c.copyWith(noShowGraceMinutes: v),
            ),
          ),
        ),
        _IntTile(
          label: 'No-show restriction threshold',
          value: c.noShowRestrictionThreshold,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              cancellation: c.copyWith(noShowRestrictionThreshold: v),
            ),
          ),
        ),
        SwitchListTile(
          title: const Text('Auto-cancel if not checked in'),
          value: c.autoCancelIfNotCheckedIn,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              cancellation: c.copyWith(autoCancelIfNotCheckedIn: v),
            ),
          ),
        ),
        ListTile(
          title: const Text('Refund policy'),
          trailing: DropdownButton<String>(
            value: c.refundPolicy,
            items: const [
              DropdownMenuItem(value: 'full_before_cutoff', child: Text('Full before cutoff')),
              DropdownMenuItem(value: 'partial', child: Text('Partial refund')),
              DropdownMenuItem(value: 'no_refund', child: Text('No refund')),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(
                  () => _rules = _rules.copyWith(
                    cancellation: c.copyWith(refundPolicy: v),
                  ),
                );
              }
            },
          ),
        ),
        SwitchListTile(
          title: const Text('Allow admin to override cancellation rules'),
          value: c.allowAdminOverride,
          onChanged: (v) => setState(
            () => _rules = _rules.copyWith(
              cancellation: c.copyWith(allowAdminOverride: v),
            ),
          ),
        ),
      ],
    );
  }
}

class _IntTile extends StatelessWidget {
  const _IntTile({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value > 0 ? () => onChanged(value - 1) : null,
          ),
          Text(
            '$value',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}
