import 'package:equatable/equatable.dart';
import 'package:societybox/core/shared_engines/booking_engine.dart';

/// A. Booking window configuration for an amenity.
class BookingWindowRules extends Equatable {
  const BookingWindowRules({
    this.advanceBookingDays = 14,
    this.minAdvanceMinutes = 30,
    this.maxAdvanceDays = 30,
    this.allowSameDayBooking = true,
    this.bookingOpeningHour = 7,
    this.bookingClosingHour = 22,
    this.allowedWeekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.allowHolidays = true,
    this.bookingPeriodType = 'rolling',
  });

  final int advanceBookingDays;
  final int minAdvanceMinutes;
  final int maxAdvanceDays;
  final bool allowSameDayBooking;
  final int bookingOpeningHour;
  final int bookingClosingHour;
  final List<int> allowedWeekdays;
  final bool allowHolidays;
  final String bookingPeriodType; // rolling | fixed_calendar

  factory BookingWindowRules.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const BookingWindowRules();
    return BookingWindowRules(
      advanceBookingDays: (map['advanceBookingDays'] as num?)?.toInt() ?? 14,
      minAdvanceMinutes: (map['minAdvanceMinutes'] as num?)?.toInt() ?? 30,
      maxAdvanceDays: (map['maxAdvanceDays'] as num?)?.toInt() ?? 30,
      allowSameDayBooking: map['allowSameDayBooking'] as bool? ?? true,
      bookingOpeningHour: (map['bookingOpeningHour'] as num?)?.toInt() ?? 7,
      bookingClosingHour: (map['bookingClosingHour'] as num?)?.toInt() ?? 22,
      allowedWeekdays: (map['allowedWeekdays'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [1, 2, 3, 4, 5, 6, 7],
      allowHolidays: map['allowHolidays'] as bool? ?? true,
      bookingPeriodType: map['bookingPeriodType'] as String? ?? 'rolling',
    );
  }

  Map<String, dynamic> toMap() => {
        'advanceBookingDays': advanceBookingDays,
        'minAdvanceMinutes': minAdvanceMinutes,
        'maxAdvanceDays': maxAdvanceDays,
        'allowSameDayBooking': allowSameDayBooking,
        'bookingOpeningHour': bookingOpeningHour,
        'bookingClosingHour': bookingClosingHour,
        'allowedWeekdays': allowedWeekdays,
        'allowHolidays': allowHolidays,
        'bookingPeriodType': bookingPeriodType,
      };

  BookingWindowRules copyWith({
    int? advanceBookingDays,
    int? minAdvanceMinutes,
    int? maxAdvanceDays,
    bool? allowSameDayBooking,
    int? bookingOpeningHour,
    int? bookingClosingHour,
    List<int>? allowedWeekdays,
    bool? allowHolidays,
    String? bookingPeriodType,
  }) =>
      BookingWindowRules(
        advanceBookingDays: advanceBookingDays ?? this.advanceBookingDays,
        minAdvanceMinutes: minAdvanceMinutes ?? this.minAdvanceMinutes,
        maxAdvanceDays: maxAdvanceDays ?? this.maxAdvanceDays,
        allowSameDayBooking: allowSameDayBooking ?? this.allowSameDayBooking,
        bookingOpeningHour: bookingOpeningHour ?? this.bookingOpeningHour,
        bookingClosingHour: bookingClosingHour ?? this.bookingClosingHour,
        allowedWeekdays: allowedWeekdays ?? this.allowedWeekdays,
        allowHolidays: allowHolidays ?? this.allowHolidays,
        bookingPeriodType: bookingPeriodType ?? this.bookingPeriodType,
      );

  @override
  List<Object?> get props => [
        advanceBookingDays,
        minAdvanceMinutes,
        maxAdvanceDays,
        allowSameDayBooking,
        bookingOpeningHour,
        bookingClosingHour,
        allowedWeekdays,
        allowHolidays,
        bookingPeriodType,
      ];
}

/// B. Booking limits per member/household/flat/society.
class BookingLimitRules extends Equatable {
  const BookingLimitRules({
    this.maxBookingsPerDay = 1,
    this.maxBookingsPerWeek = 3,
    this.maxBookingsPerMonth = 10,
    this.maxActiveFutureBookings = 2,
    this.maxDurationMinutes = 120,
    this.maxTotalHoursPerWeek = 5,
    this.maxBookingsPerHousehold = 3,
    this.allowConsecutiveSlots = false,
    this.minGapMinutes = 120,
    this.limitScope = 'resident',
  });

