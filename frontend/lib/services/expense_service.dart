import '../config/api_config.dart';
import '../models/expense.dart';
import 'api_service.dart';

class ExpenseService {
  final ApiService _api = ApiService();

  Future<List<Expense>> getGroupExpenses({
    required String groupId,
    int page = 1,
    int limit = 20,
    String? category,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page.toString(),
      'limit': limit.toString(),
    };

    if (category != null) queryParams['category'] = category;
    if (startDate != null)
      queryParams['startDate'] = startDate.toIso8601String();
    if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();

    final response = await _api.get(
      ApiConfig.groupExpenses(groupId),
      queryParams: queryParams,
    );

    if (response.success && response.data != null) {
      return (response.data as List).map((e) => Expense.fromJson(e)).toList();
    }

    return [];
  }

  Future<Expense?> getExpense(String id) async {
    final response = await _api.get(ApiConfig.expense(id));

    if (response.success && response.data != null) {
      return Expense.fromJson(response.data);
    }

    return null;
  }

  Future<Expense?> createExpense({
    required String groupId,
    required String description,
    required double amount,
    required String paidBy,
    String splitType = 'equal',
    List<Map<String, dynamic>>? splitDetails,
    String category = 'other',
    DateTime? date,
    String? notes,
    bool isRecurring = false,
    Map<String, dynamic>? recurringPattern,
  }) async {
    final body = <String, dynamic>{
      'groupId': groupId,
      'description': description,
      'amount': amount,
      'paidBy': paidBy,
      'splitType': splitType,
      'category': category,
    };

    if (splitDetails != null) body['splitDetails'] = splitDetails;
    if (date != null) body['date'] = date.toIso8601String();
    if (notes != null) body['notes'] = notes;
    if (isRecurring) {
      body['isRecurring'] = true;
      body['recurringPattern'] = recurringPattern;
    }

    final response = await _api.post(ApiConfig.expenses, body: body);

    if (response.success && response.data != null) {
      return Expense.fromJson(response.data);
    }

    return null;
  }

  Future<Expense?> updateExpense({
    required String id,
    String? description,
    double? amount,
    String? paidBy,
    String? splitType,
    List<Map<String, dynamic>>? splitDetails,
    String? category,
    DateTime? date,
    String? notes,
  }) async {
    final body = <String, dynamic>{};
    if (description != null) body['description'] = description;
    if (amount != null) body['amount'] = amount;
    if (paidBy != null) body['paidBy'] = paidBy;
    if (splitType != null) body['splitType'] = splitType;
    if (splitDetails != null) body['splitDetails'] = splitDetails;
    if (category != null) body['category'] = category;
    if (date != null) body['date'] = date.toIso8601String();
    if (notes != null) body['notes'] = notes;

    final response = await _api.put(ApiConfig.expense(id), body: body);

    if (response.success && response.data != null) {
      return Expense.fromJson(response.data);
    }

    return null;
  }

  Future<bool> deleteExpense(String id) async {
    final response = await _api.delete(ApiConfig.expense(id));
    return response.success;
  }

  Future<bool> addComment({
    required String expenseId,
    required String text,
  }) async {
    final response = await _api.post(
      ApiConfig.expenseComments(expenseId),
      body: {'text': text},
    );

    return response.success;
  }

  Future<String?> uploadReceipt({
    required String expenseId,
    required String filePath,
  }) async {
    final response = await _api.uploadFile(
      ApiConfig.expenseReceipt(expenseId),
      filePath: filePath,
      fieldName: 'receipt',
    );

    if (response.success && response.data != null) {
      return response.data['receipt'];
    }

    return null;
  }
}
