import 'package:stacked/stacked.dart';

import '../../services/home_services.dart';

class AnnualTerritoryTargetViewModel extends BaseViewModel {
  AnnualTerritoryTargetViewModel(this.salesPerson);

  final HomeServices _service = HomeServices();
  String? salesPerson;
  String? fiscalYear;
  AnnualTerritoryTarget? data;
  String? errorMessage;  int _request = 0;
  bool _disposed = false;

  Future<void> load() async {
    final request = ++_request;
    errorMessage = null;
    setBusy(true);
    try {
      final response = await _service.annualTerritoryTarget(
        fiscalYear: fiscalYear,
        salesPerson: salesPerson,
        showError: false,
      );
      if (_disposed || request != _request) return;
      if (response == null) throw const FormatException();
      data = AnnualTerritoryTarget(response);
    } catch (_) {
      if (_disposed || request != _request) return;
      errorMessage = 'Unable to load annual territory targets.';
    } finally {
      if (!_disposed && request == _request) setBusy(false);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class AnnualTerritoryTarget {
  AnnualTerritoryTarget(Map<String, dynamic> json)
      : fiscalYear = json['fiscal_year'] as String,
        asOfDate = json['as_of_date'] as String,
        configured = json['configured'] == true,
        isManager = json['is_sales_manager'] == true,
        selectedPerson = (json['sales_person'] as Map)['name'] as String,
        people = {
          for (final person in (json['sales_persons'] as List))
            person['name'] as String:
                (person['employee_name'] ?? person['name']) as String,
        },
        years = {
          for (final year in (json['fiscal_years'] as List? ?? []))
            year['name'] as String: year['label'] as String,
        },
        summary = TerritoryCounts('All assigned territories', json['summary'] as Map),
        territories = [
          for (final row in (json['territories'] as List))
            TerritoryCounts(row['territory'] as String, row as Map),
        ];

  final String fiscalYear, asOfDate, selectedPerson;
  final bool configured, isManager;
  final Map<String, String> people, years;
  final TerritoryCounts summary;
  final List<TerritoryCounts> territories;
}

class TerritoryCounts {
  TerritoryCounts(this.name, Map values)
      : target = (values['target'] as num).toInt(),
        total = (values['total_customers'] as num).toInt(),
        active = (values['active_customers'] as num).toInt(),
        inactive = (values['inactive_customers'] as num).toInt(),
        remaining = (values['remaining'] as num).toInt();

  final String name;
  final int target, total, active, inactive, remaining;
  double get progress =>
      target > 0 ? ((target - remaining) / target).clamp(0.0, 1.0).toDouble() : 0;
}