  final int maxBookingsPerDay;
  final int maxBookingsPerWeek;
  final int maxBookingsPerMonth;
  final int maxActiveFutureBookings;
  final int maxDurationMinutes;
  final int maxTotalHoursPerWeek;
  final int maxBookingsPerHousehold;
  final bool allowConsecutiveSlots;
  final int minGapMinutes;
  final String limitScope; // resident | household | flat | category | society

  factory BookingLimitRules.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const BookingLimitRules();
    return BookingLimitRules(
      maxBookingsPerDay: (map['maxBookingsPerDay'] as num?)?.toInt() ?? 1,
      maxBookingsPerWeek: (map['maxBookingsPerWeek'] as num?)?.toInt() ?? 3,
      maxBookingsPerMonth: (map['maxBookingsPerMonth'] as num?)?.toInt() ?? 10,
      maxActiveFutureBookings:
          (map['maxActiveFutureBookings'] as num?)?.toInt() ?? 2,
      maxDurationMinutes: (map['maxDurationMinutes'] as num?)?.toInt() ?? 120,
      maxTotalHoursPerWeek:
          (map['maxTotalHoursPerWeek'] as num?)?.toInt() ?? 5,
      maxBookingsPerHousehold:
          (map['maxBookingsPerHousehold'] as num?)?.toInt() ?? 3,
      allowConsecutiveSlots: map['allowConsecutiveSlots'] as bool? ?? false,
      minGapMinutes: (map['minGapMinutes'] as num?)?.toInt() ?? 120,
      limitScope: map['limitScope'] as String? ?? 'resident',
    );
  }

  Map<String, dynamic> toMap() => {
        'maxBookingsPerDay': maxBookingsPerDay,
        'maxBookingsPerWeek': maxBookingsPerWeek,
        'maxBookingsPerMonth': maxBookingsPerMonth,
        'maxActiveFutureBookings': maxActiveFutureBookings,
        'maxDurationMinutes': maxDurationMinutes,
        'maxTotalHoursPerWeek': maxTotalHoursPerWeek,
        'maxBookingsPerHousehold': maxBookingsPerHousehold,
        'allowConsecutiveSlots': allowConsecutiveSlots,
        'minGapMinutes': minGapMinutes,
        'limitScope': limitScope,
      };

  BookingLimitRules copyWith({
    int? maxBookingsPerDay,
    int? maxBookingsPerWeek,
    int? maxBookingsPerMonth,
    int? maxActiveFutureBookings,
    int? maxDurationMinutes,
    int? maxTotalHoursPerWeek,
    int? maxBookingsPerHousehold,
    bool? allowConsecutiveSlots,
    int? minGapMinutes,
    String? limitScope,
  }) =>
      BookingLimitRules(
        maxBookingsPerDay: maxBookingsPerDay ?? this.maxBookingsPerDay,
        maxBookingsPerWeek: maxBookingsPerWeek ?? this.maxBookingsPerWeek,
        maxBookingsPerMonth: maxBookingsPerMonth ?? this.maxBookingsPerMonth,
        maxActiveFutureBookings:
            maxActiveFutureBookings ?? this.maxActiveFutureBookings,
        maxDurationMinutes: maxDurationMinutes ?? this.maxDurationMinutes,
        maxTotalHoursPerWeek: maxTotalHoursPerWeek ?? this.maxTotalHoursPerWeek,
        maxBookingsPerHousehold:
            maxBookingsPerHousehold ?? this.maxBookingsPerHousehold,
        allowConsecutiveSlots:
            allowConsecutiveSlots ?? this.allowConsecutiveSlots,
        minGapMinutes: minGapMinutes ?? this.minGapMinutes,
        limitScope: limitScope ?? this.limitScope,
      );

  @override
  List<Object?> get props => [
        maxBookingsPerDay,
        maxBookingsPerWeek,
        maxBookingsPerMonth,
        maxActiveFutureBookings,
        maxDurationMinutes,
        maxTotalHoursPerWeek,
        maxBookingsPerHousehold,
        allowConsecutiveSlots,
        minGapMinutes,
        limitScope,
      ];
}

/// C. Slot and duration configuration for an amenity.
class SlotDurationRules extends Equatable {
  const SlotDurationRules({
    this.slotDurationMinutes = 60,
    this.minDurationMinutes = 30,
    this.maxDurationMinutes = 120,
    this.allowCustomDuration = false,
    this.allowConsecutiveSlots = false,
    this.bufferMinutes = 0,
    this.weekdayStartHour = 6,
    this.weekdayEndHour = 22,
    this.weekendStartHour = 7,
    this.weekendEndHour = 23,
    this.seasonalSchedule = 'standard',
    this.allowRecurringBookings = false,
  });

