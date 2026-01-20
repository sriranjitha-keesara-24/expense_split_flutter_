class User {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? avatar;
  final List<String> friends;
  final UserSettings settings;
  final DateTime? lastLogin;
  final DateTime createdAt;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatar,
    this.friends = const [],
    required this.settings,
    this.lastLogin,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? 'User',
      email: json['email'] ?? '',
      phone: json['phone'],
      avatar: json['avatar'],
      friends: json['friends'] != null
          ? List<String>.from(
              json['friends'].map(
                (f) => f is String ? f : (f is Map ? f['_id'] : ''),
              ),
            )
          : [],
      settings: UserSettings.fromJson(json['settings'] ?? {}),
      lastLogin: json['lastLogin'] != null
          ? DateTime.tryParse(json['lastLogin'])
          : null,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt']) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'avatar': avatar,
      'friends': friends,
      'settings': settings.toJson(),
    };
  }
}

class UserSettings {
  final String currency;
  final NotificationSettings notifications;
  final PrivacySettings privacy;

  UserSettings({
    this.currency = 'USD',
    NotificationSettings? notifications,
    PrivacySettings? privacy,
  }) : notifications = notifications ?? NotificationSettings(),
       privacy = privacy ?? PrivacySettings();

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      currency: json['currency'] ?? 'USD',
      notifications: NotificationSettings.fromJson(json['notifications'] ?? {}),
      privacy: PrivacySettings.fromJson(json['privacy'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currency': currency,
      'notifications': notifications.toJson(),
      'privacy': privacy.toJson(),
    };
  }
}

class NotificationSettings {
  final bool email;
  final bool push;

  NotificationSettings({this.email = true, this.push = true});

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      email: json['email'] ?? true,
      push: json['push'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {'email': email, 'push': push};
}

class PrivacySettings {
  final bool showEmail;
  final bool showPhone;

  PrivacySettings({this.showEmail = false, this.showPhone = false});

  factory PrivacySettings.fromJson(Map<String, dynamic> json) {
    return PrivacySettings(
      showEmail: json['showEmail'] ?? false,
      showPhone: json['showPhone'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'showEmail': showEmail,
    'showPhone': showPhone,
  };
}

class FriendRequest {
  final String id;
  final User from;
  final String status;
  final DateTime createdAt;

  FriendRequest({
    required this.id,
    required this.from,
    required this.status,
    required this.createdAt,
  });

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      id: json['_id'] ?? json['id'],
      from: User.fromJson(json['from']),
      status: json['status'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
