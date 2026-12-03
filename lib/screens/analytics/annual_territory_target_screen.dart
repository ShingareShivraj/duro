import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

import 'annual_territory_target_viewmodel.dart';

// ── Design tokens (shared with the rest of the app) ──────────────────────
const _primary = Color(0xFF1769E0);
const _deepBlue = Color(0xFF0C3F9F);
const _teal = Color(0xFF22D3C4);
const _green = Color(0xFF079669);
const _red = Color(0xFFDC4C4C);
const _orange = Color(0xFFF59E0B);
const _purple = Color(0xFF7257E8);
const _ink = Color(0xFF14213D);
const _muted = Color(0xFF667085);
const _border = Color(0xFFE5EAF2);
const _background = Color(0xFFF4F7FC);

// ── Screen ───────────────────────────────────────────────────────────────
class AnnualTerritoryTargetScreen extends StatelessWidget {
  const AnnualTerritoryTargetScreen({super.key, this.initialSalesPerson});

  final String? initialSalesPerson;

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<AnnualTerritoryTargetViewModel>.reactive(
      viewModelBuilder: () =>
          AnnualTerritoryTargetViewModel(initialSalesPerson),
      onViewModelReady: (model) => model.load(),
      builder: (context, model, _) => Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: _primary,
          surfaceTintColor: Colors.transparent,
          leading: Navigator.canPop(context)
              ? IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.maybePop(context),
            icon:
            const Icon(Icons.arrow_back_rounded, color: Colors.white),
          )
              : null,
          titleSpacing: Navigator.canPop(context) ? 0 : 16,
          title: const Text(
            'Annual Territory Targets',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -.2,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: model.isBusy ? null : model.load,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
          ],
        ),
        body: SafeArea(top: false, child: _body(context, model)),
      ),
    );
  }

  Widget _body(BuildContext context, AnnualTerritoryTargetViewModel model) {
    final data = model.data;

    if (data == null && model.isBusy) return const _LoadingState();

    if (data == null) {
      return _ErrorState(
        message:
        model.errorMessage ?? 'Annual territory targets are unavailable.',
        onRetry: model.load,
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          color: _primary,
          onRefresh: model.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
            children: [
              _FilterBar(model: model),
              if (model.errorMessage != null) ...[
                const SizedBox(height: 10),
                _InlineError(
                  message: model.errorMessage!,
                  onRetry: model.load,
                ),
              ],
              const SizedBox(height: 11),
              if (data.configured) ...[
                _OverallSummaryCard(
                  summary: data.summary,
                  asOfDate: data.asOfDate,
                ),
                const SizedBox(height: 11),
                _TerritoriesCard(
                  territories: data.territories,
                  fiscalYear: data.years[data.fiscalYear] ?? data.fiscalYear,
                ),
              ] else
                const _NotConfiguredCard(),
            ],
          ),
        ),
        if (model.isBusy && data != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: _background.withOpacity(.56),
                alignment: Alignment.center,
                child: const _LoadingPill(),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Filter bar (fiscal year + salesperson) ───────────────────────────────
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.model});
  final AnnualTerritoryTargetViewModel model;

  @override
  Widget build(BuildContext context) {
    final data = model.data!;
    final fiscalYear = model.fiscalYear ?? data.fiscalYear;
    final salesPerson = model.salesPerson ?? data.selectedPerson;

    final yearOptions = <String, String>{
      ...data.years,
      if (!data.years.containsKey(fiscalYear)) fiscalYear: fiscalYear,
    };
    final personOptions = <String, String>{
      ...data.people,
      if (!data.people.containsKey(salesPerson)) salesPerson: salesPerson,
    };

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B102A56),
            blurRadius: 13,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _PickerTile(
            icon: Icons.event_available_rounded,
            label: 'Fiscal year',
            value: fiscalYear,
            options: yearOptions,
            onChanged: model.isBusy
                ? null
                : (value) {
              if (value == null || value == fiscalYear) return;
              model.fiscalYear = value;
              model.load();
            },
          ),
          if (data.isManager && data.people.isNotEmpty) ...[
            const SizedBox(height: 8),
            _PickerTile(
              icon: Icons.manage_accounts_rounded,
              label: 'Salesperson',
              value: salesPerson,
              options: personOptions,
              onChanged: model.isBusy
                  ? null
                  : (value) {
                if (value == null || value == salesPerson) return;
                model.salesPerson = value;
                model.load();
              },
            ),
          ] else ...[
            const SizedBox(height: 8),
            _StaticPersonTile(name: data.selectedPerson),
          ],
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _primary, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: value,
                  isDense: true,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(12),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: enabled ? _primary : const Color(0xFFBBC3CF),
                  ),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  items: options.entries
                      .map(
                        (entry) => DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(
                        entry.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                      .toList(),
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StaticPersonTile extends StatelessWidget {
  const _StaticPersonTile({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.person_rounded, color: _primary, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Salesperson',
                style: TextStyle(
                  color: _muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Overall summary card (navy hero) ─────────────────────────────────────
class _OverallSummaryCard extends StatelessWidget {
  const _OverallSummaryCard({required this.summary, required this.asOfDate});

  final TerritoryCounts summary;
  final String asOfDate;

  @override
  Widget build(BuildContext context) {
    final progress = summary.progress;
    final hasTarget = summary.target > 0;
    final progressText =
    hasTarget ? '${(progress * 100).toStringAsFixed(0)}%' : '—';
    final targetText =
    hasTarget ? 'of ${_fmt(summary.target)} target' : 'No target set';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14213D), Color(0xFF1E3A6F)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3314213D),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.track_changes_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Overall progress',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.name} • As of $asOfDate',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(.7),
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                progressText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  targetText,
                  style: TextStyle(
                    color: Colors.white.withOpacity(.7),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withOpacity(.15),
              valueColor: const AlwaysStoppedAnimation(_teal),
            ),
          ),
          const SizedBox(height: 16),
          _MetricsRow(
            target: summary.target,
            total: summary.total,
            active: summary.active,
            inactive: summary.inactive,
            remaining: summary.remaining,
            onDark: true,
          ),
        ],
      ),
    );
  }
}

