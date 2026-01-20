import 'package:flutter/foundation.dart';
import '../services/analytics_service.dart';

class AnalyticsProvider extends ChangeNotifier {
  final AnalyticsService _analyticsService = AnalyticsService();

  bool _isLoading = false;
  String? _error;

  // Overview data
  Map<String, dynamic>? _overview;

  // Category data
  List<CategoryData> _categories = [];
  double _totalSpending = 0;

  // Trends data
  List<TrendData> _trends = [];
  String _trendType = 'monthly';

  // Individual vs Group data
  IndividualVsGroupData? _individualVsGroup;

  // Recurring expenses
  List<Map<String, dynamic>> _recurringExpenses = [];

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get overview => _overview;
  List<CategoryData> get categories => _categories;
  double get totalSpending => _totalSpending;
  List<TrendData> get trends => _trends;
  String get trendType => _trendType;
  IndividualVsGroupData? get individualVsGroup => _individualVsGroup;
  List<Map<String, dynamic>> get recurringExpenses => _recurringExpenses;

  // Computed getters
  double get totalSpent => _overview?['totalSpent']?.toDouble() ?? 0;
  double get totalOwed => _overview?['totalOwed']?.toDouble() ?? 0;
  double get totalOwing => _overview?['totalOwing']?.toDouble() ?? 0;
  double get netBalance => _overview?['netBalance']?.toDouble() ?? 0;
  int get groupCount => _overview?['groupCount'] ?? 0;
  int get expenseCount => _overview?['expenseCount'] ?? 0;
  double get thisMonthSpending =>
      _overview?['thisMonthSpending']?.toDouble() ?? 0;
  double get lastMonthSpending =>
      _overview?['lastMonthSpending']?.toDouble() ?? 0;
  double get monthlyChange => _overview?['monthlyChange']?.toDouble() ?? 0;

  Future<void> loadOverview() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _overview = await _analyticsService.getOverview();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadCategoryBreakdown({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _analyticsService.getCategoryBreakdown(
        startDate: startDate,
        endDate: endDate,
      );

      _totalSpending = (data['total'] ?? 0).toDouble();
      _categories = (data['categories'] as List)
          .map(
            (c) => CategoryData(
              category: c['category'],
              amount: (c['amount'] ?? 0).toDouble(),
              count: c['count'] ?? 0,
              percentage: double.tryParse(c['percentage'].toString()) ?? 0,
            ),
          )
          .toList();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadTrends({String type = 'monthly', int range = 6}) async {
    _isLoading = true;
    _error = null;
    _trendType = type;
    notifyListeners();

    try {
      final data = await _analyticsService.getTrends(type: type, range: range);
      _trends = data
          .map(
            (m) => TrendData(
              label: m['label'],
              spent: (m['spent'] ?? 0).toDouble(),
              count: m['count'] ?? 0,
              type: type,
            ),
          )
          .toList();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadIndividualVsGroup() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _analyticsService.getIndividualVsGroup();
      _individualVsGroup = IndividualVsGroupData.fromJson(data);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadRecurringExpenses() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _recurringExpenses = await _analyticsService.getRecurringExpenses();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await Future.wait([
        loadOverview(),
        loadCategoryBreakdown(),
        loadTrends(),
        loadIndividualVsGroup(),
      ]);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

class CategoryData {
  final String category;
  final double amount;
  final int count;
  final double percentage;

  CategoryData({
    required this.category,
    required this.amount,
    required this.count,
    required this.percentage,
  });

  String get displayName {
    switch (category) {
      case 'food':
        return 'Food & Dining';
      case 'transport':
        return 'Transport';
      case 'accommodation':
        return 'Accommodation';
      case 'entertainment':
        return 'Entertainment';
      case 'shopping':
        return 'Shopping';
      case 'utilities':
        return 'Utilities';
      case 'healthcare':
        return 'Healthcare';
      default:
        return 'Other';
    }
  }

  String get emoji {
    switch (category) {
      case 'food':
        return '🍕';
      case 'transport':
        return '🚗';
      case 'accommodation':
        return '🏨';
      case 'entertainment':
        return '🎬';
      case 'shopping':
        return '🛍️';
      case 'utilities':
        return '💡';
      case 'healthcare':
        return '🏥';
      default:
        return '📦';
    }
  }
}

class TrendData {
  final String label;
  final double spent;
  final int count;
  final String type;

  TrendData({
    required this.label,
    required this.spent,
    required this.count,
    required this.type,
  });

  String get displayLabel {
    if (type == 'yearly') return label;

    final parts = label.split('-');
    if (parts.length < 2) return label;

    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final monthIndex = int.parse(parts[1]) - 1;
    return months[monthIndex];
  }
}

class IndividualVsGroupData {
  final double individualSpent;
  final double totalGroupSpent;
  final List<GroupSpendDetail> groupBreakdown;

  IndividualVsGroupData({
    required this.individualSpent,
    required this.totalGroupSpent,
    required this.groupBreakdown,
  });

  factory IndividualVsGroupData.fromJson(Map<String, dynamic> json) {
    return IndividualVsGroupData(
      individualSpent: (json['individualSpent'] ?? 0).toDouble(),
      totalGroupSpent: (json['totalGroupSpent'] ?? 0).toDouble(),
      groupBreakdown: (json['groupBreakdown'] as List? ?? [])
          .map((g) => GroupSpendDetail.fromJson(g))
          .toList(),
    );
  }
}

class GroupSpendDetail {
  final String groupId;
  final String groupName;
  final double userShare;
  final double groupTotal;
  final double percentage;

  GroupSpendDetail({
    required this.groupId,
    required this.groupName,
    required this.userShare,
    required this.groupTotal,
    required this.percentage,
  });

  factory GroupSpendDetail.fromJson(Map<String, dynamic> json) {
    return GroupSpendDetail(
      groupId: json['groupId'],
      groupName: json['groupName'],
      userShare: (json['userShare'] ?? 0).toDouble(),
      groupTotal: (json['groupTotal'] ?? 0).toDouble(),
      percentage: double.tryParse(json['percentage'].toString()) ?? 0,
    );
  }
}
