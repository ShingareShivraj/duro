import 'package:stacked/stacked.dart';

import '../../../model/sales_incentive_settlement.dart';
import '../../../services/analytics_service.dart';

class SalesIncentiveSettlementViewModel extends BaseViewModel {
  SalesIncentiveSettlementViewModel({
    required DateTime initialMonth,
    AnalyticsService? service,
  }) : _service = service ?? AnalyticsService() {
    _selectedMonth = _initialMonth(initialMonth);

    _fromDate = _selectedMonth;
    _toDate = _monthEnd(_selectedMonth);
    _receiptCutoffDate = _today;
  }

  final AnalyticsService _service;

  late DateTime _selectedMonth;
  late DateTime _fromDate;
  late DateTime _toDate;
  late DateTime _receiptCutoffDate;

  SalesIncentiveSettlement? _data;
  String? _errorMessage;

  int _requestId = 0;
  bool _disposed = false;

  // ── Getters ──────────────────────────────

  DateTime get selectedMonth => _selectedMonth;

  DateTime get fromDate => _fromDate;

  DateTime get toDate => _toDate;

  DateTime get receiptCutoffDate => _receiptCutoffDate;

  DateTime get today => _today;

  SalesIncentiveSettlement? get data => _data;

  String? get errorMessage => _errorMessage;

  bool get isSingleMonth =>
      _fromDate.year == _toDate.year &&
          _fromDate.month == _toDate.month;

  // ── Date helpers ─────────────────────────

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime _dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  static DateTime _initialMonth(DateTime value) {
    final current = DateTime(_today.year, _today.month);
    final requested = DateTime(value.year, value.month);

    return requested.isAfter(current)
        ? current
        : requested;
  }

  static DateTime _monthEnd(DateTime value) {
    final end = DateTime(value.year, value.month + 1, 0);

    return end.isAfter(_today) ? _today : end;
  }

  // ── Existing month selection ─────────────

  Future<void> selectMonth(DateTime value) async {
    if (_disposed) return;

    final month = _initialMonth(value);

    await selectDateRange(
      month,
      _monthEnd(month),
    );
  }

  // ── New date-range selection ─────────────

  Future<void> selectDateRange(
      DateTime from,
      DateTime to,
      ) async {
    if (_disposed) return;

    final start = _dateOnly(from);
    final end = _dateOnly(to);

    if (start.isAfter(end)) {
      _errorMessage = 'From Date cannot be after To Date.';
      notifyListeners();
      return;
    }

    if (end.isAfter(_today)) {
      _errorMessage = 'Please select dates up to today.';
      notifyListeners();
      return;
    }

    if (start == _fromDate && end == _toDate) {
      return;
    }

    _fromDate = start;
    _toDate = end;

    _selectedMonth = DateTime(
      start.year,
      start.month,
    );

    // Receipt cutoff cannot be before the selected To Date.
    if (_receiptCutoffDate.isBefore(end)) {
      _receiptCutoffDate = _today;
    }

    _data = null;

    await load();
  }

  Future<void> selectFromDate(DateTime value) async {
    final selected = _dateOnly(value);

    await selectDateRange(
      selected,
      selected.isAfter(_toDate) ? selected : _toDate,
    );
  }

  Future<void> selectToDate(DateTime value) async {
    final selected = _dateOnly(value);

    await selectDateRange(
      selected.isBefore(_fromDate) ? selected : _fromDate,
      selected,
    );
  }

  // ── Receipt cutoff selection ─────────────

  Future<void> selectReceiptCutoffDate(
      DateTime value,
      ) async {
    if (_disposed) return;

    final selected = _dateOnly(value);

    if (selected.isBefore(_toDate)) {
      _errorMessage =
      'Receipt Cutoff Date cannot be before To Date.';
      notifyListeners();
      return;
    }

    if (selected.isAfter(_today)) {
      _errorMessage =
      'Receipt Cutoff Date cannot be after today.';
      notifyListeners();
      return;
    }

    if (selected == _receiptCutoffDate) return;

    _receiptCutoffDate = selected;
    _data = null;

    await load();
  }

  // ── Reset filters ────────────────────────

  Future<void> resetFilters() async {
    if (_disposed) return;

    _selectedMonth = DateTime(
      _today.year,
      _today.month,
    );

    _fromDate = _selectedMonth;
    _toDate = _today;
    _receiptCutoffDate = _today;

    _data = null;

    await load();
  }

  // ── API loading ─────────────────────────

  Future<void> load() async {
    if (_disposed) return;

    final requestId = ++_requestId;

    final start = _fromDate;
    final end = _toDate;
    final cutoff = _receiptCutoffDate;

    _errorMessage = null;

    setBusy(true);

    try {
      final result =
      await _service.loadSalesIncentiveSettlement(
        fromDate: start,
        toDate: end,
        receiptCutoffDate: cutoff,
      );

      if (_disposed || requestId != _requestId) return;

      _data = result;
    } catch (_) {
      if (_disposed || requestId != _requestId) return;

      _errorMessage =
      'Unable to load sales incentive settlement.';
    } finally {
      if (!_disposed && requestId == _requestId) {
        setBusy(false);
      }
    }
  }

  Future<void> refresh() => load();

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    super.dispose();
  }
}