  final int slotDurationMinutes; // 15 | 30 | 60 | 120
  final int minDurationMinutes;
  final int maxDurationMinutes;
  final bool allowCustomDuration;
  final bool allowConsecutiveSlots;
  final int bufferMinutes;
  final int weekdayStartHour;
  final int weekdayEndHour;
  final int weekendStartHour;
  final int weekendEndHour;
  final String seasonalSchedule; // standard | summer | winter
  final bool allowRecurringBookings;

  factory SlotDurationRules.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const SlotDurationRules();
    return SlotDurationRules(
      slotDurationMinutes: (map['slotDurationMinutes'] as num?)?.toInt() ?? 60,
      minDurationMinutes: (map['minDurationMinutes'] as num?)?.toInt() ?? 30,
      maxDurationMinutes: (map['maxDurationMinutes'] as num?)?.toInt() ?? 120,
      allowCustomDuration: map['allowCustomDuration'] as bool? ?? false,
      allowConsecutiveSlots: map['allowConsecutiveSlots'] as bool? ?? false,
      bufferMinutes: (map['bufferMinutes'] as num?)?.toInt() ?? 0,
      weekdayStartHour: (map['weekdayStartHour'] as num?)?.toInt() ?? 6,
      weekdayEndHour: (map['weekdayEndHour'] as num?)?.toInt() ?? 22,
      weekendStartHour: (map['weekendStartHour'] as num?)?.toInt() ?? 7,
      weekendEndHour: (map['weekendEndHour'] as num?)?.toInt() ?? 23,
      seasonalSchedule: map['seasonalSchedule'] as String? ?? 'standard',
      allowRecurringBookings: map['allowRecurringBookings'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'slotDurationMinutes': slotDurationMinutes,
        'minDurationMinutes': minDurationMinutes,
        'maxDurationMinutes': maxDurationMinutes,
        'allowCustomDuration': allowCustomDuration,
        'allowConsecutiveSlots': allowConsecutiveSlots,
        'bufferMinutes': bufferMinutes,
        'weekdayStartHour': weekdayStartHour,
        'weekdayEndHour': weekdayEndHour,
        'weekendStartHour': weekendStartHour,
        'weekendEndHour': weekendEndHour,
        'seasonalSchedule': seasonalSchedule,
        'allowRecurringBookings': allowRecurringBookings,
      };

  SlotDurationRules copyWith({
    int? slotDurationMinutes,
    int? minDurationMinutes,
    int? maxDurationMinutes,
    bool? allowCustomDuration,
    bool? allowConsecutiveSlots,
    int? bufferMinutes,
    int? weekdayStartHour,
    int? weekdayEndHour,
    int? weekendStartHour,
    int? weekendEndHour,
    String? seasonalSchedule,
    bool? allowRecurringBookings,
  }) =>
      SlotDurationRules(
        slotDurationMinutes: slotDurationMinutes ?? this.slotDurationMinutes,
        minDurationMinutes: minDurationMinutes ?? this.minDurationMinutes,
        maxDurationMinutes: maxDurationMinutes ?? this.maxDurationMinutes,
        allowCustomDuration: allowCustomDuration ?? this.allowCustomDuration,
        allowConsecutiveSlots:
            allowConsecutiveSlots ?? this.allowConsecutiveSlots,
        bufferMinutes: bufferMinutes ?? this.bufferMinutes,
        weekdayStartHour: weekdayStartHour ?? this.weekdayStartHour,
        weekdayEndHour: weekdayEndHour ?? this.weekdayEndHour,
        weekendStartHour: weekendStartHour ?? this.weekendStartHour,
        weekendEndHour: weekendEndHour ?? this.weekendEndHour,
        seasonalSchedule: seasonalSchedule ?? this.seasonalSchedule,
        allowRecurringBookings:
            allowRecurringBookings ?? this.allowRecurringBookings,
      );

  @override
  List<Object?> get props => [
        slotDurationMinutes,
        minDurationMinutes,
        maxDurationMinutes,
        allowCustomDuration,
        allowConsecutiveSlots,
        bufferMinutes,
        weekdayStartHour,
        weekdayEndHour,
        weekendStartHour,
        weekendEndHour,
        seasonalSchedule,
        allowRecurringBookings,
      ];
}

/// D. Resident & guest eligibility rules.
class EligibilityRules extends Equatable {
  const EligibilityRules({
    this.approvedResidentsOnly = true,
    this.residentType = 'all',
    this.eligibleBlocks = const [],
    this.minAge = 0,
    this.allowFamilyMembers = true,
    this.allowGuests = false,
    this.maxGuestsPerBooking = 2,
    this.requireDuesPaid = true,
    this.restrictOutstandingPenalties = true,
    this.requireAdminApprovalForExceptions = false,
  });

