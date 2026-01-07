import 'user.dart';
import 'group.dart';

class Settlement {
  final String id;
  final String groupId;
  final User payer;
  final User payee;
  final double amount;
  final String currency;
  final String status;
  final String? paymentMethod;
  final String? notes;
  final DateTime settledAt;
  final DateTime createdAt;

  Settlement({
    required this.id,
    required this.groupId,
    required this.payer,
    required this.payee,
    required this.amount,
    this.currency = 'USD',
    this.status = 'completed',
    this.paymentMethod,
    this.notes,
    required this.settledAt,
    required this.createdAt,
  });

  factory Settlement.fromJson(Map<String, dynamic> json) {
    return Settlement(
      id: json['_id'] ?? json['id'],
      groupId: json['group'] is String ? json['group'] : json['group']['_id'],
      payer: User.fromJson(json['payer']),
      payee: User.fromJson(json['payee']),
      amount: (json['amount'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'USD',
      status: json['status'] ?? 'completed',
      paymentMethod: json['paymentMethod'],
      notes: json['notes'],
      settledAt: DateTime.parse(
        json['settledAt'] ?? DateTime.now().toIso8601String(),
      ),
      createdAt: DateTime.parse(
        json['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'payeeId': payee.id,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'notes': notes,
    };
  }
}

class Transaction {
  final String id;
  final String type;
  final String groupId;
  final String? groupName;
  final String? expenseId;
  final String? settlementId;
  final User fromUser;
  final User toUser;
  final double amount;
  final String currency;
  final String description;
  final DateTime createdAt;

  Transaction({
    required this.id,
    required this.type,
    required this.groupId,
    this.groupName,
    this.expenseId,
    this.settlementId,
    required this.fromUser,
    required this.toUser,
    required this.amount,
    this.currency = 'USD',
    required this.description,
    required this.createdAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['_id'] ?? json['id'],
      type: json['type'],
      groupId: json['group'] is String ? json['group'] : json['group']['_id'],
      groupName: json['group'] is Map ? json['group']['name'] : null,
      expenseId: json['expense'],
      settlementId: json['settlement'],
      fromUser: User.fromJson(json['fromUser']),
      toUser: User.fromJson(json['toUser']),
      amount: (json['amount'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'USD',
      description: json['description'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class Balance {
  final User user;
  final double balance;

  Balance({required this.user, required this.balance});

  factory Balance.fromJson(Map<String, dynamic> json) {
    return Balance(
      user: User.fromJson(json['user']),
      balance: (json['balance'] ?? 0).toDouble(),
    );
  }

  bool get isOwed => balance > 0;
  bool get owes => balance < 0;
  bool get isSettled => balance.abs() < 0.01;
}

class SimplifiedDebt {
  final User from;
  final User to;
  final double amount;
  final String currency;

  SimplifiedDebt({
    required this.from,
    required this.to,
    required this.amount,
    this.currency = 'USD',
  });

  factory SimplifiedDebt.fromJson(Map<String, dynamic> json) {
    return SimplifiedDebt(
      from: User.fromJson(json['from']),
      to: User.fromJson(json['to']),
      amount: (json['amount'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'USD',
    );
  }
}

class UserOverallBalance {
  final double totalOwed;
  final double totalOwing;
  final double netBalance;
  final List<GroupBalance> groupBalances;

  UserOverallBalance({
    required this.totalOwed,
    required this.totalOwing,
    required this.netBalance,
    required this.groupBalances,
  });

  factory UserOverallBalance.fromJson(Map<String, dynamic> json) {
    return UserOverallBalance(
      totalOwed: (json['totalOwed'] ?? 0).toDouble(),
      totalOwing: (json['totalOwing'] ?? 0).toDouble(),
      netBalance: (json['netBalance'] ?? 0).toDouble(),
      groupBalances:
          (json['groupBalances'] as List?)
              ?.map((g) => GroupBalance.fromJson(g))
              .toList() ??
          [],
    );
  }
}

class GroupBalance {
  final String groupId;
  final String groupName;
  final double balance;

  GroupBalance({
    required this.groupId,
    required this.groupName,
    required this.balance,
  });

  factory GroupBalance.fromJson(Map<String, dynamic> json) {
    return GroupBalance(
      groupId: json['group']['id'],
      groupName: json['group']['name'],
      balance: (json['balance'] ?? 0).toDouble(),
    );
  }
}
