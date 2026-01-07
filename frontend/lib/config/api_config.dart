class ApiConfig {
  // Base URL - change this for production
  // Use your computer's IP address for mobile devices to connect
  static const String baseUrl = 'http://192.168.0.106:5000/api';

  // Auth endpoints
  static const String register = '$baseUrl/auth/register';
  static const String login = '$baseUrl/auth/login';
  static const String forgotPassword = '$baseUrl/auth/forgot-password';
  static const String getMe = '$baseUrl/auth/me';
  static const String updatePassword = '$baseUrl/auth/password';

  // User endpoints
  static const String users = '$baseUrl/users';
  static const String userProfile = '$baseUrl/users/profile';
  static const String searchUsers = '$baseUrl/users/search';
  static const String deleteAccount = '$baseUrl/users/account';
  static const String friends = '$baseUrl/users/friends';
  static const String friendRequests = '$baseUrl/users/friends/requests';
  static const String friendRequest = '$baseUrl/users/friends/request';

  // Group endpoints
  static const String groups = '$baseUrl/groups';
  static String group(String id) => '$baseUrl/groups/$id';
  static String groupMembers(String id) => '$baseUrl/groups/$id/members';
  static String groupMember(String groupId, String memberId) =>
      '$baseUrl/groups/$groupId/members/$memberId';
  static String groupMemberRole(String groupId, String memberId) =>
      '$baseUrl/groups/$groupId/members/$memberId/role';
  static String archiveGroup(String id) => '$baseUrl/groups/$id/archive';
  static String unarchiveGroup(String id) => '$baseUrl/groups/$id/unarchive';

  // Expense endpoints
  static const String expenses = '$baseUrl/expenses';
  static String expense(String id) => '$baseUrl/expenses/$id';
  static String groupExpenses(String groupId) =>
      '$baseUrl/expenses/group/$groupId';
  static String expenseComments(String id) => '$baseUrl/expenses/$id/comments';
  static String expenseReceipt(String id) => '$baseUrl/expenses/$id/receipt';

  // Settlement endpoints
  static const String settlements = '$baseUrl/settlements';
  static const String userBalance = '$baseUrl/settlements/user/balance';
  static const String transactions = '$baseUrl/settlements/transactions';
  static String groupBalances(String groupId) =>
      '$baseUrl/settlements/group/$groupId/balances';
  static String groupSimplified(String groupId) =>
      '$baseUrl/settlements/group/$groupId/simplified';
  static String groupSettlements(String groupId) =>
      '$baseUrl/settlements/group/$groupId';
}