// ── Shared 5-column metric row ──────────────────────────────────────────
class _MetricsRow extends StatelessWidget {
  const _MetricsRow({
    required this.target,
    required this.total,
    required this.active,
    required this.inactive,
    required this.remaining,
    this.onDark = false,
  });

  final int target;
  final int total;
  final int active;
  final int inactive;
  final int remaining;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final valueSize = onDark ? 14.0 : 11.0;
    final labelSize = onDark ? 8.5 : 7.5;
    final labelColor = onDark ? Colors.white.withOpacity(.6) : _muted;
    final neutral = onDark ? Colors.white : _ink;
    final activeColor = onDark ? const Color(0xFF6EE7B7) : _green;
    final inactiveColor = onDark ? const Color(0xFFFCA5A5) : _red;
    final remainingColor = onDark ? const Color(0xFFFCD34D) : _orange;

    return Row(
      children: [
        Expanded(
          child: _MiniStat(
            label: 'Target',
            value: _fmt(target),
            valueColor: neutral,
            labelColor: labelColor,
            valueSize: valueSize,
            labelSize: labelSize,
          ),
        ),
        Expanded(
          child: _MiniStat(
            label: 'Total',
            value: _fmt(total),
            valueColor: neutral,
            labelColor: labelColor,
            valueSize: valueSize,
            labelSize: labelSize,
          ),
        ),
        Expanded(
          child: _MiniStat(
            label: 'Active',
            value: _fmt(active),
            valueColor: activeColor,
            labelColor: labelColor,
            valueSize: valueSize,
            labelSize: labelSize,
          ),
        ),
        Expanded(
          child: _MiniStat(
            label: 'Inactive',
            value: _fmt(inactive),
            valueColor: inactiveColor,
            labelColor: labelColor,
            valueSize: valueSize,
            labelSize: labelSize,
          ),
        ),
        Expanded(
          child: _MiniStat(
            label: 'Remaining',
            value: _fmt(remaining),
            valueColor: remainingColor,
            labelColor: labelColor,
            valueSize: valueSize,
            labelSize: labelSize,
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
    required this.valueSize,
    required this.labelSize,
  });

  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;
  final double valueSize;
  final double labelSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: valueColor,
              fontSize: valueSize,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: labelColor,
            fontSize: labelSize,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ── Territory breakdown card ────────────────────────────────────────────
class _TerritoriesCard extends StatelessWidget {
  const _TerritoriesCard({required this.territories, required this.fiscalYear});

  final List<TerritoryCounts> territories;
  final String fiscalYear;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      title: 'Territory breakdown',
      subtitle:
      '${territories.length} ${territories.length == 1 ? 'territory' : 'territories'} • $fiscalYear',
      icon: Icons.map_rounded,
      child: territories.isEmpty
          ? Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFD),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          children: [
            Icon(Icons.map_outlined,
                color: Color(0xFF98A2B3), size: 30),
            SizedBox(height: 8),
            Text(
              'No territories assigned',
              style: TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Territories will appear here once assigned.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 10),
            ),
          ],
        ),
      )
          : Column(
        children: [
          for (int i = 0; i < territories.length; i++) ...[
            _TerritoryRow(entry: territories[i]),
            if (i != territories.length - 1)
              const Divider(height: 1, color: Color(0xFFEEF1F5)),
          ],
        ],
      ),
    );
  }
}

