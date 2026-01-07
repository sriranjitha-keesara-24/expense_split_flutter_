import '../config/api_config.dart';
import '../models/group.dart';
import 'api_service.dart';

class GroupService {
  final ApiService _api = ApiService();

  Future<List<Group>> getGroups({bool archived = false}) async {
    final response = await _api.get(
      ApiConfig.groups,
      queryParams: {'archived': archived.toString()},
    );

    if (response.success && response.data != null) {
      return (response.data as List).map((g) => Group.fromJson(g)).toList();
    }

    return [];
  }

  Future<Group?> getGroup(String id) async {
    final url = ApiConfig.group(id);
    print('getGroup API call: $url');

    final response = await _api.get(url);
    print(
      'getGroup response: success=${response.success}, message=${response.message}',
    );

    if (response.success && response.data != null) {
      return Group.fromJson(response.data);
    }

    // Throw exception with error message so we can see what failed
    throw Exception(response.message ?? 'Failed to load group');
  }

  Future<Group?> createGroup({
    required String name,
    String? description,
    String category = 'other',
    String currency = 'USD',
    String defaultSplitType = 'equal',
    List<String>? memberIds,
    double? budget,
  }) async {
    final response = await _api.post(
      ApiConfig.groups,
      body: {
        'name': name,
        if (description != null) 'description': description,
        'category': category,
        'settings': {
          'currency': currency,
          'defaultSplitType': defaultSplitType,
        },
        if (memberIds != null) 'members': memberIds,
        if (budget != null) 'budget': budget,
      },
    );

    if (response.success && response.data != null) {
      return Group.fromJson(response.data);
    }

    return null;
  }

  Future<Group?> updateGroup({
    required String id,
    String? name,
    String? description,
    String? category,
    String? currency,
    String? defaultSplitType,
    String? image,
    double? budget,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (description != null) body['description'] = description;
    if (category != null) body['category'] = category;
    if (image != null) body['image'] = image;
    if (budget != null) body['budget'] = budget;
    if (currency != null || defaultSplitType != null) {
      body['settings'] = {
        if (currency != null) 'currency': currency,
        if (defaultSplitType != null) 'defaultSplitType': defaultSplitType,
      };
    }

    final response = await _api.put(ApiConfig.group(id), body: body);

    if (response.success && response.data != null) {
      return Group.fromJson(response.data);
    }

    return null;
  }

  Future<bool> addMember({
    required String groupId,
    required String userId,
    String role = 'member',
  }) async {
    final response = await _api.post(
      ApiConfig.groupMembers(groupId),
      body: {'userId': userId, 'role': role},
    );

    return response.success;
  }

  Future<bool> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    final response = await _api.delete(
      ApiConfig.groupMember(groupId, memberId),
    );

    return response.success;
  }

  Future<bool> updateMemberRole({
    required String groupId,
    required String memberId,
    required String role,
  }) async {
    final response = await _api.put(
      ApiConfig.groupMemberRole(groupId, memberId),
      body: {'role': role},
    );

    return response.success;
  }

  Future<bool> archiveGroup(String id) async {
    final response = await _api.put(ApiConfig.archiveGroup(id));
    return response.success;
  }

  Future<bool> unarchiveGroup(String id) async {
    final response = await _api.put(ApiConfig.unarchiveGroup(id));
    return response.success;
  }

  Future<bool> deleteGroup(String id) async {
    final response = await _api.delete(ApiConfig.group(id));
    return response.success;
  }
}
