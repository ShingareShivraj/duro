class SalesIncentiveSettlement {
  final String salesPerson;
  final String company;
  final String currency;

  final String? salesMonth;

  final String fromDate;
  final String toDate;
  final String receiptCutoffDate;
  final String asOfDate;
  final String salesThrough;

  final String quarterlyReleaseBasis;

  final bool isProvisional;
  final bool settlementAvailable;

  final String? unavailableReason;
  final String advanceBasis;

  final IncentiveSettlementSummary summary;

  final List<IncentiveSettlementWeek> weeks;
  final List<IncentiveSettlementMonth> months;
  final List<IncentiveSettlementQuarter> quarters;
  final List<IncentiveSettlementInvoice> quarterlyInvoices;

  SalesIncentiveSettlement.fromJson(
      Map<String, dynamic> json,
      )   : salesPerson = _text(json['sales_person']),
        company = _text(json['company']),
        currency = _text(json['currency'], fallback: 'INR'),

        salesMonth = _nullableText(json['sales_month']),

        fromDate = _text(json['from_date']),
        toDate = _text(json['to_date']),

        receiptCutoffDate = _text(
          json['receipt_cutoff_date'] ?? json['as_of_date'],
        ),

        asOfDate = _text(
          json['as_of_date'] ?? json['receipt_cutoff_date'],
        ),

        salesThrough = _text(json['sales_through']),

        quarterlyReleaseBasis = _text(
          json['quarterly_release_basis'],
          fallback: 'full_payment_date',
        ),

        isProvisional = _boolean(json['is_provisional']),

        settlementAvailable = _boolean(
          json['settlement_available'],
        ),

        unavailableReason = _nullableText(
          json['unavailable_reason'],
        ),

        advanceBasis = _text(
          json['advance_basis'],
          fallback: 'independent_incentive',
        ),

        summary = IncentiveSettlementSummary.fromJson(
          _object(json['summary']),
        ),

        weeks = _parseList(
          json['weeks'],
          IncentiveSettlementWeek.fromJson,
        ),

        months = _parseList(
          json['months'],
          IncentiveSettlementMonth.fromJson,
        ),

        quarters = _parseList(
          json['quarters'],
          IncentiveSettlementQuarter.fromJson,
        ),

        quarterlyInvoices = _parseList(
          json['quarterly_invoices'],
          IncentiveSettlementInvoice.fromJson,
        );
}


// ─────────────────────────────────────────────
// SUMMARY
// ─────────────────────────────────────────────

class IncentiveSettlementSummary {
  final double creditedSales;

  final double? salaryBase;
  final double? salaryTargetMultiplier;

  final double? monthlyTarget;
  final double? fullMonthSales;
  final double? achievementPercent;

  final double weeklyIncentiveRate;
  final double weeklyIncentiveTotal;

  final double? monthlySlabRate;
  final double? monthlySlabIncentive;
  final double? monthlyIncentive;

  final double quarterlyIncentiveRate;

  final double qualifiedSalesFromCurrentQuarter;
  final double qualifiedSalesCarriedForward;
  final double releaseQualifiedSales;

  final double quarterlyPotentialIncentive;
  final double quarterlyEligibleIncentive;
  final double quarterlyPendingIncentive;
  final double quarterlyExpiredIncentive;
  final double quarterlyNeedsReviewIncentive;

  final double? totalCalculatedEligibleIncentive;

  final double? maximumPotentialSalesIncentive;

  final bool monthlyIncentiveComplete;
  final bool isProvisional;

  final List<String> unavailableMonths;

  final IncentiveQuarterlyTotals quarterlyTotals;

  // Legacy fields retained temporarily for existing UI compatibility.
  final double? weeklyShare;
  final double weeklyAdvancesUsed;
  final double? estimatedRecovery;
  final double? excessAdvancesForReview;

  IncentiveSettlementSummary.fromJson(
      Map<String, dynamic> json,
      )   : creditedSales = _requiredAmount(
    json['credited_sales'],
    'credited_sales',
  ),

        salaryBase = _amount(json['salary_base']),
        salaryTargetMultiplier = _amount(
          json['salary_target_multiplier'],
        ),

