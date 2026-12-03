import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:stacked/stacked.dart';

import '../../../model/sales_incentive_settlement.dart';
import 'sales_incentive_settlement_viewmodel.dart';

// ── Design tokens ─────────────────────────────────────

const _primary = Color(0xFF1769E0);
const _deepBlue = Color(0xFF0C3F9F);
const _green = Color(0xFF079669);
const _red = Color(0xFFDC4C4C);
const _orange = Color(0xFFD97706);
const _purple = Color(0xFF7257E8);
const _ink = Color(0xFF14213D);
const _muted = Color(0xFF667085);
const _border = Color(0xFFE5EAF2);
const _background = Color(0xFFF4F7FC);

// Change to true whenever Needs Review is required.
const bool _showNeedsReview = false;


// ── Main Screen ───────────────────────────────────────

class SalesIncentiveSettlementScreen extends StatefulWidget {
  const SalesIncentiveSettlementScreen({
    super.key,
    required this.initialMonth,
  });

  final DateTime initialMonth;

  @override
  State<SalesIncentiveSettlementScreen> createState() =>
      _SalesIncentiveSettlementScreenState();
}

class _SalesIncentiveSettlementScreenState
    extends State<SalesIncentiveSettlementScreen>
    with SingleTickerProviderStateMixin {

  late final TabController _tabs;

  @override
  void initState() {
    super.initState();

    _tabs = TabController(
      length: 5,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<
        SalesIncentiveSettlementViewModel>.reactive(
      viewModelBuilder: () =>
          SalesIncentiveSettlementViewModel(
            initialMonth: widget.initialMonth,
          ),
      onViewModelReady: (model) => model.load(),
      builder: (context, model, _) {
        return Scaffold(
          backgroundColor: _background,

          appBar: AppBar(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,

            title: const Text(
              'Sales Incentives',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),

            actions: [
              IconButton(
                tooltip: 'Reset filters',
                onPressed:
                model.isBusy ? null : model.resetFilters,
                icon: const Icon(Icons.filter_alt_off_outlined),
              ),

              IconButton(
                tooltip: 'Refresh',
                onPressed:
                model.isBusy ? null : model.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),

          body: SafeArea(
            top: false,
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverToBoxAdapter(
                    child: _FilterHeader(model: model),
                  ),

                  if (model.isBusy)
                    const SliverToBoxAdapter(
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: _primary,
                      ),
                    ),

                  if (model.errorMessage != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: _Notice(
                          icon: Icons.error_outline_rounded,
                          color: _red,
                          message: model.errorMessage!,
                        ),
                      ),
                    ),
                ];
              },

              body: _buildContent(model),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(
      SalesIncentiveSettlementViewModel model,
      ) {
    final data = model.data;

    if (data == null && model.isBusy) {
      return const Center(
        child: CircularProgressIndicator(
          color: _primary,
        ),
      );
    }

    if (data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.analytics_outlined,
                size: 54,
                color: _muted,
              ),

              const SizedBox(height: 12),

              const Text(
                'Incentive data unavailable',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: model.load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            labelColor: _primary,
            unselectedLabelColor: _muted,
            indicatorColor: _primary,
            indicatorWeight: 3,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Weekly'),
              Tab(text: 'Monthly'),
              Tab(text: 'Quarterly'),
              Tab(text: 'Invoices'),
            ],
          ),
        ),

        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _OverviewTab(
                data: data,
                onRefresh: model.refresh,
              ),

              _WeeklyTab(
                data: data,
                onRefresh: model.refresh,
              ),

              _MonthlyTab(
                data: data,
                onRefresh: model.refresh,
              ),

              _QuarterlyTab(
                data: data,
                onRefresh: model.refresh,
              ),

              _InvoiceTab(
                data: data,
                onRefresh: model.refresh,
              ),
            ],
          ),
        ),
      ],
    );
  }
}


// ── Filters ───────────────────────────────────────────

class _FilterHeader extends StatelessWidget {
  const _FilterHeader({
    required this.model,
  });

  final SalesIncentiveSettlementViewModel model;

