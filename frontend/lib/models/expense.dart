import 'user.dart';
import '../config/api_config.dart';

class Expense {
  final String id;
  final String description;
  final double amount;
  final String currency;
  final String groupId;
  final User createdBy;
  final List<PaidBy> paidBy;
  final String splitType;
  final List<SplitDetail> splitDetails;
  final String category;
  final DateTime date;
  final String? receipt;
  final String? notes;
  final List<ExpenseComment> comments;
  final bool isRecurring;
  final RecurringPattern? recurringPattern;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  Expense({
    required this.id,
    required this.description,
    required this.amount,
    this.currency = 'USD',
    required this.groupId,
    required this.createdBy,
    required this.paidBy,
    this.splitType = 'equal',
    required this.splitDetails,
    this.category = 'other',
    required this.date,
    this.receipt,
    this.notes,
    this.comments = const [],
    this.isRecurring = false,
    this.recurringPattern,
    this.status = 'approved',
    required this.createdAt,
    required this.updatedAt,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['_id'] ?? json['id'],
      description: json['description'],
      amount: (json['amount'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'USD',
      groupId: json['group'] is String ? json['group'] : json['group']['_id'],
      createdBy: User.fromJson(json['createdBy']),
      paidBy:
          (json['paidBy'] as List?)?.map((p) => PaidBy.fromJson(p)).toList() ??
          [],
      splitType: json['splitType'] ?? 'equal',
      splitDetails:
          (json['splitDetails'] as List?)
              ?.map((s) => SplitDetail.fromJson(s))
              .toList() ??
          [],
      category: json['category'] ?? 'other',
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      receipt: json['receipt'],
      notes: json['notes'],
      comments:
          (json['comments'] as List?)
              ?.map((c) => ExpenseComment.fromJson(c))
              .toList() ??
          [],
      isRecurring: json['isRecurring'] ?? false,
      recurringPattern: json['recurringPattern'] != null
          ? RecurringPattern.fromJson(json['recurringPattern'])
          : null,
      status: json['status'] ?? 'approved',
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
      'description': description,
      'amount': amount,
      'groupId': groupId,
      'paidBy': paidBy.map((p) => p.toJson()).toList(),
      'splitType': splitType,
      'splitDetails': splitDetails.map((s) => s.toJson()).toList(),
      'category': category,
      'date': date.toIso8601String(),
      'notes': notes,
      'isRecurring': isRecurring,
      'recurringPattern': recurringPattern?.toJson(),
    };
  }

  double getUserShare(String userId) {
    final detail = splitDetails.firstWhere(
      (d) => d.user.id == userId,
      orElse: () => SplitDetail(
        user: User(
          id: '',
          name: '',
          email: '',
          settings: UserSettings(),
          createdAt: DateTime.now(),
        ),
        amount: 0,
      ),
    );
    return detail.amount;
  }

  double getUserPaidAmount(String userId) {
    final paid = paidBy.firstWhere(
      (p) => p.user.id == userId,
      orElse: () => PaidBy(
        user: User(
          id: '',
          name: '',
          email: '',
          settings: UserSettings(),
          createdAt: DateTime.now(),
        ),
        amount: 0,
      ),
    );
    return paid.amount;
  }

  /// Returns true if this expense has a receipt attached
  bool get hasReceipt => receipt != null && receipt!.isNotEmpty;

  /// Returns the full URL for the receipt image
  String? get fullReceiptUrl {
    if (!hasReceipt) return null;
    // The receipt is stored as '/uploads/filename.jpg'
    // We need to prepend the base URL (without /api)
    final baseWithoutApi = ApiConfig.baseUrl.replaceAll('/api', '');
    return '$baseWithoutApi$receipt';
  }
}

class PaidBy {
  final User user;
  final double amount;

  PaidBy({required this.user, required this.amount});

  factory PaidBy.fromJson(Map<String, dynamic> json) {
    return PaidBy(
      user: json['user'] is Map<String, dynamic>
          ? User.fromJson(json['user'])
          : User(
              id: json['user'],
              name: '',
              email: '',
              settings: UserSettings(),
              createdAt: DateTime.now(),
            ),
      amount: (json['amount'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {'user': user.id, 'amount': amount};
}

class SplitDetail {
  final User user;
  final double amount;
  final double? percentage;
  final int? shares;
  final bool isPaid;

  SplitDetail({
    required this.user,
    required this.amount,
    this.percentage,
    this.shares,
    this.isPaid = false,
  });

  factory SplitDetail.fromJson(Map<String, dynamic> json) {
    return SplitDetail(
      user: json['user'] is Map<String, dynamic>
          ? User.fromJson(json['user'])
          : User(
              id: json['user'],
              name: '',
              email: '',
              settings: UserSettings(),
              createdAt: DateTime.now(),
            ),
      amount: (json['amount'] ?? 0).toDouble(),
      percentage: json['percentage']?.toDouble(),
      shares: json['shares'],
      isPaid: json['isPaid'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': user.id,
      'amount': amount,
      'percentage': percentage,
      'shares': shares,
    };
  }
}

class ExpenseComment {
  final String id;
  final User user;
  final String text;
  final DateTime createdAt;

  ExpenseComment({
    required this.id,
    required this.user,
    required this.text,
    required this.createdAt,
  });

  factory ExpenseComment.fromJson(Map<String, dynamic> json) {
    return ExpenseComment(
      id: json['_id'] ?? json['id'],
      user: User.fromJson(json['user']),
      text: json['text'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class RecurringPattern {
  final String frequency;
  final DateTime? endDate;
  final DateTime? nextDueDate;

  RecurringPattern({required this.frequency, this.endDate, this.nextDueDate});

  factory RecurringPattern.fromJson(Map<String, dynamic> json) {
    return RecurringPattern(
      frequency: json['frequency'],
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate']) : null,
      nextDueDate: json['nextDueDate'] != null
          ? DateTime.parse(json['nextDueDate'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'frequency': frequency,
      'endDate': endDate?.toIso8601String(),
      'nextDueDate': nextDueDate?.toIso8601String(),
    };
  }
}

// Category enum for display
enum ExpenseCategory {
  food('food', 'Food & Dining', '🍕'),
  transport('transport', 'Transportation', '🚗'),
  accommodation('accommodation', 'Accommodation', '🏨'),
  entertainment('entertainment', 'Entertainment', '🎬'),
  shopping('shopping', 'Shopping', '🛍️'),
  utilities('utilities', 'Utilities', '💡'),
  healthcare('healthcare', 'Healthcare', '🏥'),
  other('other', 'Other', '📦');

  final String value;
  final String label;
  final String icon;

  const ExpenseCategory(this.value, this.label, this.icon);

  static ExpenseCategory fromString(String value) {
    return ExpenseCategory.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ExpenseCategory.other,
    );
  }
}
