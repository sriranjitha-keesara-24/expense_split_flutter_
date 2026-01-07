import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../config/theme.dart';
import '../../providers/expense_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/expense.dart';

class AddExpenseScreen extends StatefulWidget {
  final String groupId;

  const AddExpenseScreen({super.key, required this.groupId});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  String _selectedCategory = 'other';
  String _selectedSplitType = 'equal';
  DateTime _selectedDate = DateTime.now();
  String? _paidById;

  // Recurring expense
  bool _isRecurring = false;
  String _recurringFrequency = 'monthly';
  DateTime? _recurringEndDate;

  // Receipt
  File? _receiptImage;
  final ImagePicker _imagePicker = ImagePicker();

  // Split details management
  Map<String, TextEditingController> _splitAmountControllers = {};
  Map<String, TextEditingController> _splitPercentageControllers = {};
  Map<String, bool> _memberSelected = {};

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _paidById = user?.id;

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );

    _animationController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initializeSplitControllers();
  }

  void _initializeSplitControllers() {
    final group = context.read<GroupProvider>().selectedGroup;
    if (group != null) {
      for (final member in group.activeMembers) {
        final memberId = member.user.id;
        if (!_splitAmountControllers.containsKey(memberId)) {
          _splitAmountControllers[memberId] = TextEditingController();
          _splitPercentageControllers[memberId] = TextEditingController();
          _memberSelected[memberId] = true; // All members selected by default
        }
      }
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    _animationController.dispose();
    for (final controller in _splitAmountControllers.values) {
      controller.dispose();
    }
    for (final controller in _splitPercentageControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>>? _buildSplitDetails() {
    final group = context.read<GroupProvider>().selectedGroup;
    if (group == null) return null;

    final selectedMembers = group.activeMembers
        .where((m) => _memberSelected[m.user.id] == true)
        .toList();

    if (selectedMembers.isEmpty) return null;

    final totalAmount = double.tryParse(_amountController.text) ?? 0;

    if (_selectedSplitType == 'equal') {
      // Auto-split equally among selected members
      final equalShare = totalAmount / selectedMembers.length;
      return selectedMembers
          .map((m) => {'user': m.user.id, 'amount': equalShare})
          .toList();
    } else if (_selectedSplitType == 'unequal') {
      // Manual amounts entered by user
      return selectedMembers.map((m) {
        final amount =
            double.tryParse(_splitAmountControllers[m.user.id]?.text ?? '0') ??
            0;
        return {'user': m.user.id, 'amount': amount};
      }).toList();
    } else if (_selectedSplitType == 'percentage') {
      // Calculate amounts based on percentages
      return selectedMembers.map((m) {
        final percentage =
            double.tryParse(
              _splitPercentageControllers[m.user.id]?.text ?? '0',
            ) ??
            0;
        final amount = (percentage / 100) * totalAmount;
        return {'user': m.user.id, 'amount': amount, 'percentage': percentage};
      }).toList();
    } else if (_selectedSplitType == 'shares') {
      // Calculate based on shares
      double totalShares = 0;
      for (final m in selectedMembers) {
        totalShares +=
            double.tryParse(_splitAmountControllers[m.user.id]?.text ?? '1') ??
            1;
      }
      return selectedMembers.map((m) {
        final shares =
            double.tryParse(_splitAmountControllers[m.user.id]?.text ?? '1') ??
            1;
        final amount = (shares / totalShares) * totalAmount;
        return {'user': m.user.id, 'amount': amount, 'shares': shares};
      }).toList();
    }
    return null;
  }

  bool _validateSplitDetails() {
    final group = context.read<GroupProvider>().selectedGroup;
    if (group == null) return false;

    final totalAmount = double.tryParse(_amountController.text) ?? 0;
    if (totalAmount <= 0) return true; // Will be caught by amount validator

    final selectedMembers = group.activeMembers
        .where((m) => _memberSelected[m.user.id] == true)
        .toList();

    if (selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Please select at least one member to split with',
          ),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
      return false;
    }

    if (_selectedSplitType == 'unequal') {
      double enteredTotal = 0;
      for (final m in selectedMembers) {
        enteredTotal +=
            double.tryParse(_splitAmountControllers[m.user.id]?.text ?? '0') ??
            0;
      }
      if ((enteredTotal - totalAmount).abs() > 0.01) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Split amounts (\$${enteredTotal.toStringAsFixed(2)}) must equal total (\$${totalAmount.toStringAsFixed(2)})',
            ),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
        return false;
      }
    } else if (_selectedSplitType == 'percentage') {
      double totalPercentage = 0;
      for (final m in selectedMembers) {
        totalPercentage +=
            double.tryParse(
              _splitPercentageControllers[m.user.id]?.text ?? '0',
            ) ??
            0;
      }
      if ((totalPercentage - 100).abs() > 0.01) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Percentages must add up to 100% (currently ${totalPercentage.toStringAsFixed(1)}%)',
            ),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
        return false;
      }
    }

    return true;
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppTheme.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickReceipt() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: AppTheme.primaryColor,
                ),
              ),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.photo_library,
                  color: AppTheme.primaryColor,
                ),
              ),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _receiptImage = File(pickedFile.path);
        });
      }
    }
  }

  Future<void> _addExpense() async {
    if (_formKey.currentState!.validate() && _paidById != null) {
      if (!_validateSplitDetails()) return;

      HapticFeedback.mediumImpact();

      final splitDetails = _buildSplitDetails();

      // Build recurring pattern if enabled
      Map<String, dynamic>? recurringPattern;
      if (_isRecurring) {
        recurringPattern = {
          'frequency': _recurringFrequency,
          'nextDueDate': _selectedDate
              .add(_getFrequencyDuration(_recurringFrequency))
              .toIso8601String(),
        };
        if (_recurringEndDate != null) {
          recurringPattern['endDate'] = _recurringEndDate!.toIso8601String();
        }
      }

      final expenseProvider = context.read<ExpenseProvider>();

      final success = await expenseProvider.createExpense(
        groupId: widget.groupId,
        description: _descriptionController.text.trim(),
        amount: double.parse(_amountController.text),
        paidBy: _paidById!,
        splitType: _selectedSplitType,
        splitDetails: splitDetails,
        category: _selectedCategory,
        date: _selectedDate,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
        isRecurring: _isRecurring,
        recurringPattern: recurringPattern,
      );

      if (success && mounted) {
        // Upload receipt if selected
        if (_receiptImage != null && expenseProvider.expenses.isNotEmpty) {
          final newExpenseId = expenseProvider.expenses.first.id;
          await expenseProvider.uploadReceipt(
            expenseId: newExpenseId,
            filePath: _receiptImage!.path,
          );
          // Reload expenses to get the updated receipt URL
          await expenseProvider.loadGroupExpenses(widget.groupId);
        }

        HapticFeedback.heavyImpact();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Text(
                  _isRecurring
                      ? 'Recurring expense added!'
                      : 'Expense added successfully!',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  Duration _getFrequencyDuration(String frequency) {
    switch (frequency) {
      case 'daily':
        return const Duration(days: 1);
      case 'weekly':
        return const Duration(days: 7);
      case 'monthly':
        return const Duration(days: 30);
      case 'yearly':
        return const Duration(days: 365);
      default:
        return const Duration(days: 30);
    }
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final group = context.watch<GroupProvider>().selectedGroup;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          // Custom App Bar with gradient
          SliverAppBar(
            expandedHeight: 140,
            floating: false,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 20),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 50, 24, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.receipt_long,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add Expense',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Split with your group',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Amount Card
                        _buildAmountCard(),
                        const SizedBox(height: 20),

                        // Description Card
                        _buildSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(
                                Icons.description_outlined,
                                'Description',
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _descriptionController,
                                style: const TextStyle(fontSize: 16),
                                decoration: InputDecoration(
                                  hintText: 'What was this expense for?',
                                  hintStyle: TextStyle(
                                    color: AppTheme.textSecondary.withOpacity(
                                      0.7,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: AppTheme.backgroundColor,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter a description';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Paid By Card
                        if (group != null)
                          _buildSectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionHeader(
                                  Icons.person_outline,
                                  'Who paid?',
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 90,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: group.activeMembers.length,
                                    itemBuilder: (context, index) {
                                      final member = group.activeMembers[index];
                                      final isSelected =
                                          _paidById == member.user.id;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          right: 12,
                                        ),
                                        child: GestureDetector(
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            setState(
                                              () => _paidById = member.user.id,
                                            );
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            width: 75,
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? AppTheme.primaryColor
                                                        .withOpacity(0.1)
                                                  : AppTheme.backgroundColor,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: isSelected
                                                    ? AppTheme.primaryColor
                                                    : Colors.transparent,
                                                width: 2,
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    gradient: isSelected
                                                        ? AppTheme
                                                              .primaryGradient
                                                        : null,
                                                    color: isSelected
                                                        ? null
                                                        : AppTheme.textSecondary
                                                              .withOpacity(0.2),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Center(
                                                    child: Text(
                                                      member.user.name[0]
                                                          .toUpperCase(),
                                                      style: TextStyle(
                                                        color: isSelected
                                                            ? Colors.white
                                                            : AppTheme
                                                                  .textSecondary,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  member.user.name.split(
                                                    ' ',
                                                  )[0],
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                    color: isSelected
                                                        ? AppTheme.primaryColor
                                                        : AppTheme
                                                              .textSecondary,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),

                        // Category Card
                        _buildSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(
                                Icons.category_outlined,
                                'Category',
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 10,
                                children: ExpenseCategory.values.map((
                                  category,
                                ) {
                                  return _buildCategoryChip(category);
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Split Type Card
                        _buildSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(
                                Icons.pie_chart_outline,
                                'Split Type',
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _buildSplitOption(
                                    'equal',
                                    'Equal',
                                    Icons.balance,
                                  ),
                                  const SizedBox(width: 8),
                                  _buildSplitOption(
                                    'unequal',
                                    'Unequal',
                                    Icons.tune,
                                  ),
                                  const SizedBox(width: 8),
                                  _buildSplitOption(
                                    'percentage',
                                    '%',
                                    Icons.percent,
                                  ),
                                  const SizedBox(width: 8),
                                  _buildSplitOption(
                                    'shares',
                                    'Shares',
                                    Icons.group,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Split Details Section (for unequal/percentage/shares)
                        if (_selectedSplitType != 'equal' && group != null)
                          ..._buildSplitDetailsSection(group),

                        // Date & Notes Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildSectionCard(
                                child: InkWell(
                                  onTap: _selectDate,
                                  borderRadius: BorderRadius.circular(16),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryColor
                                                .withOpacity(0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.calendar_today,
                                            color: AppTheme.primaryColor,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${_selectedDate.day} ${_getMonthName(_selectedDate.month)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          '${_selectedDate.year}',
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: _buildSectionCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildSectionHeader(
                                      Icons.note_outlined,
                                      'Notes',
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _notesController,
                                      maxLines: 2,
                                      style: const TextStyle(fontSize: 14),
                                      decoration: InputDecoration(
                                        hintText: 'Optional notes...',
                                        hintStyle: TextStyle(
                                          color: AppTheme.textSecondary
                                              .withOpacity(0.6),
                                          fontSize: 13,
                                        ),
                                        filled: true,
                                        fillColor: AppTheme.backgroundColor,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        contentPadding: const EdgeInsets.all(
                                          12,
                                        ),
                                        isDense: true,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Receipt Upload Card
                        _buildSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(
                                Icons.receipt_long_outlined,
                                'Receipt',
                              ),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: _pickReceipt,
                                child: Container(
                                  width: double.infinity,
                                  height: _receiptImage != null ? 150 : 80,
                                  decoration: BoxDecoration(
                                    color: AppTheme.backgroundColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppTheme.primaryColor.withOpacity(
                                        0.3,
                                      ),
                                      width: 1,
                                      style: BorderStyle.solid,
                                    ),
                                  ),
                                  child: _receiptImage != null
                                      ? Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                              child: Image.file(
                                                _receiptImage!,
                                                width: double.infinity,
                                                height: 150,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            Positioned(
                                              top: 8,
                                              right: 8,
                                              child: GestureDetector(
                                                onTap: () => setState(
                                                  () => _receiptImage = null,
                                                ),
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withOpacity(0.6),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.close,
                                                    color: Colors.white,
                                                    size: 16,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_a_photo_outlined,
                                              color: AppTheme.primaryColor
                                                  .withOpacity(0.6),
                                              size: 28,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Tap to add receipt photo',
                                              style: TextStyle(
                                                color: AppTheme.textSecondary
                                                    .withOpacity(0.7),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Recurring Expense Card
                        _buildSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildSectionHeader(
                                    Icons.repeat_rounded,
                                    'Recurring Expense',
                                  ),
                                  Switch(
                                    value: _isRecurring,
                                    onChanged: (value) {
                                      HapticFeedback.lightImpact();
                                      setState(() => _isRecurring = value);
                                    },
                                    activeColor: AppTheme.primaryColor,
                                  ),
                                ],
                              ),
                              if (_isRecurring) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.backgroundColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _recurringFrequency,
                                      isExpanded: true,
                                      items: [
                                        DropdownMenuItem(
                                          value: 'daily',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.today,
                                                color: AppTheme.primaryColor,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 10),
                                              const Text('Daily'),
                                            ],
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'weekly',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.view_week,
                                                color: AppTheme.primaryColor,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 10),
                                              const Text('Weekly'),
                                            ],
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'monthly',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_month,
                                                color: AppTheme.primaryColor,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 10),
                                              const Text('Monthly'),
                                            ],
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'yearly',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.event,
                                                color: AppTheme.primaryColor,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 10),
                                              const Text('Yearly'),
                                            ],
                                          ),
                                        ),
                                      ],
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(
                                            () => _recurringFrequency = value,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'This expense will repeat ${_recurringFrequency}',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Add Button
                        _buildAddButton(expenseProvider.isLoading),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Enter Amount',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    '\$',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    cursorColor: Colors.white,
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                    decoration: const InputDecoration(
                      hintText: '0.00',
                      hintStyle: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white30,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter amount';
                      }
                      if (double.tryParse(value) == null ||
                          double.parse(value) <= 0) {
                        return 'Invalid amount';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Colors.white70,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Split equally among all members',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppTheme.primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(ExpenseCategory category) {
    final isSelected = _selectedCategory == category.value;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _selectedCategory = category.value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.primaryLight],
                )
              : null,
          color: isSelected ? null : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey.shade200,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(category.icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(
              category.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? Colors.white : AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitOption(String value, String label, IconData icon) {
    final isSelected = _selectedSplitType == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() => _selectedSplitType = value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.primaryLight],
                  )
                : null,
            color: isSelected ? null : AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 22,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSplitDetailsSection(dynamic group) {
    final totalAmount = double.tryParse(_amountController.text) ?? 0;
    final selectedMembers = group.activeMembers
        .where((m) => _memberSelected[m.user.id] == true)
        .toList();

    String sectionTitle;
    String inputHint;
    String inputSuffix;

    switch (_selectedSplitType) {
      case 'unequal':
        sectionTitle = 'Split Amounts';
        inputHint = 'Amount';
        inputSuffix = '\$';
        break;
      case 'percentage':
        sectionTitle = 'Split by Percentage';
        inputHint = 'Percentage';
        inputSuffix = '%';
        break;
      case 'shares':
        sectionTitle = 'Split by Shares';
        inputHint = 'Shares';
        inputSuffix = 'x';
        break;
      default:
        sectionTitle = 'Split Details';
        inputHint = 'Value';
        inputSuffix = '';
    }

    // Calculate remaining/total for display
    double enteredTotal = 0;
    double totalPercentage = 0;
    double totalShares = 0;

    for (final m in selectedMembers) {
      if (_selectedSplitType == 'unequal') {
        enteredTotal +=
            double.tryParse(_splitAmountControllers[m.user.id]?.text ?? '0') ??
            0;
      } else if (_selectedSplitType == 'percentage') {
        totalPercentage +=
            double.tryParse(
              _splitPercentageControllers[m.user.id]?.text ?? '0',
            ) ??
            0;
      } else if (_selectedSplitType == 'shares') {
        totalShares +=
            double.tryParse(_splitAmountControllers[m.user.id]?.text ?? '1') ??
            1;
      }
    }

    return [
      const SizedBox(height: 16),
      _buildSectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionHeader(
                  _selectedSplitType == 'percentage'
                      ? Icons.percent
                      : _selectedSplitType == 'shares'
                      ? Icons.group
                      : Icons.tune,
                  sectionTitle,
                ),
                if (_selectedSplitType == 'unequal')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: (totalAmount - enteredTotal).abs() < 0.01
                          ? AppTheme.success.withOpacity(0.1)
                          : AppTheme.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '\$${enteredTotal.toStringAsFixed(2)} / \$${totalAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: (totalAmount - enteredTotal).abs() < 0.01
                            ? AppTheme.success
                            : AppTheme.warning,
                      ),
                    ),
                  ),
                if (_selectedSplitType == 'percentage')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: (totalPercentage - 100).abs() < 0.01
                          ? AppTheme.success.withOpacity(0.1)
                          : AppTheme.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${totalPercentage.toStringAsFixed(1)}% / 100%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: (totalPercentage - 100).abs() < 0.01
                            ? AppTheme.success
                            : AppTheme.warning,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            // Member list with checkboxes and input fields
            ...group.activeMembers.map<Widget>((member) {
              final memberId = member.user.id;
              final isSelected = _memberSelected[memberId] ?? true;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    // Checkbox to include/exclude member
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _memberSelected[memberId] = !isSelected;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryColor
                                : AppTheme.textSecondary.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Member avatar
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppTheme.primaryGradient : null,
                        color: isSelected
                            ? null
                            : AppTheme.textSecondary.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          member.user.name[0].toUpperCase(),
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textSecondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Member name
                    Expanded(
                      child: Text(
                        member.user.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Input field (only if selected)
                    if (isSelected)
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: _selectedSplitType == 'percentage'
                              ? _splitPercentageControllers[memberId]
                              : _splitAmountControllers[memberId],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: '0',
                            hintStyle: TextStyle(
                              color: AppTheme.textSecondary.withOpacity(0.5),
                            ),
                            prefixText: _selectedSplitType == 'unequal'
                                ? '\$ '
                                : null,
                            suffixText: _selectedSplitType == 'percentage'
                                ? '%'
                                : _selectedSplitType == 'shares'
                                ? 'x'
                                : null,
                            filled: true,
                            fillColor: AppTheme.backgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            isDense: true,
                          ),
                        ),
                      ),
                    if (!isSelected)
                      Container(
                        width: 100,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(
                          'Not included',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary.withOpacity(0.5),
                            fontStyle: FontStyle.italic,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
            // Split equally button for quick fill
            if (_selectedSplitType == 'unequal' ||
                _selectedSplitType == 'percentage')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    if (_selectedSplitType == 'unequal') {
                      final selectedCount = selectedMembers.length;
                      if (selectedCount > 0 && totalAmount > 0) {
                        final equalAmount = totalAmount / selectedCount;
                        for (final m in selectedMembers) {
                          _splitAmountControllers[m.user.id]?.text = equalAmount
                              .toStringAsFixed(2);
                        }
                        setState(() {});
                      }
                    } else if (_selectedSplitType == 'percentage') {
                      final selectedCount = selectedMembers.length;
                      if (selectedCount > 0) {
                        final equalPercentage = 100.0 / selectedCount;
                        for (final m in selectedMembers) {
                          _splitPercentageControllers[m.user.id]?.text =
                              equalPercentage.toStringAsFixed(1);
                        }
                        setState(() {});
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.balance,
                          size: 18,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Split Equally',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _buildAddButton(bool isLoading) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryLight],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : _addExpense,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_circle_outline, color: Colors.white),
                      const SizedBox(width: 10),
                      const Text(
                        'Add Expense',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
