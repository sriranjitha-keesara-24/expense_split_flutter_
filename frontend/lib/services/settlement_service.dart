import '../config/api_config.dart';
import '../models/settlement.dart';
import 'api_service.dart';

class SettlementService {
  final ApiService _api = ApiService();

  Future<UserOverallBalance?> getUserOverallBalance() async {
    final response = await _api.get(ApiConfig.userBalance);

    if (response.success && response.data != null) {
      return UserOverallBalance.fromJson(response.data);
    }

    return null;
  }

  Future<List<Balance>> getGroupBalances(String groupId) async {
    final response = await _api.get(ApiConfig.groupBalances(groupId));

    if (response.success && response.data != null) {
      return (response.data as List).map((b) => Balance.fromJson(b)).toList();
    }

    return [];
  }

  Future<List<SimplifiedDebt>> getSimplifiedSettlements(String groupId) async {
    final response = await _api.get(ApiConfig.groupSimplified(groupId));

    if (response.success && response.data != null) {
      return (response.data as List)
          .map((s) => SimplifiedDebt.fromJson(s))
          .toList();
    }

    return [];
  }

  Future<Settlement?> createSettlement({
    required String groupId,
    required String payerId,
    required String payeeId,
    required double amount,
    String? paymentMethod,
    String? notes,
  }) async {
    final response = await _api.post(
      ApiConfig.settlements,
      body: {
        'groupId': groupId,
        'payerId': payerId,
        'payeeId': payeeId,
        'amount': amount,
        if (paymentMethod != null) 'paymentMethod': paymentMethod,
        if (notes != null) 'notes': notes,
      },
    );

    if (response.success && response.data != null) {
      return Settlement.fromJson(response.data);
    }

    return null;
  }

  Future<List<Settlement>> getGroupSettlements({
    required String groupId,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _api.get(
      ApiConfig.groupSettlements(groupId),
      queryParams: {'page': page.toString(), 'limit': limit.toString()},
    );

    if (response.success && response.data != null) {
      return (response.data as List)
          .map((s) => Settlement.fromJson(s))
          .toList();
    }

    return [];
  }

  Future<List<Transaction>> getTransactionHistory({
    String? groupId,
    int page = 1,
    int limit = 50,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (groupId != null) queryParams['groupId'] = groupId;

    print('=== TRANSACTION HISTORY DEBUG ===');
    print('URL: ${ApiConfig.transactions}');
    print('Query params: $queryParams');

    final response = await _api.get(
      ApiConfig.transactions,
      queryParams: queryParams,
    );

    print('Response success: ${response.success}');
    print('Response message: ${response.message}');
    print('Response data: ${response.data}');
    print('Response data type: ${response.data?.runtimeType}');

    if (response.success && response.data != null) {
      return (response.data as List)
          .map((t) => Transaction.fromJson(t))
          .toList();
    }

    return [];
  }
}
