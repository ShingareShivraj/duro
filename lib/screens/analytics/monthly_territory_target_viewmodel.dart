
import 'package:stacked/stacked.dart';

import '../../../model/analytics_filter.dart';
import '../../../services/analytics_service.dart';
import '../../model/monthly_territory_target.dart';

class MonthlyTerritoryTargetViewModel extends BaseViewModel {
  final AnalyticsService _analyticsService;

  AnalyticsFilter _filter;

  MonthlyTerritoryTargetViewModel({
    required AnalyticsFilter initialFilter,
    AnalyticsService? analyticsService,
  })  : _filter = initialFilter,
        _analyticsService = analyticsService ?? AnalyticsService();

  AnalyticsFilter get filter => _filter;

  MonthlyTerritoryTarget? _data;
  MonthlyTerritoryTarget? get data => _data;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get hasData => _data != null;

  Future<void> initialise() async {
    await loadData();
  }

  Future<void> loadData({
    bool forceRefresh = false,
  }) async {
    _errorMessage = null;

    setBusy(true);

    try {
      final result = await _analyticsService.loadMonthlyTerritoryTarget(
        filter: _filter,
        forceRefresh: forceRefresh,
        showError: false,
      );

      _data = result;

      if (result.isSalesManager &&
          (_filter.salesPerson == null ||
              _filter.salesPerson!.trim().isEmpty)) {
        final selectedName = result.salesPerson?.name.trim();

        if (selectedName != null && selectedName.isNotEmpty) {
          _filter = _filter.withSalesPerson(selectedName);
        }
      }
    } on AnalyticsServiceException catch (error) {
      _data = null;
      _errorMessage = error.message;
    } catch (error) {
      _data = null;
      _errorMessage = 'Unable to load monthly territory targets.';
    } finally {
      setBusy(false);
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await loadData(forceRefresh: true);
  }

  Future<void> selectSalesPerson(String salesPerson) async {
    final selectedSalesPerson = salesPerson.trim();

    if (selectedSalesPerson.isEmpty ||
        selectedSalesPerson == _filter.salesPerson) {
      return;
    }

    _filter = _filter.withSalesPerson(selectedSalesPerson);
    notifyListeners();

    await loadData();
  }

  Future<void> selectMonth(DateTime month) async {
    final selectedMonth = DateTime(month.year, month.month, 1);

    if (selectedMonth.year == _filter.monthStart.year &&
        selectedMonth.month == _filter.monthStart.month) {
      return;
    }

    _filter = _filter.withMonth(selectedMonth);
    notifyListeners();

    await loadData();
  }

  Future<void> previousMonth() async {
    final current = _filter.monthStart;

    await selectMonth(
      DateTime(current.year, current.month - 1, 1),
    );
  }

  Future<void> nextMonth() async {
    final current = _filter.monthStart;

    await selectMonth(
      DateTime(current.year, current.month + 1, 1),
    );
  }

  Future<void> resetToCurrentMonth() async {
    final now = DateTime.now();

    await selectMonth(DateTime(now.year, now.month, 1));
  }
}
