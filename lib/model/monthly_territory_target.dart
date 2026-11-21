
class MonthlyTerritoryTarget {
  final bool configured;
  final bool isSalesManager;

  final LoggedInSalesUser loggedInUser;
  final TargetSalesPerson salesPerson;

  final List<TargetSalesPersonOption> salesPersons;

  final TargetPeriod period;
  final TargetTemplate? targetTemplate;
  final TerritoryTargetSummary summary;
  final List<TerritoryTargetItem> territories;

  const MonthlyTerritoryTarget({
    required this.configured,
    this.isSalesManager = false,
    required this.loggedInUser,
    required this.salesPerson,
    this.salesPersons = const [],
    required this.period,
    this.targetTemplate,
    required this.summary,
    required this.territories,
  });


  factory MonthlyTerritoryTarget.fromJson(Map<String, dynamic> json) {
    return MonthlyTerritoryTarget(
      configured: json['configured'] == true,

      isSalesManager: json['is_sales_manager'] == true,

      loggedInUser: LoggedInSalesUser.fromJson(
        _map(json['logged_in_user']),
      ),

      salesPerson: TargetSalesPerson.fromJson(
        _map(json['sales_person']),
      ),

      salesPersons: (json['sales_persons'] as List? ?? [])
          .map(
            (item) => TargetSalesPersonOption.fromJson(
          _map(item),
        ),
      )
          .toList(),

      period: TargetPeriod.fromJson(
        _map(json['period']),
      ),

      targetTemplate: json['target_template'] == null
          ? null
          : TargetTemplate.fromJson(
        _map(json['target_template']),
      ),

      summary: TerritoryTargetSummary.fromJson(
        _map(json['summary']),
      ),

      territories: (json['territories'] as List? ?? [])
          .map(
            (item) => TerritoryTargetItem.fromJson(
          _map(item),
        ),
      )
          .toList(),
    );
  }

}

class LoggedInSalesUser {
  final String user;
  final String employee;
  final String employeeName;

  const LoggedInSalesUser({
    required this.user,
    required this.employee,
    required this.employeeName,
  });

  factory LoggedInSalesUser.fromJson(Map<String, dynamic> json) {
    return LoggedInSalesUser(
      user: json['user']?.toString() ?? '',
      employee: json['employee']?.toString() ?? '',
      employeeName: json['employee_name']?.toString() ?? '',
    );
  }
}


class TargetSalesPersonOption {
  final String name;
  final String employee;
  final String employeeName;

  const TargetSalesPersonOption({
    required this.name,
    required this.employee,
    required this.employeeName,
  });

  factory TargetSalesPersonOption.fromJson(
      Map<String, dynamic> json,
      ) {
    return TargetSalesPersonOption(
      name: json['name']?.toString() ?? '',
      employee: json['employee']?.toString() ?? '',
      employeeName: json['employee_name']?.toString() ?? '',
    );
  }
}

class TargetSalesPerson {
  final String name;
  final String employee;
  final String employeeName;

  const TargetSalesPerson({
    required this.name,
    required this.employee,
    required this.employeeName,
  });

  factory TargetSalesPerson.fromJson(Map<String, dynamic> json) {
    return TargetSalesPerson(
      name: json['name']?.toString() ?? '',
      employee: json['employee']?.toString() ?? '',
      employeeName: json['employee_name']?.toString() ?? '',
    );
  }
}

class TargetPeriod {
  final String fromDate;
  final String toDate;
  final String month;
  final String monthValue;
  final String monthName;
  final String fiscalYear;

  const TargetPeriod({
    required this.fromDate,
    required this.toDate,
    required this.month,
    required this.monthValue,
    required this.monthName,
    required this.fiscalYear,
  });

  factory TargetPeriod.fromJson(Map<String, dynamic> json) {
    return TargetPeriod(
      fromDate: json['from_date']?.toString() ?? '',
      toDate: json['to_date']?.toString() ?? '',
      month: json['month']?.toString() ?? '',
      monthValue: json['month_value']?.toString() ?? '',
      monthName: json['month_name']?.toString() ?? '',
      fiscalYear: json['fiscal_year']?.toString() ?? '',
    );
  }
}

class TargetTemplate {
  final String name;
  final String fiscalYear;

  const TargetTemplate({
    required this.name,
    required this.fiscalYear,
  });

  factory TargetTemplate.fromJson(Map<String, dynamic> json) {
    return TargetTemplate(
      name: json['name']?.toString() ?? '',
      fiscalYear: json['fiscal_year']?.toString() ?? '',
    );
  }
}

class TerritoryTargetSummary {
  final double totalTarget;
  final int totalAchieved;
  final double totalRemaining;
  final double achievementPercent;
  final bool targetAchieved;

  const TerritoryTargetSummary({
    required this.totalTarget,
    required this.totalAchieved,
    required this.totalRemaining,
    required this.achievementPercent,
    required this.targetAchieved,
  });

  factory TerritoryTargetSummary.fromJson(Map<String, dynamic> json) {
    return TerritoryTargetSummary(
      totalTarget: _double(json['total_target']),
      totalAchieved: _int(json['total_achieved']),
      totalRemaining: _double(json['total_remaining']),
      achievementPercent: _double(json['achievement_percent']),
      targetAchieved: json['target_achieved'] == true,
    );
  }
}

class TerritoryTargetItem {
  final String territory;
  final double target;
  final int achieved;
  final double remaining;
  final double achievementPercent;
  final bool targetAchieved;

  const TerritoryTargetItem({
    required this.territory,
    required this.target,
    required this.achieved,
    required this.remaining,
    required this.achievementPercent,
    required this.targetAchieved,
  });

  factory TerritoryTargetItem.fromJson(Map<String, dynamic> json) {
    return TerritoryTargetItem(
      territory: json['territory']?.toString() ?? '',
      target: _double(json['target']),
      achieved: _int(json['achieved']),
      remaining: _double(json['remaining']),
      achievementPercent: _double(json['achievement_percent']),
      targetAchieved: json['target_achieved'] == true,
    );
  }
}

Map<String, dynamic> _map(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map(
          (key, value) => MapEntry(key.toString(), value),
    );
  }
  return {};
}

double _double(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}

int _int(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
