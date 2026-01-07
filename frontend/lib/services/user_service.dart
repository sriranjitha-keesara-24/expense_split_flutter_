import '../config/api_config.dart';
import '../models/user.dart';
import 'api_service.dart';

class UserService {
  final ApiService _api = ApiService();

  Future<User?> getUserProfile(String id) async {
    final response = await _api.get('${ApiConfig.userProfile}/$id');

    if (response.success && response.data != null) {
      return User.fromJson(response.data);
    }

    return null;
  }

  Future<User?> updateProfile({
    String? name,
    String? phone,
    String? avatar,
    Map<String, dynamic>? settings,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (phone != null) body['phone'] = phone;
    if (avatar != null) body['avatar'] = avatar;
    if (settings != null) body['settings'] = settings;

    final response = await _api.put(ApiConfig.userProfile, body: body);

    if (response.success && response.data != null) {
      return User.fromJson(response.data);
    }

    return null;
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _api.put(
      ApiConfig.updatePassword,
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );

    return {
      'success': response.success,
      'message': response.message,
      'token': response.data?['token'],
    };
  }

  Future<Map<String, dynamic>> deleteAccount({required String password}) async {
    final response = await _api.delete(
      ApiConfig.deleteAccount,
      body: {'password': password},
    );

    return {'success': response.success, 'message': response.message};
  }

  Future<List<User>> searchUsers(String query) async {
    if (query.length < 2) return [];

    final response = await _api.get(
      ApiConfig.searchUsers,
      queryParams: {'query': query},
    );

    if (response.success && response.data != null) {
      return (response.data as List).map((u) => User.fromJson(u)).toList();
    }

    return [];
  }

  Future<List<User>> getFriends() async {
    final response = await _api.get(ApiConfig.friends);

    if (response.success && response.data != null) {
      return (response.data as List).map((u) => User.fromJson(u)).toList();
    }

    return [];
  }

  Future<List<FriendRequest>> getFriendRequests() async {
    final response = await _api.get(ApiConfig.friendRequests);

    if (response.success && response.data != null) {
      return (response.data as List)
          .map((r) => FriendRequest.fromJson(r))
          .toList();
    }

    return [];
  }

  Future<bool> sendFriendRequest(String userId) async {
    final response = await _api.post(
      ApiConfig.friendRequest,
      body: {'userId': userId},
    );

    return response.success;
  }

  Future<bool> respondToFriendRequest({
    required String requestId,
    required String action, // 'accept' or 'reject'
  }) async {
    final response = await _api.put(
      '${ApiConfig.friendRequest}/$requestId',
      body: {'action': action},
    );

    return response.success;
  }

  Future<bool> removeFriend(String friendId) async {
    final response = await _api.delete('${ApiConfig.friends}/$friendId');
    return response.success;
  }
}
