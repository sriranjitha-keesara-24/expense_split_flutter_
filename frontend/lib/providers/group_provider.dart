import 'package:flutter/foundation.dart';
import '../models/group.dart';
import '../services/group_service.dart';

class GroupProvider with ChangeNotifier {
  final GroupService _groupService = GroupService();

  List<Group> _groups = [];
  List<Group> _archivedGroups = [];
  Group? _selectedGroup;
  bool _isLoading = false;
  String? _error;

  List<Group> get groups => _groups;
  List<Group> get archivedGroups => _archivedGroups;
  Group? get selectedGroup => _selectedGroup;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadGroups() async {
    _isLoading = true;
    notifyListeners();

    try {
      _groups = await _groupService.getGroups(archived: false);
      _error = null;
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadArchivedGroups() async {
    try {
      _archivedGroups = await _groupService.getGroups(archived: true);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> selectGroup(String id) async {
    debugPrint('selectGroup called with id: $id');
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      debugPrint('Calling getGroup...');
      _selectedGroup = await _groupService.getGroup(id);
      debugPrint('getGroup returned: ${_selectedGroup?.name}');
      if (_selectedGroup == null) {
        _error = 'Group not found or failed to load';
        debugPrint('Error: $_error');
      } else {
        _error = null;
      }
    } catch (e) {
      debugPrint('selectGroup error: $e');
      _error = e.toString();
      _selectedGroup = null;
    }

    _isLoading = false;
    debugPrint('selectGroup complete, isLoading: $_isLoading, error: $_error');
    notifyListeners();
  }

  Future<bool> createGroup({
    required String name,
    String? description,
    String category = 'other',
    String currency = 'USD',
    String defaultSplitType = 'equal',
    List<String>? memberIds,
    double? budget,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final group = await _groupService.createGroup(
        name: name,
        description: description,
        category: category,
        currency: currency,
        defaultSplitType: defaultSplitType,
        memberIds: memberIds,
        budget: budget,
      );

      if (group != null) {
        _groups.insert(0, group);
        _error = null;
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> updateGroup({
    required String id,
    String? name,
    String? description,
    String? category,
    String? currency,
    String? defaultSplitType,
    double? budget,
  }) async {
    try {
      final group = await _groupService.updateGroup(
        id: id,
        name: name,
        description: description,
        category: category,
        currency: currency,
        defaultSplitType: defaultSplitType,
        budget: budget,
      );

      if (group != null) {
        final index = _groups.indexWhere((g) => g.id == id);
        if (index != -1) {
          _groups[index] = group;
        }
        if (_selectedGroup?.id == id) {
          _selectedGroup = group;
        }
        notifyListeners();
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  Future<bool> addMember({
    required String groupId,
    required String userId,
    String role = 'member',
  }) async {
    try {
      final success = await _groupService.addMember(
        groupId: groupId,
        userId: userId,
        role: role,
      );

      if (success) {
        await selectGroup(groupId);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  Future<bool> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    try {
      final success = await _groupService.removeMember(
        groupId: groupId,
        memberId: memberId,
      );

      if (success) {
        await selectGroup(groupId);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  Future<bool> archiveGroup(String id) async {
    try {
      final success = await _groupService.archiveGroup(id);
      if (success) {
        final group = _groups.firstWhere((g) => g.id == id);
        _groups.removeWhere((g) => g.id == id);
        _archivedGroups.insert(0, group);
        notifyListeners();
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  Future<bool> deleteGroup(String id) async {
    try {
      final success = await _groupService.deleteGroup(id);
      if (success) {
        _groups.removeWhere((g) => g.id == id);
        _archivedGroups.removeWhere((g) => g.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  void clearSelectedGroup() {
    _selectedGroup = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