        monthlyTarget = _amount(json['monthly_target']),
        fullMonthSales = _amount(json['full_month_sales']),
        achievementPercent = _amount(
          json['achievement_percent'],
        ),

        weeklyIncentiveRate = _requiredAmount(
          json['weekly_incentive_rate'],
          'weekly_incentive_rate',
        ),

        weeklyIncentiveTotal = _requiredAmount(
          json['weekly_incentive_total'] ??
              json['estimated_weekly_advances'],
          'weekly_incentive_total',
        ),

        monthlySlabRate = _amount(
          json['monthly_slab_rate'] ?? json['slab_rate'],
        ),

        monthlySlabIncentive = _amount(
          json['monthly_slab_incentive'] ??
              json['final_incentive'],
        ),

        monthlyIncentive = _amount(
          json['monthly_incentive'] ??
              json['month_end_settlement'],
        ),

        quarterlyIncentiveRate = _requiredAmount(
          json['quarterly_incentive_rate'],
          'quarterly_incentive_rate',
        ),

        qualifiedSalesFromCurrentQuarter = _requiredAmount(
          json['qualified_sales_from_current_quarter'],
          'qualified_sales_from_current_quarter',
        ),

        qualifiedSalesCarriedForward = _requiredAmount(
          json['qualified_sales_carried_forward'],
          'qualified_sales_carried_forward',
        ),

        releaseQualifiedSales = _requiredAmount(
          json['release_qualified_sales'],
          'release_qualified_sales',
        ),

        quarterlyPotentialIncentive = _requiredAmount(
          json['quarterly_potential_incentive'],
          'quarterly_potential_incentive',
        ),

        quarterlyEligibleIncentive = _requiredAmount(
          json['quarterly_eligible_incentive'],
          'quarterly_eligible_incentive',
        ),

        quarterlyPendingIncentive = _requiredAmount(
          json['quarterly_pending_incentive'],
          'quarterly_pending_incentive',
        ),

        quarterlyExpiredIncentive = _requiredAmount(
          json['quarterly_expired_incentive'],
          'quarterly_expired_incentive',
        ),

        quarterlyNeedsReviewIncentive = _requiredAmount(
          json['quarterly_needs_review_incentive'],
          'quarterly_needs_review_incentive',
        ),

        totalCalculatedEligibleIncentive = _amount(
          json['total_calculated_eligible_incentive'] ??
              json['combined_calculated_amount'],
        ),

        maximumPotentialSalesIncentive = _amount(
          json['maximum_potential_sales_incentive'],
        ),

        monthlyIncentiveComplete = _boolean(
          json['monthly_incentive_complete'],
        ),

        isProvisional = _boolean(json['is_provisional']),

        unavailableMonths = _stringList(
          json['unavailable_months'],
        ),

        quarterlyTotals = IncentiveQuarterlyTotals.fromJson(
          _object(json['quarterly_totals']),
        ),

        weeklyShare = _amount(json['weekly_share']),

        weeklyAdvancesUsed =
            _amount(json['weekly_advances_used']) ?? 0.0,

        estimatedRecovery = _amount(
          json['estimated_recovery'],
        ),

        excessAdvancesForReview = _amount(
          json['excess_advances_for_review'],
        );

  // ── Legacy compatibility getters ─────────────────

  double? get slabRate => monthlySlabRate;

  double? get finalIncentive => monthlySlabIncentive;

  double? get monthlyShare => monthlyIncentive;

  double? get quarterlyShare => quarterlyPotentialIncentive;

  double get estimatedWeeklyAdvances => weeklyIncentiveTotal;

  double? get monthEndSettlement => monthlyIncentive;

  double? get combinedCalculatedAmount =>
      totalCalculatedEligibleIncentive;
}


// ─────────────────────────────────────────────
// QUARTERLY TOTALS
// ─────────────────────────────────────────────

class IncentiveQuarterlyTotals {
  final double? eligible;
  final double? pending;
  final double? expired;
  final double? needsReview;

  IncentiveQuarterlyTotals.fromJson(
      Map<String, dynamic> json,
      )   : eligible = _amount(json['eligible']),
        pending = _amount(json['pending']),
        expired = _amount(json['expired']),
        needsReview = _amount(json['needs_review']);
}