class _TerritoryRow extends StatelessWidget {
  const _TerritoryRow({required this.entry});
  final TerritoryCounts entry;

  @override
  Widget build(BuildContext context) {
    final progress = entry.progress;
    final color = _progressColor(progress);
    final pct = (progress * 100).toStringAsFixed(0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.location_on_rounded, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$pct%',
                      style: TextStyle(
                        color: color,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: const Color(0xFFE7ECF4),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                const SizedBox(height: 8),
                _MetricsRow(
                  target: entry.target,
                  total: entry.total,
                  active: entry.active,
                  inactive: entry.inactive,
                  remaining: entry.remaining,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Not configured state ────────────────────────────────────────────────
class _NotConfiguredCard extends StatelessWidget {
  const _NotConfiguredCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A102A56),
            blurRadius: 13,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.track_changes_rounded,
                color: _primary, size: 30),
          ),
          const SizedBox(height: 16),
          const Text(
            'No targets assigned',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'No territory targets have been configured for this fiscal year. '
                'Ask your manager to assign targets to view performance here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }
}

// ── Shared card shell ───────────────────────────────────────────────────
class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A102A56),
            blurRadius: 13,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _primary, size: 18),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 9,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// ── Inline error ────────────────────────────────────────────────────────
class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFECEC),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: _red, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF9F1C1C), fontSize: 10),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Retry',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Loading / error states ──────────────────────────────────────────────
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: const [
        _Skeleton(height: 120),
        SizedBox(height: 11),
        _Skeleton(height: 240),
        SizedBox(height: 11),
        _Skeleton(height: 360),
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE8ECF2)),
      ),
    );
  }
}

class _LoadingPill extends StatelessWidget {
  const _LoadingPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x2214213D), blurRadius: 15),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 9),
          Text(
            'Updating insights…',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                color: Color(0xFF98A2B3), size: 42),
            const SizedBox(height: 12),
            const Text(
              'Unable to load targets',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helpers ─────────────────────────────────────────────────────────────
Color _progressColor(double progress) {
  if (progress >= 0.75) return _green;
  if (progress >= 0.4) return _orange;
  return _red;
}

String _fmt(int value) {
  final abs = value.abs();
  final sign = value < 0 ? '-' : '';
  if (abs >= 10000000) return '$sign${_trim(abs / 10000000)}Cr';
  if (abs >= 100000) return '$sign${_trim(abs / 100000)}L';
  if (abs >= 1000) return '$sign${_trim(abs / 1000)}K';
  return '$sign$abs';
}

String _trim(double value) {
  final fixed = value.toStringAsFixed(1);
  return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
}