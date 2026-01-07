import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../models/expense.dart';
import '../../services/expense_service.dart';
import '../groups/group_detail_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ExpenseService _expenseService = ExpenseService();

  List<ActivityItem> _allActivity = [];
  List<ActivityItem> _myExpenses = [];
  List<ActivityItem> _owedToMe = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadActivity();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadActivity() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final groupProvider = context.read<GroupProvider>();
      final currentUserId = context.read<AuthProvider>().user?.id ?? '';

      if (groupProvider.groups.isEmpty) {
        await groupProvider.loadGroups();
      }

      final List<ActivityItem> items = [];
      final List<ActivityItem> myExpenseItems = [];
      final List<ActivityItem> owedItems = [];

      for (final group in groupProvider.groups) {
        final expenses = await _expenseService.getGroupExpenses(
          groupId: group.id,
          limit: 50,
        );

        for (final expense in expenses) {
          final isPayer = expense.paidBy.any((p) => p.user.id == currentUserId);
          final myShare = expense.getUserShare(currentUserId);
          final myPaidAmount = expense.getUserPaidAmount(currentUserId);

          final item = ActivityItem(
            id: expense.id,
            type: ActivityType.expense,
            title: expense.description,
            subtitle: 'in ${group.name}',
            amount: expense.amount,
            myShare: myShare,
            myPaidAmount: myPaidAmount,
            isPayer: isPayer,
            groupId: group.id,
            groupName: group.name,
            category: expense.category,
            createdAt: expense.date,
            paidByName: expense.paidBy.isNotEmpty
                ? expense.paidBy.first.user.name
                : 'Unknown',
          );

          items.add(item);

          if (isPayer) {
            myExpenseItems.add(item);
          }

          if (myPaidAmount > myShare) {
            owedItems.add(item);
          }
        }
      }

      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      myExpenseItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      owedItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      setState(() {
        _allActivity = items;
        _myExpenses = myExpenseItems;
        _owedToMe = owedItems;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            // Premium Header
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF6366F1),
                      Color(0xFF8B5CF6),
                      Color(0xFFA855F7),
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Activity',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Your expense history',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.85),
                                    fontSize: 14,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _loadActivity();
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.refresh_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        // Stats Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                '${_allActivity.length}',
                                'Total',
                                Icons.receipt_long_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                '${_myExpenses.length}',
                                'My Expenses',
                                Icons.wallet_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                '${_owedToMe.length}',
                                'Owed to Me',
                                Icons.arrow_downward_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Tab Bar
            SliverPersistentHeader(
              delegate: _SliverTabBarDelegate(
                Container(
                  color: Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: const Color(0xFF6366F1),
                    unselectedLabelColor: const Color(0xFF9599B3),
                    indicatorColor: const Color(0xFF6366F1),
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      letterSpacing: -0.2,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      letterSpacing: -0.2,
                    ),
                    tabs: const [
                      Tab(text: 'All'),
                      Tab(text: 'My Expenses'),
                      Tab(text: 'Owed to Me'),
                    ],
                  ),
                ),
              ),
              pinned: true,
            ),
          ];
        },
        body: RefreshIndicator(
          onRefresh: _loadActivity,
          color: const Color(0xFF6366F1),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildActivityList(_allActivity),
              _buildActivityList(_myExpenses),
              _buildActivityList(_owedToMe),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.15), width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 10,
              letterSpacing: -0.2,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityList(List<ActivityItem> items) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 44,
                  color: Color(0xFFDC2626),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Error loading activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(
                  color: Colors.grey.shade500,
                  letterSpacing: -0.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton(
                  onPressed: _loadActivity,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Retry',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return _buildEmptyState();
    }

    final groupedItems = _groupItemsByDate(items);

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: groupedItems.length,
      itemBuilder: (context, index) {
        final date = groupedItems.keys.elementAt(index);
        final dayItems = groupedItems[date]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _formatDateHeader(date),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: Color(0xFF6366F1),
                  letterSpacing: -0.2,
                ),
              ),
            ),
            ...dayItems.asMap().entries.map((entry) {
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 200 + (entry.key * 50)),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 10 * (1 - value)),
                    child: Opacity(
                      opacity: value.clamp(0.0, 1.0),
                      child: _buildActivityCard(entry.value),
                    ),
                  );
                },
              );
            }),
          ],
        );
      },
    );
  }

  Map<String, List<ActivityItem>> _groupItemsByDate(List<ActivityItem> items) {
    final Map<String, List<ActivityItem>> grouped = {};

    for (final item in items) {
      final dateKey = _getDateKey(item.createdAt);
      if (!grouped.containsKey(dateKey)) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(item);
    }

    return grouped;
  }

  String _getDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatDateHeader(String dateKey) {
    final parts = dateKey.split('-');
    final date = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final itemDate = DateTime(date.year, date.month, date.day);

    if (itemDate == today) {
      return '📅 Today';
    } else if (itemDate == yesterday) {
      return '📅 Yesterday';
    } else {
      final months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      return '📅 ${months[date.month - 1]} ${date.day}';
    }
  }

  Widget _buildActivityCard(ActivityItem item) {
    final netAmount = item.myPaidAmount - item.myShare;
    final isPositive = netAmount > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => GroupDetailScreen(groupId: item.groupId),
              ),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Category Icon
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _getCategoryGradient(item.category),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: _getCategoryGradient(
                          item.category,
                        )[0].withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _getCategoryEmoji(item.category),
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          letterSpacing: -0.3,
                          color: Color(0xFF1E1E2D),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: item.isPayer
                                  ? const Color(0xFF00C48C).withOpacity(0.1)
                                  : const Color(0xFFF5F6FA),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.isPayer ? 'You paid' : item.paidByName,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: item.isPayer
                                    ? const Color(0xFF00C48C)
                                    : Colors.grey.shade600,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.folder_outlined,
                            size: 12,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              item.groupName,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade500,
                                letterSpacing: -0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Amount Info
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '\$${item.amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Color(0xFF6366F1),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (netAmount.abs() > 0.01)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isPositive
                              ? const Color(0xFF00C48C).withOpacity(0.1)
                              : const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isPositive
                              ? '+\$${netAmount.toStringAsFixed(2)}'
                              : '-\$${netAmount.abs().toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isPositive
                                ? const Color(0xFF00C48C)
                                : const Color(0xFFDC2626),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Color> _getCategoryGradient(String category) {
    switch (category) {
      case 'food':
        return [const Color(0xFFFF6B8A), const Color(0xFFFF8E53)];
      case 'transport':
        return [const Color(0xFF00B4D8), const Color(0xFF48CAE4)];
      case 'accommodation':
        return [const Color(0xFF8B5CF6), const Color(0xFFA78BFA)];
      case 'entertainment':
        return [const Color(0xFFFF8800), const Color(0xFFFFAA33)];
      case 'shopping':
        return [const Color(0xFFFF6B8A), const Color(0xFFFB7BB8)];
      case 'utilities':
        return [const Color(0xFF00C48C), const Color(0xFF4ADE80)];
      case 'healthcare':
        return [const Color(0xFF4B9BFF), const Color(0xFF6BB3FF)];
      default:
        return [const Color(0xFF6366F1), const Color(0xFF8B5CF6)];
    }
  }

  String _getCategoryEmoji(String category) {
    switch (category) {
      case 'food':
        return '🍕';
      case 'transport':
        return '🚗';
      case 'accommodation':
        return '🏨';
      case 'entertainment':
        return '🎬';
      case 'shopping':
        return '🛍️';
      case 'utilities':
        return '💡';
      case 'healthcare':
        return '🏥';
      default:
        return '📦';
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF6366F1).withOpacity(0.1),
                    const Color(0xFF8B5CF6).withOpacity(0.1),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'No Activity Yet',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: Color(0xFF1E1E2D),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your expenses will appear here\nonce you add them to your groups',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 15,
                height: 1.5,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Activity Item Model
enum ActivityType { expense, settlement }

class ActivityItem {
  final String id;
  final ActivityType type;
  final String title;
  final String subtitle;
  final double amount;
  final double myShare;
  final double myPaidAmount;
  final bool isPayer;
  final String groupId;
  final String groupName;
  final String category;
  final DateTime createdAt;
  final String paidByName;

  ActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.myShare,
    required this.myPaidAmount,
    required this.isPayer,
    required this.groupId,
    required this.groupName,
    required this.category,
    required this.createdAt,
    required this.paidByName,
  });
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget _widget;

  _SliverTabBarDelegate(this._widget);

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return _widget;
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return false;
  }
}