// ─────────────────────────────────────────────
// WEEKLY INCENTIVE
// ─────────────────────────────────────────────

class IncentiveSettlementWeek {
  final String week;
  final int? weekNumber;

  final String fromDate;
  final String throughDate;

  final double creditedSales;

  final double weeklyIncentive;
  final double weeklyIncentiveRate;

  IncentiveSettlementWeek.fromJson(
      Map<String, dynamic> json,
      )   : week = _text(json['week']),

        weekNumber = _integer(json['week_number']),

        fromDate = _text(json['from_date']),

        throughDate = _text(
          json['through_date'] ?? json['to_date'],
        ),

        creditedSales = _requiredAmount(
          json['credited_sales'],
          'weekly credited_sales',
        ),

        weeklyIncentive = _requiredAmount(
          json['weekly_incentive'] ??
              json['estimated_advance'],
          'weekly_incentive',
        ),

        weeklyIncentiveRate = _requiredAmount(
          json['weekly_incentive_rate'] ??
              json['advance_rate'],
          'weekly_incentive_rate',
        );

  String get toDate => throughDate;

  // Legacy compatibility getters.
  double get estimatedAdvance => weeklyIncentive;

  double get advanceRate => weeklyIncentiveRate;
}


// ─────────────────────────────────────────────
// MONTHLY INCENTIVE
// ─────────────────────────────────────────────

class IncentiveSettlementMonth {
  final String month;

  final String fromDate;
  final String toDate;

  final String? fullMonthThrough;

  final double creditedSales;
  final double? fullMonthSales;

  final double? salaryBase;
  final double? salaryTargetMultiplier;

  final double? monthlyTarget;

  final double? achievementPercent;
  final double? monthlySlabRate;
  final double? monthlyIncentive;

  final double weeklyIncentiveRate;
  final double weeklyIncentiveTotal;

  final double quarterlyIncentiveRate;
  final double quarterlyEligibleIncentive;

  final double? totalCalculatedEligibleIncentive;

  final bool isPartial;
  final bool isProvisional;
  final bool monthlyIncentiveComplete;

  final String? unavailableReason;

  IncentiveSettlementMonth.fromJson(
      Map<String, dynamic> json,
      )   : month = _text(json['month']),

        fromDate = _text(json['from_date']),
        toDate = _text(json['to_date']),

        fullMonthThrough = _nullableText(
          json['full_month_through'],
        ),

        creditedSales = _requiredAmount(
          json['credited_sales'],
          'monthly credited_sales',
        ),

        fullMonthSales = _amount(
          json['full_month_sales'],
        ),

        salaryBase = _amount(
          json['salary_base'],
        ),

        salaryTargetMultiplier = _amount(
          json['salary_target_multiplier'],
        ),

        monthlyTarget = _amount(
          json['monthly_target'],
        ),

        achievementPercent = _amount(
          json['achievement_percent'],
        ),

        monthlySlabRate = _amount(
          json['monthly_slab_rate'],
        ),

        monthlyIncentive = _amount(
          json['monthly_incentive'],
        ),

        weeklyIncentiveRate = _requiredAmount(
          json['weekly_incentive_rate'],
          'weekly_incentive_rate',
        ),

        weeklyIncentiveTotal = _requiredAmount(
          json['weekly_incentive_total'],
          'weekly_incentive_total',
        ),

        quarterlyIncentiveRate = _requiredAmount(
          json['quarterly_incentive_rate'],
          'quarterly_incentive_rate',
        ),

        quarterlyEligibleIncentive = _requiredAmount(
          json['quarterly_eligible_incentive'],
          'quarterly_eligible_incentive',
        ),

        totalCalculatedEligibleIncentive = _amount(
          json['total_calculated_eligible_incentive'],
        ),

        isPartial = _boolean(json['is_partial']),

        isProvisional = _boolean(json['is_provisional']),

        monthlyIncentiveComplete = _boolean(
          json['monthly_incentive_complete'],
        ),

        unavailableReason = _nullableText(
          json['unavailable_reason'],
        );
}


// ─────────────────────────────────────────────
// QUARTERLY INCENTIVE
// ─────────────────────────────────────────────

