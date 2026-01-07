import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/group.dart';
import '../../models/user.dart';
import '../../services/user_service.dart';

class GroupSettingsScreen extends StatefulWidget {
  final Group group;
  const GroupSettingsScreen({super.key, required this.group});
  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _budgetController;
  late String _selectedCategory;
  late String _selectedCurrency;

  bool _isEditing = false;
  bool _isAddingMember = false;
  final TextEditingController _searchController = TextEditingController();
  List<User> _searchResults = [];
  bool _isSearching = false;
  final UserService _userService = UserService();
  String? _currentUserId;
  bool _isAdmin = false;

  final List<Map<String, dynamic>> _categories = [
    {'value': 'trip', 'label': 'Trip', 'emoji': '✈️'},
    {'value': 'home', 'label': 'Home', 'emoji': '🏠'},
    {'value': 'couple', 'label': 'Couple', 'emoji': '❤️'},
    {'value': 'other', 'label': 'Other', 'emoji': '📁'},
  ];
  final List<String> _currencies = ['USD', 'EUR', 'GBP', 'INR', 'AUD', 'CAD'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.group.name);
    _descriptionController = TextEditingController(
      text: widget.group.description ?? '',
    );
    _budgetController = TextEditingController(
      text: widget.group.budget > 0 ? widget.group.budget.toString() : '',
    );
    _selectedCategory = widget.group.category;
    _selectedCurrency = widget.group.settings.currency;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final userId = context.read<AuthProvider>().user?.id;
        setState(() {
          _currentUserId = userId;
          _isAdmin = widget.group.isAdmin(userId ?? '');
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _budgetController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success
            ? const Color(0xFF00C853)
            : Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _searchUsers(String query) async {
    if (query.length < 2) {
      if (mounted) setState(() => _searchResults = []);
      return;
    }
    if (mounted) setState(() => _isSearching = true);
    try {
      final results = await _userService.searchUsers(query);
      if (mounted)
        setState(
          () => _searchResults = results
              .where((u) => !widget.group.members.any((m) => m.user.id == u.id))
              .toList(),
        );
    } catch (e) {}
    if (mounted) setState(() => _isSearching = false);
  }

  Future<void> _saveChanges() async {
    HapticFeedback.mediumImpact();
    final budget = double.tryParse(_budgetController.text.trim());
    final success = await context.read<GroupProvider>().updateGroup(
      id: widget.group.id,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim().isNotEmpty
          ? _descriptionController.text.trim()
          : null,
      category: _selectedCategory,
      currency: _selectedCurrency,
      budget: budget,
    );
    if (success && mounted) {
      setState(() => _isEditing = false);
      _showSnackBar('Group updated! ✨', true);
    }
  }

  Future<void> _addMember(User user) async {
    HapticFeedback.mediumImpact();
    final success = await context.read<GroupProvider>().addMember(
      groupId: widget.group.id,
      userId: user.id,
    );
    if (success && mounted) {
      setState(() {
        _searchController.clear();
        _searchResults = [];
        _isAddingMember = false;
      });
      _showSnackBar('${user.name} added! 🎉', true);
    }
  }

  Future<void> _removeMember(GroupMember member) async {
    final confirmed = await _showConfirmDialog(
      'Remove Member',
      'Remove ${member.user.name} from this group?',
      'Remove',
    );
    if (confirmed == true) {
      final success = await context.read<GroupProvider>().removeMember(
        groupId: widget.group.id,
        memberId: member.user.id,
      );
      if (success && mounted)
        _showSnackBar('${member.user.name} removed', true);
    }
  }

  Future<void> _leaveGroup() async {
    if (_currentUserId == null) return;
    final confirmed = await _showConfirmDialog(
      'Leave Group',
      'You will lose access to all expenses and balances.',
      'Leave',
    );
    if (confirmed == true) {
      final success = await context.read<GroupProvider>().removeMember(
        groupId: widget.group.id,
        memberId: _currentUserId!,
      );
      if (success && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        _showSnackBar('You left the group', true);
      }
    }
  }

  Future<void> _deleteGroup() async {
    final confirmed = await _showConfirmDialog(
      'Delete Group',
      'This action cannot be undone. All expenses will be lost.',
      'Delete',
      isDestructive: true,
    );
    if (confirmed == true) {
      final success = await context.read<GroupProvider>().deleteGroup(
        widget.group.id,
      );
      if (success && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        _showSnackBar('Group deleted', true);
      }
    }
  }

  Future<void> _archiveGroup() async {
    final confirmed = await _showConfirmDialog(
      'Archive Group',
      'It will be hidden from your main list but can be restored later.',
      'Archive',
    );
    if (confirmed == true) {
      final success = await context.read<GroupProvider>().archiveGroup(
        widget.group.id,
      );
      if (success && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        _showSnackBar('Group archived', true);
      }
    }
  }

  Future<bool?> _showConfirmDialog(
    String title,
    String message,
    String action, {
    bool isDestructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          Container(
            decoration: BoxDecoration(
              color: isDestructive ? Colors.red : const Color(0xFF667eea),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action, style: const TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupProvider>(
      builder: (context, groupProvider, _) {
        final group = groupProvider.selectedGroup ?? widget.group;
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Column(
            children: [
              // Premium Header
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 24),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Text(
                            'Group Settings',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (_isAdmin && _isEditing)
                          GestureDetector(
                            onTap: _saveChanges,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Save',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                        else if (_isAdmin)
                          GestureDetector(
                            onTap: () => setState(() => _isEditing = true),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.edit_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Group Info Section
                      _buildSectionHeader(
                        'Group Information',
                        Icons.info_rounded,
                      ),
                      const SizedBox(height: 12),
                      _buildCard([
                        _buildTextField(
                          _nameController,
                          'Group Name',
                          Icons.group_rounded,
                          enabled: _isEditing,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          _descriptionController,
                          'Description',
                          Icons.description_rounded,
                          enabled: _isEditing,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          _budgetController,
                          'Budget',
                          Icons.wallet_rounded,
                          enabled: _isEditing,
                          prefix: _getCurrencySymbol(_selectedCurrency),
                          keyboardType: TextInputType.number,
                        ),
                        if (_isEditing) ...[
                          const SizedBox(height: 20),
                          const Text(
                            'Category',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _categories.map((c) {
                              final isSelected =
                                  _selectedCategory == c['value'];
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  setState(
                                    () => _selectedCategory = c['value'],
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF667eea)
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF667eea)
                                          : Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        c['emoji'],
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        c['label'],
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.grey.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonFormField<String>(
                              value: _selectedCurrency,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                labelText: 'Currency',
                              ),
                              items: _currencies
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null)
                                  setState(() => _selectedCurrency = v);
                              },
                            ),
                          ),
                        ],
                      ]),
                      if (group.budget > 0) ...[
                        const SizedBox(height: 24),
                        _buildSectionHeader(
                          'Budget Progress',
                          Icons.trending_up_rounded,
                        ),
                        const SizedBox(height: 12),
                        _buildCard([
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: (group.totalExpenses / group.budget).clamp(
                                0.0,
                                1.0,
                              ),
                              backgroundColor: Colors.grey.shade200,
                              minHeight: 10,
                              valueColor: AlwaysStoppedAnimation(
                                group.totalExpenses > group.budget
                                    ? Colors.red
                                    : const Color(0xFF00C853),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Spent: ${_getCurrencySymbol(_selectedCurrency)}${group.totalExpenses.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Budget: ${_getCurrencySymbol(_selectedCurrency)}${group.budget.toStringAsFixed(2)}',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                          if (group.totalExpenses > group.budget)
                            Container(
                              margin: const EdgeInsets.only(top: 10),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_rounded,
                                    color: Colors.red.shade600,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Over budget by ${_getCurrencySymbol(_selectedCurrency)}${(group.totalExpenses - group.budget).toStringAsFixed(2)}',
                                    style: TextStyle(
                                      color: Colors.red.shade600,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ]),
                      ],
                      const SizedBox(height: 24),
                      // Members Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionHeader(
                            'Members (${group.activeMembers.length})',
                            Icons.people_rounded,
                          ),
                          if (_isAdmin)
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                setState(
                                  () => _isAddingMember = !_isAddingMember,
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF667eea,
                                  ).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _isAddingMember
                                      ? Icons.close
                                      : Icons.person_add_rounded,
                                  color: const Color(0xFF667eea),
                                  size: 20,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildCard([
                        if (_isAddingMember) ...[
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _searchUsers,
                              decoration: InputDecoration(
                                hintText: 'Search by name or email',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _isSearching
                                    ? const Padding(
                                        padding: EdgeInsets.all(12),
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : null,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.all(16),
                              ),
                            ),
                          ),
                          if (_searchResults.isNotEmpty)
                            ..._searchResults.map(
                              (user) => ListTile(
                                dense: true,
                                leading: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF667eea),
                                        Color(0xFF764ba2),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      user.name.isNotEmpty
                                          ? user.name[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  user.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  user.email,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                                trailing: GestureDetector(
                                  onTap: () => _addMember(user),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF00C853,
                                      ).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      color: Color(0xFF00C853),
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const Divider(height: 24),
                        ],
                        ...group.activeMembers.map((member) {
                          final isSelf = member.user.id == _currentUserId;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: member.role == 'admin'
                                          ? [
                                              const Color(0xFFFF9800),
                                              const Color(0xFFFFB74D),
                                            ]
                                          : [
                                              const Color(0xFF667eea),
                                              const Color(0xFF764ba2),
                                            ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      member.user.name.isNotEmpty
                                          ? member.user.name[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              member.user.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (isSelf)
                                            Text(
                                              ' (You)',
                                              style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                      Text(
                                        member.user.email,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade500,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (member.role == 'admin')
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFFF9800,
                                      ).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'Admin',
                                      style: TextStyle(
                                        color: Color(0xFFFF9800),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                if (_isAdmin && !isSelf)
                                  IconButton(
                                    icon: Icon(
                                      Icons.remove_circle_rounded,
                                      color: Colors.red.shade400,
                                    ),
                                    onPressed: () => _removeMember(member),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ]),
                      const SizedBox(height: 24),
                      // Actions
                      _buildSectionHeader('Actions', Icons.settings_rounded),
                      const SizedBox(height: 12),
                      if (_isAdmin) ...[
                        _buildActionTile(
                          Icons.archive_rounded,
                          const Color(0xFFFF9800),
                          'Archive Group',
                          'Hide from main list',
                          _archiveGroup,
                        ),
                        const SizedBox(height: 10),
                        _buildActionTile(
                          Icons.delete_forever_rounded,
                          Colors.red,
                          'Delete Group',
                          'Cannot be undone',
                          _deleteGroup,
                          isDestructive: true,
                        ),
                      ] else
                        _buildActionTile(
                          Icons.exit_to_app_rounded,
                          Colors.red,
                          'Leave Group',
                          'You will lose access',
                          _leaveGroup,
                          isDestructive: true,
                        ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF667eea).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF667eea)),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool enabled = true,
    int maxLines = 1,
    String? prefix,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? Colors.grey.shade100 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.grey.shade500),
          prefixText: prefix,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: enabled ? Colors.grey.shade100 : Colors.grey.shade50,
        ),
      ),
    );
  }

  Widget _buildActionTile(
    IconData icon,
    Color color,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDestructive ? color.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isDestructive
            ? Border.all(color: color.withOpacity(0.2))
            : null,
        boxShadow: isDestructive
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: isDestructive ? color : Colors.black87,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getCurrencySymbol(String currency) {
    switch (currency) {
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      case 'INR':
        return '₹';
      case 'AUD':
        return 'A\$';
      case 'CAD':
        return 'C\$';
      default:
        return '\$';
    }
  }
}
