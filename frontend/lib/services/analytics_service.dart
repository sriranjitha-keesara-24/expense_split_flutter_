import 'api_service.dart';
import '../config/api_config.dart';

class AnalyticsService {
  final ApiService _apiService = ApiService();

  // Get overview stats
  Future<Map<String, dynamic>> getOverview() async {
    final response = await _apiService.get(
      '${ApiConfig.baseUrl}/analytics/overview',
    );
    if (response.success) {
      return Map<String, dynamic>.from(response.data);
    }
    throw Exception(response.message ?? 'Failed to load analytics overview');
  }

  // Get category breakdown
  Future<Map<String, dynamic>> getCategoryBreakdown({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    String url = '${ApiConfig.baseUrl}/analytics/categories';
    final params = <String>[];

    if (startDate != null) {
      params.add('startDate=${startDate.toIso8601String()}');
    }
    if (endDate != null) {
      params.add('endDate=${endDate.toIso8601String()}');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final response = await _apiService.get(url);
    if (response.success) {
      return Map<String, dynamic>.from(response.data);
    }
    throw Exception(response.message ?? 'Failed to load category breakdown');
  }

  // Get monthly trends
  Future<List<Map<String, dynamic>>> getMonthlyTrends({int months = 6}) async {
    final response = await _apiService.get(
      '${ApiConfig.baseUrl}/analytics/monthly?months=$months',
    );
    if (response.success) {
      return List<Map<String, dynamic>>.from(response.data);
    }
    throw Exception(response.message ?? 'Failed to load monthly trends');
  }

  // Get export data
  Future<Map<String, dynamic>> getExportData({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    String url = '${ApiConfig.baseUrl}/analytics/export';
    final params = <String>[];

    if (startDate != null) {
      params.add('startDate=${startDate.toIso8601String()}');
    }
    if (endDate != null) {
      params.add('endDate=${endDate.toIso8601String()}');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final response = await _apiService.get(url);
    if (response.success) {
      return Map<String, dynamic>.from(response.data);
    }
    throw Exception(response.message ?? 'Failed to load export data');
  }

  // Get CSV export
  Future<String> getExportCsv({DateTime? startDate, DateTime? endDate}) async {
    String url = '${ApiConfig.baseUrl}/analytics/export?format=csv';

    if (startDate != null) {
      url += '&startDate=${startDate.toIso8601String()}';
    }
    if (endDate != null) {
      url += '&endDate=${endDate.toIso8601String()}';
    }

    final response = await _apiService.get(url);
    if (response.success) {
      // For CSV, the data is the CSV string
      return response.data.toString();
    }
    throw Exception(response.message ?? 'Failed to export CSV');
  }

  // Get recurring expenses
  Future<List<Map<String, dynamic>>> getRecurringExpenses() async {
    final response = await _apiService.get(
      '${ApiConfig.baseUrl}/analytics/recurring',
    );
    if (response.success) {
      return List<Map<String, dynamic>>.from(response.data);
    }
    throw Exception(response.message ?? 'Failed to load recurring expenses');
  }
}
