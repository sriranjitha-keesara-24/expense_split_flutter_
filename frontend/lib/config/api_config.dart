import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class ApiConfig {
  static Future<void> init() async {
    try {
      // Load .env file
      await dotenv.load(fileName: ".env");

      // Optional: Check if backend is reachable
      final isConnected = await checkConnection();
      if (!isConnected) {
        print('Warning: Could not connect to backend at $baseUrl');
      } else {
        print('Successfully connected to backend at $baseUrl');
      }
    } catch (e) {
      print('Error initializing ApiConfig: $e');
      // Don't throw error, allow app to continue with fallback URL
    }
  }

  // Hardcoded base URL - update this IP when your network changes
  // To find your IP: ipconfig (Windows) or ifconfig (Mac/Linux)
  static const String _baseUrl = 'http://192.168.1.38:5000/api';

  static String get baseUrl => _baseUrl;

  // Add timeout and retry logic
  static const Duration timeout = Duration(seconds: 30);
  static const int maxRetries = 3;

  // Helper method to check connection
  static Future<bool> checkConnection() async {
    try {
      final response = await http
          .get(Uri.parse(baseUrl.replaceAll('/api', '/api/health')))
          .timeout(timeout);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Auth endpoints
  static String get register => '$baseUrl/auth/register';
  static String get login => '$baseUrl/auth/login';
  static String get forgotPassword => '$baseUrl/auth/forgot-password';
  static String get getMe => '$baseUrl/auth/me';
  static String get updatePassword => '$baseUrl/auth/password';

  // User endpoints
  static String get users => '$baseUrl/users';
  static String get userProfile => '$baseUrl/users/profile';
  static String get searchUsers => '$baseUrl/users/search';
  static String get deleteAccount => '$baseUrl/users/account';
  static String get friends => '$baseUrl/users/friends';
  static String get friendRequests => '$baseUrl/users/friends/requests';
  static String get friendRequest => '$baseUrl/users/friends/request';

  // Group endpoints
  static String get groups => '$baseUrl/groups';
  static String group(String id) => '$baseUrl/groups/$id';
  static String groupMembers(String id) => '$baseUrl/groups/$id/members';
  static String groupMember(String groupId, String memberId) =>
      '$baseUrl/groups/$groupId/members/$memberId';
  static String groupMemberRole(String groupId, String memberId) =>
      '$baseUrl/groups/$groupId/members/$memberId/role';
  static String archiveGroup(String id) => '$baseUrl/groups/$id/archive';
  static String unarchiveGroup(String id) => '$baseUrl/groups/$id/unarchive';

  // Expense endpoints
  static String get expenses => '$baseUrl/expenses';
  static String expense(String id) => '$baseUrl/expenses/$id';
  static String groupExpenses(String groupId) =>
      '$baseUrl/expenses/group/$groupId';
  static String expenseComments(String id) => '$baseUrl/expenses/$id/comments';
  static String expenseReceipt(String id) => '$baseUrl/expenses/$id/receipt';

  // Settlement endpoints
  static String get settlements => '$baseUrl/settlements';
  static String get userBalance => '$baseUrl/settlements/user/balance';
  static String get transactions => '$baseUrl/settlements/transactions';
  static String groupBalances(String groupId) =>
      '$baseUrl/settlements/group/$groupId/balances';
  static String groupSimplified(String groupId) =>
      '$baseUrl/settlements/group/$groupId/simplified';
  static String groupSettlements(String groupId) =>
      '$baseUrl/settlements/group/$groupId';

  // Notification endpoints
  static String get notifications => '$baseUrl/notifications';
  static String get readAllNotifications => '$baseUrl/notifications/read-all';
  static String markNotificationRead(String id) =>
      '$baseUrl/notifications/$id/read';
}