  final bool approvedResidentsOnly;
  final String residentType; // all | owners_only | tenants_only
  final List<String> eligibleBlocks;
  final int minAge;
  final bool allowFamilyMembers;
  final bool allowGuests;
  final int maxGuestsPerBooking;
  final bool requireDuesPaid;
  final bool restrictOutstandingPenalties;
  final bool requireAdminApprovalForExceptions;

  factory EligibilityRules.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const EligibilityRules();
    return EligibilityRules(
      approvedResidentsOnly: map['approvedResidentsOnly'] as bool? ?? true,
      residentType: map['residentType'] as String? ?? 'all',
      eligibleBlocks: (map['eligibleBlocks'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      minAge: (map['minAge'] as num?)?.toInt() ?? 0,
      allowFamilyMembers: map['allowFamilyMembers'] as bool? ?? true,
      allowGuests: map['allowGuests'] as bool? ?? false,
      maxGuestsPerBooking: (map['maxGuestsPerBooking'] as num?)?.toInt() ?? 2,
      requireDuesPaid: map['requireDuesPaid'] as bool? ?? true,
      restrictOutstandingPenalties:
          map['restrictOutstandingPenalties'] as bool? ?? true,
      requireAdminApprovalForExceptions:
          map['requireAdminApprovalForExceptions'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'approvedResidentsOnly': approvedResidentsOnly,
        'residentType': residentType,
        'eligibleBlocks': eligibleBlocks,
        'minAge': minAge,
        'allowFamilyMembers': allowFamilyMembers,
        'allowGuests': allowGuests,
        'maxGuestsPerBooking': maxGuestsPerBooking,
        'requireDuesPaid': requireDuesPaid,
        'restrictOutstandingPenalties': restrictOutstandingPenalties,
        'requireAdminApprovalForExceptions': requireAdminApprovalForExceptions,
      };

  EligibilityRules copyWith({
    bool? approvedResidentsOnly,
    String? residentType,
    List<String>? eligibleBlocks,
    int? minAge,
    bool? allowFamilyMembers,
    bool? allowGuests,
    int? maxGuestsPerBooking,
    bool? requireDuesPaid,
    bool? restrictOutstandingPenalties,
    bool? requireAdminApprovalForExceptions,
  }) =>
      EligibilityRules(
        approvedResidentsOnly:
            approvedResidentsOnly ?? this.approvedResidentsOnly,
        residentType: residentType ?? this.residentType,
        eligibleBlocks: eligibleBlocks ?? this.eligibleBlocks,
        minAge: minAge ?? this.minAge,
        allowFamilyMembers: allowFamilyMembers ?? this.allowFamilyMembers,
        allowGuests: allowGuests ?? this.allowGuests,
        maxGuestsPerBooking: maxGuestsPerBooking ?? this.maxGuestsPerBooking,
        requireDuesPaid: requireDuesPaid ?? this.requireDuesPaid,
        restrictOutstandingPenalties:
            restrictOutstandingPenalties ?? this.restrictOutstandingPenalties,
        requireAdminApprovalForExceptions: requireAdminApprovalForExceptions ??
            this.requireAdminApprovalForExceptions,
      );

  @override
  List<Object?> get props => [
        approvedResidentsOnly,
        residentType,
        eligibleBlocks,
        minAge,
        allowFamilyMembers,
        allowGuests,
        maxGuestsPerBooking,
        requireDuesPaid,
        restrictOutstandingPenalties,
        requireAdminApprovalForExceptions,
      ];
}

/// E. Cancellation and no-show rules.
class CancellationNoShowRules extends Equatable {
  const CancellationNoShowRules({
    this.cancellationCutoffHours = 4,
    this.cancellationFee = 0,
    this.maxCancellationsPerMonth = 3,
    this.noShowGraceMinutes = 15,
    this.noShowPenalty = 0,
    this.autoCancelIfNotCheckedIn = false,
    this.noShowRestrictionThreshold = 3,
    this.noShowRestrictionDays = 7,
    this.refundPolicy = 'full_before_cutoff',
    this.allowAdminOverride = true,
  });

  final int cancellationCutoffHours;
  final double cancellationFee;
  final int maxCancellationsPerMonth;
  final int noShowGraceMinutes;
  final double noShowPenalty;
  final bool autoCancelIfNotCheckedIn;
  final int noShowRestrictionThreshold;
  final int noShowRestrictionDays;
  final String refundPolicy; // full_before_cutoff | partial | no_refund
  final bool allowAdminOverride;

  factory CancellationNoShowRules.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const CancellationNoShowRules();
    return CancellationNoShowRules(
      cancellationCutoffHours:
          (map['cancellationCutoffHours'] as num?)?.toInt() ?? 4,
      cancellationFee: (map['cancellationFee'] as num?)?.toDouble() ?? 0,
      maxCancellationsPerMonth:
          (map['maxCancellationsPerMonth'] as num?)?.toInt() ?? 3,
      noShowGraceMinutes: (map['noShowGraceMinutes'] as num?)?.toInt() ?? 15,
      noShowPenalty: (map['noShowPenalty'] as num?)?.toDouble() ?? 0,
      autoCancelIfNotCheckedIn:
          map['autoCancelIfNotCheckedIn'] as bool? ?? false,
      noShowRestrictionThreshold:
          (map['noShowRestrictionThreshold'] as num?)?.toInt() ?? 3,
      noShowRestrictionDays:
          (map['noShowRestrictionDays'] as num?)?.toInt() ?? 7,
      refundPolicy: map['refundPolicy'] as String? ?? 'full_before_cutoff',
      allowAdminOverride: map['allowAdminOverride'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'cancellationCutoffHours': cancellationCutoffHours,
        'cancellationFee': cancellationFee,
        'maxCancellationsPerMonth': maxCancellationsPerMonth,
        'noShowGraceMinutes': noShowGraceMinutes,
        'noShowPenalty': noShowPenalty,
        'autoCancelIfNotCheckedIn': autoCancelIfNotCheckedIn,
        'noShowRestrictionThreshold': noShowRestrictionThreshold,
        'noShowRestrictionDays': noShowRestrictionDays,
        'refundPolicy': refundPolicy,
        'allowAdminOverride': allowAdminOverride,
      };

  CancellationNoShowRules copyWith({
    int? cancellationCutoffHours,
    double? cancellationFee,
    int? maxCancellationsPerMonth,
    int? noShowGraceMinutes,
    double? noShowPenalty,
    bool? autoCancelIfNotCheckedIn,
    int? noShowRestrictionThreshold,
    int? noShowRestrictionDays,
    String? refundPolicy,
    bool? allowAdminOverride,
  }) =>
      CancellationNoShowRules(
        cancellationCutoffHours:
            cancellationCutoffHours ?? this.cancellationCutoffHours,
        cancellationFee: cancellationFee ?? this.cancellationFee,
        maxCancellationsPerMonth:
            maxCancellationsPerMonth ?? this.maxCancellationsPerMonth,
        noShowGraceMinutes: noShowGraceMinutes ?? this.noShowGraceMinutes,
        noShowPenalty: noShowPenalty ?? this.noShowPenalty,
        autoCancelIfNotCheckedIn:
            autoCancelIfNotCheckedIn ?? this.autoCancelIfNotCheckedIn,
        noShowRestrictionThreshold:
            noShowRestrictionThreshold ?? this.noShowRestrictionThreshold,
        noShowRestrictionDays:
            noShowRestrictionDays ?? this.noShowRestrictionDays,
        refundPolicy: refundPolicy ?? this.refundPolicy,
        allowAdminOverride: allowAdminOverride ?? this.allowAdminOverride,
      );

  @override
  List<Object?> get props => [
        cancellationCutoffHours,
        cancellationFee,
        maxCancellationsPerMonth,
        noShowGraceMinutes,
        noShowPenalty,
        autoCancelIfNotCheckedIn,
        noShowRestrictionThreshold,
        noShowRestrictionDays,
        refundPolicy,
        allowAdminOverride,
      ];
}

/// Complete per-amenity configurable rules stored in `resource.metadata['amenityRules']`.
class AmenityRules extends Equatable {
  const AmenityRules({
    this.activeResidentsOnly = true,
    this.preventOverlapping = true,
    this.requiresConfirmation = false,
    this.allowMaintenanceBlock = true,
    this.window = const BookingWindowRules(),
    this.limits = const BookingLimitRules(),
    this.slot = const SlotDurationRules(),
    this.eligibility = const EligibilityRules(),
    this.cancellation = const CancellationNoShowRules(),
  });

  final bool activeResidentsOnly;
  final bool preventOverlapping;
  final bool requiresConfirmation;
  final bool allowMaintenanceBlock;
  final BookingWindowRules window;
  final BookingLimitRules limits;
  final SlotDurationRules slot;
  final EligibilityRules eligibility;
  final CancellationNoShowRules cancellation;

  factory AmenityRules.fromResourceMetadata(Map<String, dynamic> metadata) {
    final raw = metadata['amenityRules'];
    if (raw is Map<String, dynamic>) {
      return AmenityRules.fromMap(raw);
    }
    return const AmenityRules();
  }

  factory AmenityRules.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const AmenityRules();
    return AmenityRules(
      activeResidentsOnly: map['activeResidentsOnly'] as bool? ?? true,
      preventOverlapping: map['preventOverlapping'] as bool? ?? true,
      requiresConfirmation: map['requiresConfirmation'] as bool? ?? false,
      allowMaintenanceBlock: map['allowMaintenanceBlock'] as bool? ?? true,
      window: BookingWindowRules.fromMap(map['window'] as Map<String, dynamic>?),
      limits: BookingLimitRules.fromMap(map['limits'] as Map<String, dynamic>?),
      slot: SlotDurationRules.fromMap(map['slot'] as Map<String, dynamic>?),
      eligibility:
          EligibilityRules.fromMap(map['eligibility'] as Map<String, dynamic>?),
      cancellation: CancellationNoShowRules.fromMap(
        map['cancellation'] as Map<String, dynamic>?,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        'activeResidentsOnly': activeResidentsOnly,
        'preventOverlapping': preventOverlapping,
        'requiresConfirmation': requiresConfirmation,
        'allowMaintenanceBlock': allowMaintenanceBlock,
        'window': window.toMap(),
        'limits': limits.toMap(),
        'slot': slot.toMap(),
        'eligibility': eligibility.toMap(),
        'cancellation': cancellation.toMap(),
      };

  AmenityRules copyWith({
    bool? activeResidentsOnly,
    bool? preventOverlapping,
    bool? requiresConfirmation,
    bool? allowMaintenanceBlock,
    BookingWindowRules? window,
    BookingLimitRules? limits,
    SlotDurationRules? slot,
    EligibilityRules? eligibility,
    CancellationNoShowRules? cancellation,
  }) =>
      AmenityRules(
        activeResidentsOnly: activeResidentsOnly ?? this.activeResidentsOnly,
        preventOverlapping: preventOverlapping ?? this.preventOverlapping,
        requiresConfirmation: requiresConfirmation ?? this.requiresConfirmation,
        allowMaintenanceBlock:
            allowMaintenanceBlock ?? this.allowMaintenanceBlock,
        window: window ?? this.window,
        limits: limits ?? this.limits,
        slot: slot ?? this.slot,
        eligibility: eligibility ?? this.eligibility,
        cancellation: cancellation ?? this.cancellation,
      );

  @override
  List<Object?> get props => [
        activeResidentsOnly,
        preventOverlapping,
        requiresConfirmation,
        allowMaintenanceBlock,
        window,
        limits,
        slot,
        eligibility,
        cancellation,
      ];
}

/// Evaluates [AmenityRules] against a proposed booking or cancellation.
class AmenityRulesValidator {
  const AmenityRulesValidator();

  /// Returns `null` if the booking is allowed, or a human-readable reason if blocked.
  String? validateBooking({
    required AmenityRules rules,
    required String resourceId,
    required String memberId,
    required DateTime startTime,
    required DateTime endTime,
    required List<BookingRecord> existingBookings,
    DateTime? now,
    bool isMemberActive = true,
    bool isApprovedResident = true,
    String residentType = 'owner', // owner | tenant
    String? memberBlock,
    int? memberAge,
    bool duesPaid = true,
    bool hasOutstandingPenalties = false,
    int guestCount = 0,
    bool isHoliday = false,
  }) {
    final current = now ?? DateTime.now();

    if (rules.activeResidentsOnly && !isMemberActive) {
      return 'Only active residents can book this amenity.';
    }
    if (rules.eligibility.approvedResidentsOnly && !isApprovedResident) {
      return 'Only approved residents can book this amenity.';
    }
    if (rules.eligibility.residentType == 'owners_only' &&
        residentType != 'owner') {
      return 'This amenity is restricted to owners only.';
    }
    if (rules.eligibility.residentType == 'tenants_only' &&
        residentType != 'tenant') {
      return 'This amenity is restricted to tenants only.';
    }
    if (rules.eligibility.eligibleBlocks.isNotEmpty) {
      final normalized = (memberBlock ?? '').trim().toLowerCase();
      final allowed = rules.eligibility.eligibleBlocks
          .map((b) => b.trim().toLowerCase())
          .contains(normalized);
      if (!allowed) {
        return 'Your block/tower is not eligible for this amenity.';
      }
    }
    if (rules.eligibility.minAge > 0 &&
        memberAge != null &&
        memberAge < rules.eligibility.minAge) {
      return 'Minimum age requirement is ${rules.eligibility.minAge}.';
    }
    if (rules.eligibility.requireDuesPaid && !duesPaid) {
      return 'Membership dues must be paid before booking.';
    }
    if (rules.eligibility.restrictOutstandingPenalties &&
        hasOutstandingPenalties) {
      return 'Bookings are restricted due to outstanding penalties.';
    }
    if (guestCount > 0) {
      if (!rules.eligibility.allowGuests) {
        return 'Guest bookings are not allowed for this amenity.';
      }
      if (guestCount > rules.eligibility.maxGuestsPerBooking) {
        return 'Maximum ${rules.eligibility.maxGuestsPerBooking} guests allowed per booking.';
      }
    }

    if (!endTime.isAfter(startTime)) {
      return 'End time must be after start time.';
    }

    // A. Booking window checks
    final minutesUntilStart = startTime.difference(current).inMinutes;
    if (minutesUntilStart < rules.window.minAdvanceMinutes) {
      return 'Bookings must be made at least ${rules.window.minAdvanceMinutes} minutes in advance.';
    }
    final maxDays = rules.window.maxAdvanceDays;
    if (startTime.difference(current).inDays > maxDays) {
      return 'Bookings cannot be made more than $maxDays days in advance.';
    }
    if (!rules.window.allowSameDayBooking &&
        startTime.year == current.year &&
        startTime.month == current.month &&
        startTime.day == current.day) {
      return 'Same-day bookings are not allowed for this amenity.';
    }
    if (!rules.window.allowedWeekdays.contains(startTime.weekday)) {
      return 'Bookings are not allowed on this day of the week.';
    }
    if (!rules.window.allowHolidays && isHoliday) {
      return 'Bookings are not allowed on holidays.';
    }
    if (current.hour < rules.window.bookingOpeningHour ||
        current.hour >= rules.window.bookingClosingHour) {
      return 'Booking window is open between ${rules.window.bookingOpeningHour}:00 and ${rules.window.bookingClosingHour}:00.';
    }

    // C. Slot & duration checks
    final durationMinutes = endTime.difference(startTime).inMinutes;
    if (durationMinutes < rules.slot.minDurationMinutes) {
      return 'Minimum booking duration is ${rules.slot.minDurationMinutes} minutes.';
    }
    final maxDur = rules.limits.maxDurationMinutes < rules.slot.maxDurationMinutes
        ? rules.limits.maxDurationMinutes
        : rules.slot.maxDurationMinutes;
    if (durationMinutes > maxDur) {
      return 'Maximum booking duration is $maxDur minutes.';
    }
    if (!rules.slot.allowCustomDuration &&
        durationMinutes % rules.slot.slotDurationMinutes != 0) {
      return 'Booking duration must be a multiple of ${rules.slot.slotDurationMinutes} minutes.';
    }

    final isWeekend = startTime.weekday == DateTime.saturday ||
        startTime.weekday == DateTime.sunday;
    final opStart =
        isWeekend ? rules.slot.weekendStartHour : rules.slot.weekdayStartHour;
    final opEnd =
        isWeekend ? rules.slot.weekendEndHour : rules.slot.weekdayEndHour;
    final startMinutesOfDay = startTime.hour * 60 + startTime.minute;
    final endMinutesOfDay = endTime.hour * 60 + endTime.minute;
    if (startMinutesOfDay < opStart * 60 || endMinutesOfDay > opEnd * 60) {
      return 'Operating hours are $opStart:00 to $opEnd:00.';
    }

    // B. Overlapping, buffer, consecutive, and per-member limits
    final activeStatuses = {'pending', 'confirmed', 'checked_in', 'maintenance'};
    final resourceBookings = existingBookings.where(
      (b) => b.resourceId == resourceId && activeStatuses.contains(b.status),
    );

    final buffer = Duration(minutes: rules.slot.bufferMinutes);
    for (final b in resourceBookings) {
      if (rules.preventOverlapping &&
          startTime.isBefore(b.endTime) &&
          endTime.isAfter(b.startTime)) {
        return b.status == 'maintenance'
            ? 'Selected slot is blocked for maintenance.'
            : 'Selected slot overlaps with an existing booking.';
      }
      if (rules.slot.bufferMinutes > 0) {
        final bufferedStart = b.startTime.subtract(buffer);
        final bufferedEnd = b.endTime.add(buffer);
        if (startTime.isBefore(bufferedEnd) &&
            endTime.isAfter(bufferedStart)) {
          return 'A ${rules.slot.bufferMinutes}-minute buffer is required between bookings.';
        }
      }
    }

    final memberBookings = existingBookings
        .where((b) =>
            b.memberId == memberId &&
            {'pending', 'confirmed', 'checked_in'}.contains(b.status))
        .toList();

    final dayCount = memberBookings
        .where((b) =>
            b.startTime.year == startTime.year &&
            b.startTime.month == startTime.month &&
            b.startTime.day == startTime.day)
        .length;
    if (dayCount >= rules.limits.maxBookingsPerDay) {
      return 'Maximum ${rules.limits.maxBookingsPerDay} booking(s) per day reached.';
    }

    final futureCount =
        memberBookings.where((b) => b.endTime.isAfter(current)).length;
    if (futureCount >= rules.limits.maxActiveFutureBookings) {
      return 'Maximum ${rules.limits.maxActiveFutureBookings} active/future bookings reached.';
    }

    final weekStart = startTime.subtract(Duration(days: startTime.weekday - 1));
    final weekStartDay =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    final weekEndDay = weekStartDay.add(const Duration(days: 7));
    final weekBookings = memberBookings.where((b) =>
        !b.startTime.isBefore(weekStartDay) && b.startTime.isBefore(weekEndDay));
    if (weekBookings.length >= rules.limits.maxBookingsPerWeek) {
      return 'Maximum ${rules.limits.maxBookingsPerWeek} bookings per week reached.';
    }

    final weekHours = weekBookings.fold<double>(
          0,
          (sum, b) => sum + b.endTime.difference(b.startTime).inMinutes / 60.0,
        ) +
        durationMinutes / 60.0;
    if (weekHours > rules.limits.maxTotalHoursPerWeek) {
      return 'Maximum ${rules.limits.maxTotalHoursPerWeek} booking hours per week exceeded.';
    }

    final monthCount = memberBookings
        .where((b) =>
            b.startTime.year == startTime.year &&
            b.startTime.month == startTime.month)
        .length;
    if (monthCount >= rules.limits.maxBookingsPerMonth) {
      return 'Maximum ${rules.limits.maxBookingsPerMonth} bookings per month reached.';
    }

    for (final b in memberBookings) {
      final isAdjacent = b.endTime.isAtSameMomentAs(startTime) ||
          b.startTime.isAtSameMomentAs(endTime);
      if (isAdjacent &&
          (!rules.limits.allowConsecutiveSlots ||
              !rules.slot.allowConsecutiveSlots)) {
        return 'Consecutive slot bookings are not allowed.';
      }
      if (rules.limits.minGapMinutes > 0) {
        final gapAfter = startTime.difference(b.endTime).inMinutes;
        final gapBefore = b.startTime.difference(endTime).inMinutes;
        if ((gapAfter >= 0 && gapAfter < rules.limits.minGapMinutes) ||
            (gapBefore >= 0 && gapBefore < rules.limits.minGapMinutes)) {
          return 'A minimum gap of ${rules.limits.minGapMinutes} minutes is required between your bookings.';
        }
      }
    }

    // E. No-show restriction check
    final noShows = existingBookings
        .where((b) =>
            b.memberId == memberId &&
            b.status == 'no_show' &&
            current.difference(b.endTime).inDays <=
                rules.cancellation.noShowRestrictionDays)
        .length;
    if (noShows >= rules.cancellation.noShowRestrictionThreshold) {
      return 'Booking temporarily restricted due to repeated no-shows.';
    }

    return null;
  }

  /// Returns `null` if cancellation is allowed, or a reason if blocked.
  String? validateCancellation({
    required AmenityRules rules,
    required BookingRecord booking,
    required List<BookingRecord> memberBookings,
    DateTime? now,
    bool isAdmin = false,
  }) {
    if (isAdmin && rules.cancellation.allowAdminOverride) {
      return null;
    }
    final current = now ?? DateTime.now();
    final hoursUntilStart = booking.startTime.difference(current).inHours;
    if (hoursUntilStart < rules.cancellation.cancellationCutoffHours) {
      return 'Cancellations must be made at least ${rules.cancellation.cancellationCutoffHours} hours before the slot.';
    }
    final monthlyCancellations = memberBookings
        .where((b) =>
            b.memberId == booking.memberId &&
            b.status == 'cancelled' &&
            b.startTime.year == current.year &&
            b.startTime.month == current.month)
        .length;
    if (monthlyCancellations >= rules.cancellation.maxCancellationsPerMonth) {
      return 'Maximum ${rules.cancellation.maxCancellationsPerMonth} cancellations per month reached.';
    }
    return null;
  }
}
