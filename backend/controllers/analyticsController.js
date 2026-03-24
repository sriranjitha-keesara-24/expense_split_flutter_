const Expense = require('../models/Expense');
const Group = require('../models/Group');
const Settlement = require('../models/Settlement');

// @desc    Get analytics overview
// @route   GET /api/analytics/overview
// @access  Private
const getOverview = async (req, res, next) => {
    try {
        const userId = req.user.id;

        // Get all groups where user is a member
        const groups = await Group.find({
            'members.user': userId,
            isArchived: false,
        });

        const groupIds = groups.map(g => g._id);

        // Get all expenses from user's groups
        const expenses = await Expense.find({
            group: { $in: groupIds },
            isDeleted: false,
        });

        // Calculate totals
        let totalSpent = 0;
        let totalOwed = 0;
        let totalOwing = 0;

        for (const expense of expenses) {
            const userPaid = expense.getUserPaidAmount(userId);
            const userShare = expense.getUserShare(userId);

            totalSpent += userShare;

            if (userPaid > userShare) {
                totalOwed += (userPaid - userShare);
            } else if (userShare > userPaid) {
                totalOwing += (userShare - userPaid);
            }
        }

        // Get settlements
        const settlementsReceived = await Settlement.find({
            receiver: userId,
            status: 'completed',
        });

        const settlementsPaid = await Settlement.find({
            payer: userId,
            status: 'completed',
        });

        const totalSettledReceived = settlementsReceived.reduce((sum, s) => sum + s.amount, 0);
        const totalSettledPaid = settlementsPaid.reduce((sum, s) => sum + s.amount, 0);

        // This month's spending
        const startOfMonth = new Date();
        startOfMonth.setDate(1);
        startOfMonth.setHours(0, 0, 0, 0);

        const thisMonthExpenses = expenses.filter(e => new Date(e.date) >= startOfMonth);
        const thisMonthSpending = thisMonthExpenses.reduce((sum, e) => sum + e.getUserShare(userId), 0);

        // Last month's spending for comparison
        const startOfLastMonth = new Date(startOfMonth);
        startOfLastMonth.setMonth(startOfLastMonth.getMonth() - 1);

        const lastMonthExpenses = expenses.filter(e => {
            const date = new Date(e.date);
            return date >= startOfLastMonth && date < startOfMonth;
        });
        const lastMonthSpending = lastMonthExpenses.reduce((sum, e) => sum + e.getUserShare(userId), 0);

        const monthlyChange = lastMonthSpending > 0
            ? ((thisMonthSpending - lastMonthSpending) / lastMonthSpending * 100).toFixed(1)
            : 0;

        res.status(200).json({
            success: true,
            data: {
                totalSpent,
                totalOwed: totalOwed - totalSettledReceived,
                totalOwing: totalOwing - totalSettledPaid,
                netBalance: (totalOwed - totalSettledReceived) - (totalOwing - totalSettledPaid),
                groupCount: groups.length,
                expenseCount: expenses.length,
                thisMonthSpending,
                lastMonthSpending,
                monthlyChange: parseFloat(monthlyChange),
            },
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get category breakdown
// @route   GET /api/analytics/categories
// @access  Private
const getCategoryBreakdown = async (req, res, next) => {
    try {
        const userId = req.user.id;
        const { startDate, endDate } = req.query;

        // Get all groups where user is a member
        const groups = await Group.find({
            'members.user': userId,
            isArchived: false,
        });

        const groupIds = groups.map(g => g._id);

        // Build date filter
        const dateFilter = {};
        if (startDate) {
            dateFilter.$gte = new Date(startDate);
        }
        if (endDate) {
            // Set end date to end of day (23:59:59.999) to include all expenses on that day
            const endDateObj = new Date(endDate);
            endDateObj.setHours(23, 59, 59, 999);
            dateFilter.$lte = endDateObj;
        }

        const query = {
            group: { $in: groupIds },
            isDeleted: false,
        };

        if (Object.keys(dateFilter).length > 0) {
            query.date = dateFilter;
        }

        // Aggregate by category
        const categoryData = await Expense.aggregate([
            { $match: query },
            {
                $group: {
                    _id: '$category',
                    totalAmount: { $sum: '$amount' },
                    count: { $sum: 1 },
                },
            },
            { $sort: { totalAmount: -1 } },
        ]);

        // Calculate percentages
        const total = categoryData.reduce((sum, c) => sum + c.totalAmount, 0);

        const categories = categoryData.map(c => ({
            category: c._id,
            amount: c.totalAmount,
            count: c.count,
            percentage: total > 0 ? ((c.totalAmount / total) * 100).toFixed(1) : 0,
        }));

        res.status(200).json({
            success: true,
            data: {
                categories,
                total,
            },
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get spending trends (monthly or yearly)
// @route   GET /api/analytics/trends
// @access  Private
const getTrends = async (req, res, next) => {
    try {
        const userId = req.user.id;
        const { type = 'monthly', range = 6 } = req.query;

        // Get all groups where user is a member
        const groups = await Group.find({
            'members.user': userId,
            isArchived: false,
        });

        const groupIds = groups.map(g => g._id);

        // Calculate date range
        const endDate = new Date();
        const startDate = new Date();

        if (type === 'yearly') {
            startDate.setFullYear(startDate.getFullYear() - parseInt(range));
            startDate.setMonth(0);
            startDate.setDate(1);
        } else {
            startDate.setMonth(startDate.getMonth() - parseInt(range));
        }

        const expenses = await Expense.find({
            group: { $in: groupIds },
            isDeleted: false,
            date: { $gte: startDate, $lte: endDate },
        });

        const trendData = {};

        if (type === 'yearly') {
            for (let i = 0; i < parseInt(range); i++) {
                const year = endDate.getFullYear() - i;
                trendData[year] = { spent: 0, count: 0 };
            }

            for (const expense of expenses) {
                const year = new Date(expense.date).getFullYear();
                if (trendData[year]) {
                    trendData[year].spent += expense.getUserShare(userId);
                    trendData[year].count += 1;
                }
            }
        } else {
            for (let i = 0; i < parseInt(range); i++) {
                const date = new Date();
                date.setMonth(date.getMonth() - i);
                const key = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`;
                trendData[key] = { spent: 0, count: 0 };
            }

            for (const expense of expenses) {
                const date = new Date(expense.date);
                const key = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`;

                if (trendData[key]) {
                    trendData[key].spent += expense.getUserShare(userId);
                    trendData[key].count += 1;
                }
            }
        }

        const trends = Object.entries(trendData)
            .map(([label, data]) => ({
                label,
                spent: data.spent,
                count: data.count,
            }))
            .sort((a, b) => a.label.localeCompare(b.label));

        res.status(200).json({
            success: true,
            data: trends,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get individual vs group spending
// @route   GET /api/analytics/individual-vs-group
// @access  Private
const getIndividualVsGroup = async (req, res, next) => {
    try {
        const userId = req.user.id;

        const groups = await Group.find({
            'members.user': userId,
            isArchived: false,
        });

        const groupIds = groups.map(g => g._id);

        const expenses = await Expense.find({
            group: { $in: groupIds },
            isDeleted: false,
        });

        const stats = {
            individualSpent: 0,
            totalGroupSpent: 0,
            groupBreakdown: [],
        };

        for (const group of groups) {
            const groupExpenses = expenses.filter(e => e.group.toString() === group._id.toString());
            const groupTotal = groupExpenses.reduce((sum, e) => sum + e.amount, 0);
            const userShareTotal = groupExpenses.reduce((sum, e) => sum + e.getUserShare(userId), 0);

            stats.individualSpent += userShareTotal;
            stats.totalGroupSpent += groupTotal;

            stats.groupBreakdown.push({
                groupId: group._id,
                groupName: group.name,
                userShare: userShareTotal,
                groupTotal: groupTotal,
                percentage: groupTotal > 0 ? (userShareTotal / groupTotal * 100).toFixed(1) : 0,
            });
        }

        res.status(200).json({
            success: true,
            data: stats,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get detailed report for export
// @route   GET /api/analytics/export
// @access  Private
const getExportData = async (req, res, next) => {
    try {
        const userId = req.user.id;
        const { startDate, endDate, format = 'json' } = req.query;

        // Get all groups where user is a member
        const groups = await Group.find({
            'members.user': userId,
            isArchived: false,
        }).populate('members.user', 'name email');

        const groupIds = groups.map(g => g._id);

        // Build query
        const query = {
            group: { $in: groupIds },
            isDeleted: false,
        };

        if (startDate || endDate) {
            query.date = {};
            if (startDate) query.date.$gte = new Date(startDate);
            if (endDate) {
                // Set end date to end of day (23:59:59.999) to include all expenses on that day
                const endDateObj = new Date(endDate);
                endDateObj.setHours(23, 59, 59, 999);
                query.date.$lte = endDateObj;
            }
        }

        const expenses = await Expense.find(query)
            .populate('createdBy', 'name email')
            .populate('paidBy.user', 'name email')
            .populate('splitDetails.user', 'name email')
            .populate('group', 'name')
            .sort({ date: -1 });

        // Format for export
        const exportData = expenses.map(e => ({
            date: e.date.toISOString().split('T')[0],
            description: e.description,
            amount: e.amount,
            category: e.category,
            group: e.group?.name || 'Unknown',
            paidBy: e.paidBy.map(p => p.user?.name || 'Unknown').join(', '),
            yourShare: e.getUserShare(userId),
            yourPaid: e.getUserPaidAmount(userId),
            netAmount: e.getUserPaidAmount(userId) - e.getUserShare(userId),
        }));

        if (format === 'csv') {
            // Generate CSV
            const headers = ['Date', 'Description', 'Amount', 'Category', 'Group', 'Paid By', 'Your Share', 'You Paid', 'Net'];
            const csvRows = [headers.join(',')];

            for (const row of exportData) {
                csvRows.push([
                    row.date,
                    `"${row.description.replace(/"/g, '""')}"`,
                    row.amount,
                    row.category,
                    `"${row.group}"`,
                    `"${row.paidBy}"`,
                    row.yourShare.toFixed(2),
                    row.yourPaid.toFixed(2),
                    row.netAmount.toFixed(2),
                ].join(','));
            }

            res.setHeader('Content-Type', 'text/csv');
            res.setHeader('Content-Disposition', 'attachment; filename=expenses.csv');
            return res.send(csvRows.join('\n'));
        }

        res.status(200).json({
            success: true,
            data: {
                expenses: exportData,
                summary: {
                    totalExpenses: exportData.length,
                    totalAmount: exportData.reduce((sum, e) => sum + e.amount, 0),
                    totalYourShare: exportData.reduce((sum, e) => sum + e.yourShare, 0),
                    totalYouPaid: exportData.reduce((sum, e) => sum + e.yourPaid, 0),
                    netBalance: exportData.reduce((sum, e) => sum + e.netAmount, 0),
                },
                dateRange: {
                    start: startDate || 'All time',
                    end: endDate || 'Present',
                },
            },
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get recurring expenses
// @route   GET /api/analytics/recurring
// @access  Private
const getRecurringExpenses = async (req, res, next) => {
    try {
        const userId = req.user.id;

        // Get all groups where user is a member
        const groups = await Group.find({
            'members.user': userId,
            isArchived: false,
        });

        const groupIds = groups.map(g => g._id);

        const recurringExpenses = await Expense.find({
            group: { $in: groupIds },
            isDeleted: false,
            isRecurring: true,
        })
            .populate('group', 'name')
            .populate('createdBy', 'name')
            .sort({ 'recurringPattern.nextDueDate': 1 });

        res.status(200).json({
            success: true,
            data: recurringExpenses.map(e => ({
                id: e._id,
                description: e.description,
                amount: e.amount,
                category: e.category,
                group: e.group?.name,
                frequency: e.recurringPattern?.frequency,
                nextDueDate: e.recurringPattern?.nextDueDate,
                createdBy: e.createdBy?.name,
            })),
        });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    getOverview,
    getCategoryBreakdown,
    getTrends,
    getIndividualVsGroup,
    getExportData,
    getRecurringExpenses,
};
