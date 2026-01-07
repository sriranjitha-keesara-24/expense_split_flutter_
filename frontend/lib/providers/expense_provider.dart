import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../models/settlement.dart';
import '../services/expense_service.dart';
import '../services/settlement_service.dart';

class ExpenseProvider with ChangeNotifier {
  final ExpenseService _expenseService = ExpenseService();
  final SettlementService _settlementService = SettlementService();

  List<Expense> _expenses = [];
  List<Balance> _balances = [];
  List<SimplifiedDebt> _simplifiedDebts = [];
  UserOverallBalance? _overallBalance;
  bool _isLoading = false;
  String? _error;

  List<Expense> get expenses => _expenses;
  List<Balance> get balances => _balances;
  List<SimplifiedDebt> get simplifiedDebts => _simplifiedDebts;
  UserOverallBalance? get overallBalance => _overallBalance;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadGroupExpenses(String groupId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _expenses = await _expenseService.getGroupExpenses(groupId: groupId);
      _error = null;
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadGroupBalances(String groupId) async {
    try {
      _balances = await _settlementService.getGroupBalances(groupId);
      _simplifiedDebts = await _settlementService.getSimplifiedSettlements(
        groupId,
      );
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadOverallBalance() async {
    try {
      _overallBalance = await _settlementService.getUserOverallBalance();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> createExpense({
    required String groupId,
    required String description,
    required double amount,
    required String paidBy,
    String splitType = 'equal',
    List<Map<String, dynamic>>? splitDetails,
    String category = 'other',
    DateTime? date,
    String? notes,
    bool isRecurring = false,
    Map<String, dynamic>? recurringPattern,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final expense = await _expenseService.createExpense(
        groupId: groupId,
        description: description,
        amount: amount,
        paidBy: paidBy,
        splitType: splitType,
        splitDetails: splitDetails,
        category: category,
        date: date,
        notes: notes,
        isRecurring: isRecurring,
        recurringPattern: recurringPattern,
      );

      if (expense != null) {
        _expenses.insert(0, expense);
        _error = null;
        _isLoading = false;
        notifyListeners();
        // Reload balances
        await loadGroupBalances(groupId);
        return true;
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<String?> uploadReceipt({
    required String expenseId,
    required String filePath,
  }) async {
    try {
      final receiptUrl = await _expenseService.uploadReceipt(
        expenseId: expenseId,
        filePath: filePath,
      );

      if (receiptUrl != null) {
        // Update local expense with receipt URL
        final index = _expenses.indexWhere((e) => e.id == expenseId);
        if (index != -1) {
          // Note: Expense model would need to be updated to include receipt
          notifyListeners();
        }
        return receiptUrl;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return null;
  }

  Future<bool> updateExpense({
    required String id,
    required String groupId,
    String? description,
    double? amount,
    String? category,
    DateTime? date,
    String? notes,
  }) async {
    try {
      final expense = await _expenseService.updateExpense(
        id: id,
        description: description,
        amount: amount,
        category: category,
        date: date,
        notes: notes,
      );

      if (expense != null) {
        final index = _expenses.indexWhere((e) => e.id == id);
        if (index != -1) {
          _expenses[index] = expense;
        }
        notifyListeners();
        await loadGroupBalances(groupId);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  Future<bool> deleteExpense(String id, String groupId) async {
    try {
      final success = await _expenseService.deleteExpense(id);
      if (success) {
        _expenses.removeWhere((e) => e.id == id);
        notifyListeners();
        await loadGroupBalances(groupId);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  Future<bool> settleUp({
    required String groupId,
    required String payerId,
    required String payeeId,
    required double amount,
    String? paymentMethod,
    String? notes,
  }) async {
    try {
      final settlement = await _settlementService.createSettlement(
        groupId: groupId,
        payerId: payerId,
        payeeId: payeeId,
        amount: amount,
        paymentMethod: paymentMethod,
        notes: notes,
      );

      if (settlement != null) {
        await loadGroupBalances(groupId);
        return true;
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
    return false;
  }

  void clearExpenses() {
    _expenses = [];
    _balances = [];
    _simplifiedDebts = [];
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