  Future<void> _pickRange(BuildContext context) async {
    final result = await showDateRangePicker(
      context: context,

      firstDate: _earliestDate,

      lastDate: model.today,

      initialDateRange: DateTimeRange(
        start: model.fromDate,
        end: model.toDate,
      ),

      helpText: 'Select reporting period',

      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!context.mounted) return;

    if (result != null) {
      await model.selectDateRange(
        result.start,
        result.end,
      );
    }
  }

  DateTime get _earliestDate {
    final minimum = DateTime(2020);
    return model.fromDate.isBefore(minimum)
        ? model.fromDate
        : minimum;
  }

  Future<void> _pickCutoff(BuildContext context) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: model.receiptCutoffDate,
      firstDate: model.toDate,
      lastDate: model.today,
      helpText: 'Payment status as of',
    );

    if (!context.mounted) return;

    if (selected != null) {
      await model.selectReceiptCutoffDate(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = model.data;

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          if (data != null) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _primary.withOpacity(.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: _primary,
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.salesPerson,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      Text(
                        data.company,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
          ],

          _DateTile(
            icon: Icons.date_range_rounded,
            label: 'Reporting period',
            value:
            '${_formatDate(model.fromDate)} – '
                '${_formatDate(model.toDate)}',
            onTap: model.isBusy
                ? null
                : () => _pickRange(context),
          ),

          const SizedBox(height: 8),

          _DateTile(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Payment status as of',
            value: _formatDate(
              model.receiptCutoffDate,
            ),
            onTap: model.isBusy
                ? null
                : () => _pickCutoff(context),
          ),
        ],
      ),
    );
  }
}


