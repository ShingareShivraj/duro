
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:stacked/stacked.dart';

import '../../../model/analytics_filter.dart';
import '../../model/monthly_territory_target.dart';
import 'monthly_territory_target_viewmodel.dart';

const Color _primary = Color(0xFF14213D);
const Color _accent = Color(0xFF08968A);
const Color _pageBackground = Color(0xFFF4F7FB);
const Color _textSecondary = Color(0xFF667085);
const Color _border = Color(0xFFE6EAF0);
const Color _success = Color(0xFF159B68);
const Color _warning = Color(0xFFE99A24);
const Color _danger = Color(0xFFE05252);

class MonthlyTerritoryTargetScreen extends StatelessWidget {
  final AnalyticsFilter initialFilter;

  const MonthlyTerritoryTargetScreen({
    super.key,
    required this.initialFilter,
  });

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<MonthlyTerritoryTargetViewModel>.reactive(
      viewModelBuilder: () => MonthlyTerritoryTargetViewModel(
        initialFilter: initialFilter,
      ),
      onViewModelReady: (model) => model.initialise(),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: _pageBackground,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: _primary,
            title: const Text(
              'Territory Targets',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _primary,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: model.isBusy ? null : model.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: RefreshIndicator(
            color: _accent,
            onRefresh: model.refresh,
            child: _buildBody(context, model),
          ),
        );
      },
    );
  }

  Widget _buildBody(
      BuildContext context,
      MonthlyTerritoryTargetViewModel model,
      ) {
    if (model.isBusy && !model.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: _accent),
      );
    }

    if (model.errorMessage != null && !model.hasData) {
      return _ErrorState(
        message: model.errorMessage!,
        onRetry: model.refresh,
      );
    }

    final data = model.data;

    if (data == null) {
      return _ErrorState(
        message: 'No monthly territory target data is available.',
        onRetry: model.refresh,
      );
    }

    return Stack(
      children: [
        ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            _buildMonthSelector(model),
            const SizedBox(height: 12),

            if (data.isSalesManager) ...[
              _buildSalesPersonSelector(data, model),
              const SizedBox(height: 16),
            ] else
              const SizedBox(height: 4),

            if (!data.configured)
              const _NotConfiguredState()
            else ...[
              _buildEmployeeCard(data),
              const SizedBox(height: 16),
              _buildOverallSummary(data),
              const SizedBox(height: 20),
              _buildTerritoryHeader(data),
              const SizedBox(height: 10),

              if (data.territories.isEmpty)
                const _EmptyTerritoryState()
              else
                ...data.territories.map(
                      (territory) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TerritoryCard(item: territory),
                  ),
                ),
            ],
          ],
        ),

        if (model.isBusy && model.hasData)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              minHeight: 2,
              color: _accent,
              backgroundColor: Colors.transparent,
            ),
          ),
      ],
    );
  }

  Widget _buildMonthSelector(
      MonthlyTerritoryTargetViewModel model,
      ) {
    final month = model.filter.monthStart;
    final monthLabel = DateFormat('MMMM yyyy').format(month);
    final isCurrentMonth =
        month.year == DateTime.now().year &&
            month.month == DateTime.now().month;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          _MonthArrowButton(
            icon: Icons.chevron_left_rounded,
            onTap: model.isBusy ? null : model.previousMonth,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  monthLabel,
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (!isCurrentMonth)
                  GestureDetector(
                    onTap: model.isBusy
                        ? null
                        : model.resetToCurrentMonth,
                    child: const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Text(
                        'Back to current month',
                        style: TextStyle(
                          color: _accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Text(
                      'Current month',
                      style: TextStyle(
                        color: _textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _MonthArrowButton(
            icon: Icons.chevron_right_rounded,
            onTap: model.isBusy ? null : model.nextMonth,
          ),
        ],
      ),
    );
  }


  Widget _buildSalesPersonSelector(
      MonthlyTerritoryTarget data,
      MonthlyTerritoryTargetViewModel model,
      ) {
    final salesPersons = data.salesPersons;

    if (salesPersons.isEmpty) {
      return const SizedBox.shrink();
    }

    final filterSelection = model.filter.salesPerson;
    final responseSelection = data.salesPerson?.name;

    final String? selectedSalesPerson =
    salesPersons.any((person) => person.name == filterSelection)
        ? filterSelection
        : salesPersons.any(
          (person) => person.name == responseSelection,
    )
        ? responseSelection
        : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F7F4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.groups_rounded,
                  color: _accent,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'View Sales Person',
                      style: TextStyle(
                        color: _primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Select an employee to view their performance',
                      style: TextStyle(
                        color: _textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          DropdownButtonFormField<String>(
            value: selectedSalesPerson,
            isExpanded: true,
            menuMaxHeight: 360,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _primary,
            ),
            decoration: InputDecoration(
              hintText: 'Select Sales Person',
              hintStyle: const TextStyle(
                color: _textSecondary,
                fontSize: 13,
              ),
              prefixIcon: const Icon(
                Icons.person_search_rounded,
                color: _accent,
                size: 21,
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: _accent,
                  width: 1.5,
                ),
              ),
            ),
            items: salesPersons.map((person) {
              final employeeName = person.employeeName.trim();

              return DropdownMenuItem<String>(
                value: person.name,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: const Color(0xFFE5F7F4),
                      child: Text(
                        (employeeName.isNotEmpty
                            ? employeeName
                            : person.name)
                            .substring(0, 1)
                            .toUpperCase(),
                        style: const TextStyle(
                          color: _accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            employeeName.isNotEmpty
                                ? employeeName
                                : person.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _primary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (employeeName.isNotEmpty)
                            Text(
                              person.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _textSecondary,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: model.isBusy
                ? null
                : (value) {
              if (value != null) {
                model.selectSalesPerson(value);
              }
            },
          ),
        ],
      ),
    );
  }


  Widget _buildEmployeeCard(MonthlyTerritoryTarget data) {
    final employeeName =
        data.salesPerson?.employeeName.trim() ?? '';

    final employeeCode =
        data.salesPerson?.employee ?? '';

    final salesPersonName =
        data.salesPerson?.name ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  employeeName.isNotEmpty
                      ? employeeName
                      : employeeCode.isNotEmpty
                      ? employeeCode
                      : 'Salesperson',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (employeeCode.isNotEmpty &&
                    employeeName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      employeeCode,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.72),
                        fontSize: 11,
                      ),
                    ),
                  ),
                if (salesPersonName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'Sales Person: $salesPersonName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.78),
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_rounded,
            color: Color(0xFF70D8C7),
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _buildOverallSummary(MonthlyTerritoryTarget data) {
    final summary = data.summary;
    final percentage = _safePercentage(
      summary.achievementPercent,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Overall Achievement',
                  style: TextStyle(
                    color: _primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _percentageColor(percentage)
                      .withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: _percentageColor(percentage),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _SummaryAmount(
                  label: 'Total Target',
                  value: _formatNumber(summary.totalTarget),
                  color: _primary,
                ),
              ),
              Expanded(
                child: _SummaryAmount(
                  label: 'Achieved',
                  value: _formatNumber(summary.totalAchieved),
                  color: _success,
                ),
              ),
              Expanded(
                child: _SummaryAmount(
                  label: 'Remaining',
                  value: _formatNumber(summary.totalRemaining),
                  color: _warning,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 9,
              backgroundColor: const Color(0xFFE9EDF2),
              valueColor: AlwaysStoppedAnimation<Color>(
                _percentageColor(percentage),
              ),
            ),
          ),

          const SizedBox(height: 9),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Target progress',
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                percentage >= 100
                    ? 'Target completed'
                    : '${(100 - percentage).toStringAsFixed(1)}% to go',
                style: const TextStyle(
                  color: _primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTerritoryHeader(MonthlyTerritoryTarget data) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Territory-wise Performance',
            style: TextStyle(
              color: _primary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '${data.territories.length} territories',
          style: const TextStyle(
            color: _textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TerritoryCard extends StatelessWidget {
  final TerritoryTargetItem item;

  const _TerritoryCard({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = _safePercentage(item.achievementPercent);
    final progressColor = _percentageColor(percentage);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F7F4),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: _accent,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.territory,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: progressColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _SmallMetric(
                  label: 'Target',
                  value: _formatNumber(item.target),
                  color: _primary,
                ),
              ),
              Expanded(
                child: _SmallMetric(
                  label: 'Achieved',
                  value: _formatNumber(item.achieved),
                  color: _success,
                ),
              ),
              Expanded(
                child: _SmallMetric(
                  label: 'Remaining',
                  value: _formatNumber(item.remaining),
                  color: _warning,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 7,
              backgroundColor: const Color(0xFFE9EDF2),
              valueColor: AlwaysStoppedAnimation<Color>(
                progressColor,
              ),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            percentage >= 100
                ? 'Target achieved'
                : '${_formatNumber(item.remaining)} remaining to reach target',
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryAmount extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryAmount({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _SmallMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SmallMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _textSecondary,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _MonthArrowButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      splashRadius: 20,
      icon: Icon(
        icon,
        color: onTap == null ? Colors.grey : _primary,
        size: 25,
      ),
    );
  }
}

class _NotConfiguredState extends StatelessWidget {
  const _NotConfiguredState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 32,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            height: 68,
            width: 68,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF4E5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_late_outlined,
              color: _warning,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Monthly Target Not Configured',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _primary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'A Monthly Territory Targets template has not '
                'been assigned to your Sales Person record. '
                'Please contact your administrator.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTerritoryState extends StatelessWidget {
  const _EmptyTerritoryState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.map_outlined,
            size: 34,
            color: _textSecondary,
          ),
          SizedBox(height: 10),
          Text(
            'No territories configured for this month.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 100),
        const Icon(
          Icons.cloud_off_rounded,
          size: 48,
          color: _textSecondary,
        ),
        const SizedBox(height: 16),
        const Text(
          'Unable to load targets',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _primary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

double _safePercentage(num value) {
  if (!value.isFinite) return 0;
  return value.clamp(0, 100).toDouble();
}

Color _percentageColor(double percentage) {
  if (percentage >= 100) return _success;
  if (percentage >= 60) return _accent;
  if (percentage >= 30) return _warning;
  return _danger;
}

String _formatNumber(num value) {
  return NumberFormat('#,##0.##').format(value);
}