class IncentiveSettlementQuarter {
  final String salesQuarter;

  final String quarterFromDate;
  final String quarterToDate;

  final String fromDate;
  final String toDate;

  final String? scheduledSettlementDate;

  final double originalQuarterSales;

  final double qualifiedSalesFromCurrentQuarter;
  final double qualifiedSalesCarriedForward;
  final double releaseQualifiedSales;

  final double quarterlyIncentiveRate;

  final double quarterlyPotentialIncentive;
  final double quarterlyEligibleIncentive;
  final double quarterlyPendingIncentive;
  final double quarterlyExpiredIncentive;
  final double quarterlyNeedsReviewIncentive;

  final bool isPartial;
  final bool isProvisional;

  IncentiveSettlementQuarter.fromJson(
      Map<String, dynamic> json,
      )   : salesQuarter = _text(json['sales_quarter']),

        quarterFromDate = _text(json['quarter_from_date']),
        quarterToDate = _text(json['quarter_to_date']),

        fromDate = _text(json['from_date']),
        toDate = _text(json['to_date']),

        scheduledSettlementDate = _nullableText(
          json['scheduled_settlement_date'],
        ),

        originalQuarterSales = _requiredAmount(
          json['original_quarter_sales'],
          'original_quarter_sales',
        ),

        qualifiedSalesFromCurrentQuarter = _requiredAmount(
          json['qualified_sales_from_current_quarter'],
          'qualified_sales_from_current_quarter',
        ),

        qualifiedSalesCarriedForward = _requiredAmount(
          json['qualified_sales_carried_forward'],
          'qualified_sales_carried_forward',
        ),

        releaseQualifiedSales = _requiredAmount(
          json['release_qualified_sales'],
          'release_qualified_sales',
        ),

        quarterlyIncentiveRate = _requiredAmount(
          json['quarterly_incentive_rate'],
          'quarterly_incentive_rate',
        ),

        quarterlyPotentialIncentive = _requiredAmount(
          json['quarterly_potential_incentive'],
          'quarterly_potential_incentive',
        ),

        quarterlyEligibleIncentive = _requiredAmount(
          json['quarterly_eligible_incentive'],
          'quarterly_eligible_incentive',
        ),

        quarterlyPendingIncentive = _requiredAmount(
          json['quarterly_pending_incentive'],
          'quarterly_pending_incentive',
        ),

        quarterlyExpiredIncentive = _requiredAmount(
          json['quarterly_expired_incentive'],
          'quarterly_expired_incentive',
        ),

        quarterlyNeedsReviewIncentive = _requiredAmount(
          json['quarterly_needs_review_incentive'],
          'quarterly_needs_review_incentive',
        ),

        isPartial = _boolean(json['is_partial']),

        isProvisional = _boolean(json['is_provisional']);
}


// ─────────────────────────────────────────────
// QUARTERLY INVOICE DETAILS
// ─────────────────────────────────────────────

class IncentiveSettlementInvoice {
  final String invoice;
  final String customer;

  final String invoiceDate;
  final String deadline;

  final double creditedSales;

  final String salesQuarter;
  final String originalSalesQuarter;

  final String? incentiveReleaseQuarter;
  final String? scheduledSettlementDate;

  final String? fullPaymentDate;
  final int? daysTaken;

  final double quarterlyIncentiveRate;

  final double? quarterlyIncentiveAmount;
  final double? quarterlyPotentialIncentive;

  final bool inSelectedSalesPeriod;
  final bool inSelectedReleasePeriod;

  final String status;
  final String eligibilityStatus;

  final String? notes;
  final String? receiptReferences;

  // These are available if the updated backend exposes them.
  final double? verifiedReceiptAmount;
  final double? approvedDiscountAmount;
  final double? adjustedReceivableAmount;

  IncentiveSettlementInvoice.fromJson(
      Map<String, dynamic> json,
      )   : invoice = _text(json['invoice']),

        customer = _text(json['customer']),

        invoiceDate = _text(json['invoice_date']),

        deadline = _text(json['deadline']),

        creditedSales = _requiredAmount(
          json['credited_sales'],
          'invoice credited_sales',
        ),

