import 'user.dart';

class Group {
  final String id;
  final String name;
  final String? description;
  final String? image;
  final String createdBy;
  final List<GroupMember> members;
  final GroupSettings settings;
  final String category;
  final bool isArchived;
  final DateTime? archivedAt;
  final double totalExpenses;
  final double budget;
  final DateTime createdAt;
  final DateTime updatedAt;

  Group({
    required this.id,
    required this.name,
    this.description,
    this.image,
    required this.createdBy,
    required this.members,
    required this.settings,
    this.category = 'other',
    this.isArchived = false,
    this.archivedAt,
    this.totalExpenses = 0,
    this.budget = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Group.fromJson(Map<String, dynamic> json) {
    return Group(
      id: json['_id'] ?? json['id'],
      name: json['name'],
      description: json['description'],
      image: json['image'],
      createdBy: json['createdBy'] is String
          ? json['createdBy']
          : json['createdBy']['_id'],
      members:
          (json['members'] as List?)
              ?.map((m) => GroupMember.fromJson(m))
              .toList() ??
          [],
      settings: GroupSettings.fromJson(json['settings'] ?? {}),
      category: json['category'] ?? 'other',
      isArchived: json['isArchived'] ?? false,
      archivedAt: json['archivedAt'] != null
          ? DateTime.parse(json['archivedAt'])
          : null,
      totalExpenses: (json['totalExpenses'] ?? 0).toDouble(),
      budget: (json['budget'] ?? 0).toDouble(),
      createdAt: DateTime.parse(
        json['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updatedAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'category': category,
      'settings': settings.toJson(),
      'members': members.map((m) => m.user.id).toList(),
      'budget': budget,
    };
  }

  bool isMember(String userId) {
    return members.any((m) => m.user.id == userId && m.isActive);
  }

  bool isAdmin(String userId) {
    return members.any(
      (m) => m.user.id == userId && m.role == 'admin' && m.isActive,
    );
  }

  List<GroupMember> get activeMembers =>
      members.where((m) => m.isActive).toList();
}

class GroupMember {
  final User user;
  final String role;
  final DateTime joinedAt;
  final bool isActive;

  GroupMember({
    required this.user,
    required this.role,
    required this.joinedAt,
    this.isActive = true,
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    return GroupMember(
      user: json['user'] is Map<String, dynamic>
          ? User.fromJson(json['user'])
          : User(
              id: json['user'],
              name: '',
              email: '',
              settings: UserSettings(),
              createdAt: DateTime.now(),
            ),
      role: json['role'] ?? 'member',
      joinedAt: DateTime.parse(
        json['joinedAt'] ?? DateTime.now().toIso8601String(),
      ),
      isActive: json['isActive'] ?? true,
    );
  }
}

class GroupSettings {
  final String currency;
  final String defaultSplitType;
  final bool simplifyDebts;

  GroupSettings({
    this.currency = 'USD',
    this.defaultSplitType = 'equal',
    this.simplifyDebts = true,
  });

  factory GroupSettings.fromJson(Map<String, dynamic> json) {
    return GroupSettings(
      currency: json['currency'] ?? 'USD',
      defaultSplitType: json['defaultSplitType'] ?? 'equal',
      simplifyDebts: json['simplifyDebts'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currency': currency,
      'defaultSplitType': defaultSplitType,
      'simplifyDebts': simplifyDebts,
    };
  }
}