class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _background,
      borderRadius: BorderRadius.circular(12),

      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),

        child: Padding(
          padding: const EdgeInsets.all(10),

          child: Row(
            children: [
              Icon(
                icon,
                color: _primary,
                size: 20,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      value,
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: _muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ── Overview ──────────────────────────────────────────

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.data,
    required this.onRefresh,
  });

  final SalesIncentiveSettlement data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final summary = data.summary;
    final money = _Money(data.currency);

    return RefreshIndicator(
      onRefresh: onRefresh,

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),

        children: [
          Container(
            padding: const EdgeInsets.all(20),

            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_primary, _deepBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),

              borderRadius: BorderRadius.circular(22),
            ),

            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 21,
                    ),

                    const SizedBox(width: 8),

                    const Expanded(
                      child: Text(
                        'Total calculated incentive',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),

                    if (data.isProvisional)
                      const _StatusBadge(
                        label: 'Provisional',
                        color: Colors.white,
                      ),
                  ],
                ),

                const SizedBox(height: 14),

                Text(
                  money.format(
                    summary.totalCalculatedEligibleIncentive,
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  summary.monthlyIncentiveComplete
                      ? 'Weekly + Monthly + Eligible Quarterly'
                      : 'Available incentive components only',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 18),

                const Divider(color: Colors.white24),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total credited sales',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),

                    Text(
                      money.format(
                        summary.creditedSales,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (!summary.monthlyIncentiveComplete) ...[
            _Notice(
              icon: Icons.info_outline_rounded,
              color: _orange,

              message:
              'Monthly incentive configuration is '
                  'unavailable for one or more months. '
                  'Weekly and quarterly incentives remain '
                  'available.',

            ),

            const SizedBox(height: 12),
          ],

          _Card(
            title: 'Incentive breakdown',

            children: [
              _IncentiveTile(
                icon: Icons.calendar_view_week_rounded,
                color: _green,
                title: 'Weekly incentive',

                subtitle:
                'Weekly sales × '
                    '${_percent(summary.weeklyIncentiveRate)}',

                value: money.format(
                  summary.weeklyIncentiveTotal,
                ),
              ),

              const Divider(height: 22),

              _IncentiveTile(
                icon: Icons.track_changes_rounded,
                color: _primary,
                title: 'Monthly incentive',

                subtitle: summary.monthlyIncentiveComplete
                    ? 'Based on achieved commission slab'
                    : 'Monthly calculation incomplete',

                value: money.format(
                  summary.monthlyIncentive,
                ),
              ),

              const Divider(height: 22),

              _IncentiveTile(
                icon: Icons.savings_outlined,
                color: _purple,
                title: 'Quarterly incentive',

                subtitle:
                'Qualified sales × '
                    '${_percent(summary.quarterlyIncentiveRate)}',

                value: money.format(
                  summary.quarterlyEligibleIncentive,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _Card(
            title: 'Quarterly collection status',

            children: [
              _ValueRow(
                label: 'Eligible incentive',
                value: money.format(
                  summary.quarterlyEligibleIncentive,
                ),
                color: _green,
              ),

              _ValueRow(
                label: 'Pending incentive',
                value: money.format(
                  summary.quarterlyPendingIncentive,
                ),
                color: _orange,
              ),

              _ValueRow(
                label: 'Lost incentive',
                value: money.format(
                  summary.quarterlyExpiredIncentive,
                ),
                color: _red,
              ),

              if (_showNeedsReview)
                _ValueRow(
                  label: 'Needs Review',
                  value: money.format(
                    summary.quarterlyNeedsReviewIncentive,
                  ),
                  color: _orange,
                ),

              const Divider(),

              _ValueRow(
                label: 'Total eligible sales',
                value: money.format(
                  summary.releaseQualifiedSales,
                ),
              ),

              _ValueRow(
                label: 'Carried-forward eligible sales',
                value: money.format(
                  summary.qualifiedSalesCarriedForward,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _Notice(
            icon: Icons.info_outline_rounded,
            color: _primary,
            message:
            'These are calculated incentive amounts, '
                'not actual employee payments. Quarterly '
                'incentives qualify when the required customer '
                'payment is completed within 45 days.',
          ),
        ],
      ),
    );
  }
}


// ── Weekly Tab ────────────────────────────────────────

class _WeeklyTab extends StatelessWidget {
  const _WeeklyTab({
    required this.data,
    required this.onRefresh,
  });

  final SalesIncentiveSettlement data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final money = _Money(data.currency);

    return RefreshIndicator(
      onRefresh: onRefresh,

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),

        children: [
          _AmountBanner(
            title: 'Total weekly incentive',
            amount: money.format(
              data.summary.weeklyIncentiveTotal,
            ),
            subtitle:
            'Independent rate: '
                '${_percent(data.summary.weeklyIncentiveRate)}',
            color: _green,
            icon: Icons.calendar_view_week_rounded,
          ),

          const SizedBox(height: 12),

          if (data.weeks.isEmpty)
            const _EmptyState(
              message: 'No weekly records available.',
            ),

          for (final week in data.weeks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),

              child: _Card(
                title: week.week,

                trailing: Text(
                  money.format(week.weeklyIncentive),
                  style: const TextStyle(
                    color: _green,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                children: [
                  Text(
                    '${_date(week.fromDate)} – '
                        '${_date(week.toDate)}',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                    ),
                  ),

                  const Divider(height: 22),

                  _ValueRow(
                    label: 'Weekly sales',
                    value: money.format(
                      week.creditedSales,
                    ),
                  ),

                  _ValueRow(
                    label: 'Incentive rate',
                    value: _percent(
                      week.weeklyIncentiveRate,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}


// ── Monthly Tab ───────────────────────────────────────

class _MonthlyTab extends StatelessWidget {
  const _MonthlyTab({
    required this.data,
    required this.onRefresh,
  });

  final SalesIncentiveSettlement data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final money = _Money(data.currency);

    return RefreshIndicator(
      onRefresh: onRefresh,

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),

        children: [
          _AmountBanner(
            title: 'Total monthly incentive',

            amount: money.format(
              data.summary.monthlyIncentive,
            ),

            subtitle:
            data.summary.monthlyIncentiveComplete
                ? 'Full achieved slab incentive'
                : 'Available monthly amounts only',

            color: _primary,
            icon: Icons.track_changes_rounded,
          ),

          const SizedBox(height: 12),

          if (data.months.isEmpty)
            const _EmptyState(
              message: 'No monthly records available.',
            ),

          for (final month in data.months)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),

              child: _Card(
                title: _monthLabel(month.month),

                trailing: Text(
                  money.format(month.monthlyIncentive),

                  style: const TextStyle(
                    color: _primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,

                    children: [
                      if (month.isPartial)
                        const _StatusBadge(
                          label: 'Partial period',
                          color: _primary,
                        ),

                      if (month.isProvisional)
                        const _StatusBadge(
                          label: 'Provisional',
                          color: _orange,
                        ),

                      if (!month.monthlyIncentiveComplete)
                        const _StatusBadge(
                          label: 'Unavailable',
                          color: _orange,
                        ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  _ValueRow(
                    label: 'Monthly target',
                    value: money.format(
                      month.monthlyTarget,
                    ),
                  ),

                  _ValueRow(
                    label: 'Selected period sales',
                    value: money.format(
                      month.creditedSales,
                    ),
                  ),

                  _ValueRow(
                    label: 'Full month sales',
                    value: money.format(
                      month.fullMonthSales,
                    ),
                  ),

                  _ValueRow(
                    label: 'Target achievement',
                    value: _percent(
                      month.achievementPercent,
                    ),
                  ),

                  if (month.achievementPercent != null) ...[
                    const SizedBox(height: 8),

                    ClipRRect(
                      borderRadius:
                      BorderRadius.circular(8),

                      child: LinearProgressIndicator(
                        minHeight: 9,

                        value: (
                            month.achievementPercent! / 100
                        ).clamp(0.0, 1.0).toDouble(),

                        backgroundColor:
                        const Color(0xFFE8EEF7),

                        color:
                        month.achievementPercent! >= 100
                            ? _green
                            : _primary,
                      ),
                    ),

                    const SizedBox(height: 10),
                  ],

                  _ValueRow(
                    label: 'Commission slab',
                    value: _percent(
                      month.monthlySlabRate,
                    ),
                  ),

                  const Divider(),

                  _ValueRow(
                    label: 'Monthly incentive',
                    value: money.format(
                      month.monthlyIncentive,
                    ),
                    color: _green,
                    emphasized: true,
                  ),

                  if (!month.monthlyIncentiveComplete)
                    _Notice(
                      icon: Icons.info_outline_rounded,
                      color: _orange,
                      message: _unavailableMessage(
                        month.unavailableReason,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}


// ── Quarterly Tab ─────────────────────────────────────

class _QuarterlyTab extends StatelessWidget {
  const _QuarterlyTab({
    required this.data,
    required this.onRefresh,
  });

  final SalesIncentiveSettlement data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final money = _Money(data.currency);

    return RefreshIndicator(
      onRefresh: onRefresh,

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),

        children: [
          _AmountBanner(
            title: 'Eligible quarterly incentive',

            amount: money.format(
              data.summary.quarterlyEligibleIncentive,
            ),

            subtitle:
            'Quarterly rate: '
                '${_percent(data.summary.quarterlyIncentiveRate)}',

            color: _purple,
            icon: Icons.savings_rounded,
          ),

          const SizedBox(height: 12),

          if (data.quarters.isEmpty)
            const _EmptyState(
              message: 'No quarterly records available.',
            ),

          for (final quarter in data.quarters)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),

              child: _Card(
                title: quarter.salesQuarter,

                trailing: Text(
                  money.format(
                    quarter.quarterlyEligibleIncentive,
                  ),

                  style: const TextStyle(
                    color: _green,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                children: [
                  Text(
                    '${_date(quarter.fromDate)} – '
                        '${_date(quarter.toDate)}',

                    style: const TextStyle(
                      fontSize: 12,
                      color: _muted,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 6,
                    runSpacing: 6,

                    children: [
                      if (quarter.isPartial)
                        const _StatusBadge(
                          label: 'Partial period',
                          color: _primary,
                        ),

                      if (quarter.isProvisional)
                        const _StatusBadge(
                          label: 'Provisional',
                          color: _orange,
                        ),
                    ],
                  ),

                  const Divider(height: 22),

                  _ValueRow(
                    label: 'Original quarter sales',
                    value: money.format(
                      quarter.originalQuarterSales,
                    ),
                  ),

                  _ValueRow(
                    label: 'Current-quarter qualified sales',
                    value: money.format(
                      quarter.qualifiedSalesFromCurrentQuarter,
                    ),
                  ),

                  _ValueRow(
                    label: 'Previous-quarter qualified sales',
                    value: money.format(
                      quarter.qualifiedSalesCarriedForward,
                    ),
                  ),

                  const Divider(),

                  _ValueRow(
                    label: 'Total eligible sales',
                    value: money.format(
                      quarter.releaseQualifiedSales,
                    ),
                    emphasized: true,
                  ),

                  _ValueRow(
                    label: 'Quarterly incentive rate',
                    value: _percent(
                      quarter.quarterlyIncentiveRate,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.all(12),

                    decoration: BoxDecoration(
                      color: _green.withOpacity(.07),
                      borderRadius:
                      BorderRadius.circular(12),
                    ),

                    child: Column(
                      children: [
                        _ValueRow(
                          label: 'Eligible incentive',
                          value: money.format(
                            quarter.quarterlyEligibleIncentive,
                          ),
                          color: _green,
                          emphasized: true,
                        ),

                        _ValueRow(
                          label: 'Scheduled settlement',
                          value: _date(
                            quarter.scheduledSettlementDate,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  _ValueRow(
                    label: 'Pending incentive',
                    value: money.format(
                      quarter.quarterlyPendingIncentive,
                    ),
                    color: _orange,
                  ),

                  _ValueRow(
                    label: 'Lost incentive',
                    value: money.format(
                      quarter.quarterlyExpiredIncentive,
                    ),
                    color: _red,
                  ),

                  if (_showNeedsReview)
                    _ValueRow(
                      label: 'Needs Review',
                      value: money.format(
                        quarter.quarterlyNeedsReviewIncentive,
                      ),
                      color: _orange,
                    ),
                ],
              ),
            ),

          const _Notice(
            icon: Icons.swap_horiz_rounded,
            color: _primary,
            message:
            'Previous-quarter sales are included in the '
                'current quarterly release when qualifying '
                'payment is completed during this quarter.',
          ),
        ],
      ),
    );
  }
}


// ── Quarterly Invoice Details ─────────────────────────

class _InvoiceTab extends StatefulWidget {
  const _InvoiceTab({
    required this.data,
    required this.onRefresh,
  });

  final SalesIncentiveSettlement data;
  final Future<void> Function() onRefresh;

  @override
  State<_InvoiceTab> createState() => _InvoiceTabState();
}

class _InvoiceTabState extends State<_InvoiceTab> {
  String _status = 'all';
  String _search = '';

  List<IncentiveSettlementInvoice> get _visibleInvoices {
    return widget.data.quarterlyInvoices.where((invoice) {
      // Hide dedicated review records from this mobile view.
      if (!_showNeedsReview && invoice.needsReview) {
        return false;
      }

      if (_status != 'all' && invoice.status != _status) {
        return false;
      }

      final search = _search.trim().toLowerCase();

      if (search.isEmpty) return true;

      return invoice.invoice.toLowerCase().contains(search) ||
          invoice.customer.toLowerCase().contains(search);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final money = _Money(widget.data.currency);
    final invoices = _visibleInvoices;

    final filters = <String, String>{
      'all': 'All',
      'eligible': 'Eligible',
      'pending': 'Pending',
      'expired': 'Expired',

      if (_showNeedsReview)
        'needs_review': 'Needs Review',
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),

          child: TextField(
            onChanged: (value) {
              setState(() => _search = value);
            },

            decoration: InputDecoration(
              hintText: 'Search invoice or customer',

              prefixIcon: const Icon(
                Icons.search_rounded,
                color: _muted,
              ),

              filled: true,
              fillColor: Colors.white,

              contentPadding:
              const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _border),
              ),

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _border),
              ),
            ),
          ),
        ),

        SizedBox(
          height: 44,

          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            scrollDirection: Axis.horizontal,

            children: [
              for (final entry in filters.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),

                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: _status == entry.key,

                    selectedColor:
                    _primary.withOpacity(.12),

                    labelStyle: TextStyle(
                      color: _status == entry.key
                          ? _primary
                          : _muted,

                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),

                    onSelected: (_) {
                      setState(() => _status = entry.key);
                    },
                  ),
                ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),

          child: Row(
            children: [
              Text(
                '${invoices.length} invoices',

                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const Spacer(),

              const Text(
                'Quarterly details',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.onRefresh,

            child: invoices.isEmpty
                ? ListView(
              physics:
              const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.all(14),

              children: const [
                _EmptyState(
                  message: 'No matching invoices found.',
                ),
              ],
            )
                : ListView.separated(
              physics:
              const AlwaysScrollableScrollPhysics(),

              padding:
              const EdgeInsets.fromLTRB(14, 0, 14, 24),

              itemCount: invoices.length,

              separatorBuilder: (_, __) =>
              const SizedBox(height: 10),

              itemBuilder: (context, index) {
                return _InvoiceCard(
                  invoice: invoices[index],
                  money: money,
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}


class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoice,
    required this.money,
  });

  final IncentiveSettlementInvoice invoice;
  final _Money money;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(invoice.status);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),

      child: ExpansionTile(
        tilePadding: const EdgeInsets.all(12),

        childrenPadding: const EdgeInsets.fromLTRB(
          14, 0, 14, 14,
        ),

        shape: const Border(),

        leading: Container(
          padding: const EdgeInsets.all(9),

          decoration: BoxDecoration(
            color: color.withOpacity(.09),
            borderRadius: BorderRadius.circular(10),
          ),

          child: Icon(
            Icons.receipt_long_rounded,
            color: color,
          ),
        ),

        title: Text(
          invoice.invoice,

          style: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),

        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const SizedBox(height: 4),

            Text(
              invoice.customer,

              style: const TextStyle(
                color: _muted,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 7),

            _StatusBadge(
              label: _statusLabel(invoice.status),
              color: color,
            ),
          ],
        ),

        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,

          children: [
            Text(
              money.format(
                invoice.quarterlyIncentiveAmount,
              ),

              style: const TextStyle(
                color: _green,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),

            const Text(
              'Eligible',
              style: TextStyle(
                color: _muted,
                fontSize: 10,
              ),
            ),
          ],
        ),

        children: [
          const Divider(),

          _ValueRow(
            label: 'Invoice date',
            value: _date(invoice.invoiceDate),
          ),

          _ValueRow(
            label: 'Credited sales',
            value: money.format(invoice.creditedSales),
          ),

          _ValueRow(
            label: '45-day payment deadline',
            value: _date(invoice.deadline),
          ),

          _ValueRow(
            label: 'Full payment date',
            value: _date(invoice.fullPaymentDate),
          ),

          _ValueRow(
            label: 'Days taken',
            value: invoice.daysTaken == null
                ? '—'
                : '${invoice.daysTaken} days',
          ),

          const Divider(),

          _ValueRow(
            label: 'Original sales quarter',
            value: invoice.originalSalesQuarter,
          ),

          _ValueRow(
            label: 'Incentive release quarter',
            value: invoice.incentiveReleaseQuarter ?? '—',
          ),

          _ValueRow(
            label: 'Scheduled settlement',
            value: _date(invoice.scheduledSettlementDate),
          ),

          _ValueRow(
            label: 'Quarterly rate',
            value: _percent(invoice.quarterlyIncentiveRate),
          ),

          if (invoice.verifiedReceiptAmount != null)
            _ValueRow(
              label: 'Verified customer receipts',
              value: money.format(
                invoice.verifiedReceiptAmount,
              ),
            ),

          if (invoice.approvedDiscountAmount != null &&
              invoice.approvedDiscountAmount! > 0)
            _ValueRow(
              label: 'Approved discount',
              value: money.format(
                invoice.approvedDiscountAmount,
              ),
            ),

          if (invoice.adjustedReceivableAmount != null)
            _ValueRow(
              label: 'Adjusted receivable',
              value: money.format(
                invoice.adjustedReceivableAmount,
              ),
            ),

          const Divider(),

          _ValueRow(
            label: 'Possible incentive',
            value: money.format(
              invoice.quarterlyPotentialIncentive,
            ),
          ),

          _ValueRow(
            label: 'Eligible in selected period',
            value: money.format(
              invoice.quarterlyIncentiveAmount,
            ),
            color: _green,
            emphasized: true,
          ),

          if (invoice.isEligible &&
              !invoice.inSelectedReleasePeriod)
            const _Notice(
              icon: Icons.info_outline_rounded,
              color: _primary,
              message:
              'This invoice qualified outside the '
                  'selected incentive release period.',
            ),

          if (_showNeedsReview &&
              invoice.needsReview &&
              invoice.notes != null)
            _Notice(
              icon: Icons.info_outline_rounded,
              color: _orange,
              message: invoice.notes!,
            ),
        ],
      ),
    );
  }
}


// ── Reusable Widgets ──────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),

        boxShadow: const [
          BoxShadow(
            color: Color(0x07102143),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,

                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),

          const SizedBox(height: 14),

          ...children,
        ],
      ),
    );
  }
}


class _AmountBanner extends StatelessWidget {
  const _AmountBanner({
    required this.title,
    required this.amount,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  final String title;
  final String amount;
  final String subtitle;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 9),

                Text(
                  amount,

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  subtitle,

                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.15),
              borderRadius: BorderRadius.circular(15),
            ),

            child: Icon(
              icon,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}


class _IncentiveTile extends StatelessWidget {
  const _IncentiveTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(11),

          decoration: BoxDecoration(
            color: color.withOpacity(.10),
            borderRadius: BorderRadius.circular(13),
          ),

          child: Icon(
            icon,
            color: color,
            size: 23,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                title,

                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                subtitle,

                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 6),

        Text(
          value,

          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}


class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.value,
    this.color = _ink,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Expanded(
            flex: 3,

            child: Text(
              label,

              style: TextStyle(
                color: emphasized ? _ink : _muted,
                fontSize: 12,

                fontWeight: emphasized
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            flex: 2,

            child: Text(
              value,
              textAlign: TextAlign.end,

              style: TextStyle(
                color: color,
                fontSize: emphasized ? 14 : 12,

                fontWeight: emphasized
                    ? FontWeight.w800
                    : FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),

      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        label,

        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}


class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.color,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: color.withOpacity(.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(.13),
        ),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            icon,
            color: color,
            size: 19,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              message,

              style: TextStyle(
                color: color,
                fontSize: 11.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),

      child: Column(
        children: [
          const Icon(
            Icons.inbox_outlined,
            color: _muted,
            size: 42,
          ),

          const SizedBox(height: 12),

          Text(
            message,
            textAlign: TextAlign.center,

            style: const TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}


// ── Formatting Helpers ────────────────────────────────

class _Money {
  _Money(String currency)
      : _formatter = NumberFormat.currency(
    locale: 'en_IN',
    name: currency,
    symbol: currency == 'INR' ? '₹' : '$currency ',
    decimalDigits: 2,
  );

  final NumberFormat _formatter;

  String format(num? value) {
    if (value == null) return '—';

    return _formatter.format(value);
  }
}


String _percent(num? value) {
  if (value == null) return '—';

  return '${value.toStringAsFixed(2)}%';
}


String _formatDate(DateTime value) {
  return DateFormat('dd MMM yyyy').format(value);
}


String _date(String? value) {
  if (value == null || value.isEmpty) return '—';

  final parsed = DateTime.tryParse(value);

  return parsed == null ? value : _formatDate(parsed);
}


String _monthLabel(String value) {
  final parsed = DateTime.tryParse('$value-01');

  return parsed == null
      ? value
      : DateFormat('MMMM yyyy').format(parsed);
}


Color _statusColor(String status) {
  switch (status) {
    case 'eligible':
      return _green;

    case 'pending':
      return _orange;

    case 'expired':
      return _red;

    case 'needs_review':
      return _orange;

    default:
      return _muted;
  }
}


String _statusLabel(String status) {
  switch (status) {
    case 'eligible':
      return 'Eligible';

    case 'pending':
      return 'Pending';

    case 'expired':
      return 'Expired';

    case 'needs_review':
      return 'Needs Review';

    default:
      return status;
  }
}


String _unavailableMessage(String? reason) {
  switch (reason) {
    case 'missing_target':
      return 'Monthly sales target is not configured.';

    case 'missing_slab':
      return 'Commission slab is unavailable for the '
          'achieved target percentage.';

    default:
      return 'Monthly incentive configuration is unavailable.';
  }
}