        salesQuarter = _text(
          json['sales_quarter'] ??
              json['original_sales_quarter'],
        ),

        originalSalesQuarter = _text(
          json['original_sales_quarter'] ??
              json['sales_quarter'],
        ),

        incentiveReleaseQuarter = _nullableText(
          json['incentive_release_quarter'],
        ),

        scheduledSettlementDate = _nullableText(
          json['scheduled_settlement_date'],
        ),

        fullPaymentDate = _nullableText(
          json['full_payment_date'],
        ),

        daysTaken = _integer(json['days_taken']),

        quarterlyIncentiveRate = _requiredAmount(
          json['quarterly_incentive_rate'],
          'quarterly_incentive_rate',
        ),

        quarterlyIncentiveAmount = _amount(
          json['quarterly_incentive_amount'] ??
              json['quarterly_amount'],
        ),

        quarterlyPotentialIncentive = _amount(
          json['quarterly_potential_incentive'],
        ),

        inSelectedSalesPeriod = _boolean(
          json['in_selected_sales_period'],
        ),

        inSelectedReleasePeriod = _boolean(
          json['in_selected_release_period'],
        ),

        status = _normalizeStatus(
          json['status'] ?? json['eligibility_status'],
        ),

        eligibilityStatus = _text(
          json['eligibility_status'] ?? json['status'],
        ),

        notes = _nullableText(json['notes']),

        receiptReferences = _nullableText(
          json['receipt_references'],
        ),

        verifiedReceiptAmount = _amount(
          json['verified_receipt_amount'],
        ),

        approvedDiscountAmount = _amount(
          json['approved_discount_amount'],
        ),

        adjustedReceivableAmount = _amount(
          json['adjusted_receivable_amount'],
        );

  // Legacy compatibility getter.
  double? get quarterlyAmount => quarterlyIncentiveAmount;

  // Status helpers for the new UI.
  bool get isEligible => status == 'eligible';

  bool get isPending => status == 'pending';

  bool get isExpired => status == 'expired';

  bool get needsReview => status == 'needs_review';
}


// ─────────────────────────────────────────────
// JSON PARSING HELPERS
// ─────────────────────────────────────────────

Map<String, dynamic> _object(Object? value) {
  if (value is! Map) {
    throw const FormatException(
      'Expected a settlement JSON object.',
    );
  }

  return Map<String, dynamic>.from(value);
}


List<T> _parseList<T>(
    Object? value,
    T Function(Map<String, dynamic>) fromJson,
    ) {
  if (value == null) {
    return List<T>.empty(growable: false);
  }

  if (value is! List) {
    throw const FormatException(
      'Expected a settlement JSON list.',
    );
  }

  return List<T>.unmodifiable(
    value.map(
          (row) => fromJson(_object(row)),
    ),
  );
}


List<String> _stringList(Object? value) {
  if (value == null) {
    return const <String>[];
  }

  if (value is! List) {
    throw const FormatException(
      'Expected a list of strings.',
    );
  }

  return List<String>.unmodifiable(
    value.map((item) => item.toString()),
  );
}


String _text(
    Object? value, {
      String fallback = '',
    }) {
  return value?.toString() ?? fallback;
}


String? _nullableText(Object? value) {
  if (value == null) return null;

  final result = value.toString().trim();

  return result.isEmpty ? null : result;
}


double? _amount(Object? value) {
  if (value == null) return null;

  if (value is num) {
    return value.toDouble();
  }

  if (value is String) {
    return double.tryParse(value.trim());
  }

  return null;
}


double _requiredAmount(
    Object? value,
    String fieldName,
    ) {
  final result = _amount(value);

  if (result == null || !result.isFinite) {
    throw FormatException(
      'Missing or invalid settlement amount: $fieldName',
    );
  }

  return result;
}


int? _integer(Object? value) {
  if (value is int) return value;

  if (value is num) return value.toInt();

  return int.tryParse(value?.toString() ?? '');
}


bool _boolean(Object? value) {
  if (value is bool) return value;

  if (value is num) return value != 0;

  final text = value?.toString().toLowerCase();

  return text == 'true' || text == '1';
}


String _normalizeStatus(Object? value) {
  return _text(value)
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll('-', '_');
}