const Settlement = require('../models/Settlement');
const Expense = require('../models/Expense');
const Group = require('../models/Group');
const Transaction = require('../models/Transaction');
const { createNotification } = require('./notificationController');


// Helper function to calculate net balances
const calculateBalances = async (groupId) => {
    const expenses = await Expense.find({
        group: groupId,
        isDeleted: false,
    });

    const settlements = await Settlement.find({
        group: groupId,
        status: 'completed',
    });

    const balances = {};

    // Process expenses
    for (const expense of expenses) {
        // Add what people paid
        for (const payer of expense.paidBy) {
            const payerId = payer.user.toString();
            if (!balances[payerId]) balances[payerId] = 0;
            balances[payerId] += payer.amount;
        }

        // Subtract what people owe
        for (const split of expense.splitDetails) {
            const userId = split.user.toString();
            if (!balances[userId]) balances[userId] = 0;
            balances[userId] -= split.amount;
        }
    }

    // Process settlements
    for (const settlement of settlements) {
        const payerId = settlement.payer.toString();
        const payeeId = settlement.payee.toString();

        if (!balances[payerId]) balances[payerId] = 0;
        if (!balances[payeeId]) balances[payeeId] = 0;

        balances[payerId] += settlement.amount;
        balances[payeeId] -= settlement.amount;
    }

    return balances;
};

// Helper function to simplify debts
const simplifyDebts = (balances) => {
    const debtors = [];
    const creditors = [];

    for (const [userId, balance] of Object.entries(balances)) {
        if (balance < -0.01) {
            debtors.push({ user: userId, amount: Math.abs(balance) });
        } else if (balance > 0.01) {
            creditors.push({ user: userId, amount: balance });
        }
    }

    // Sort by amount
    debtors.sort((a, b) => b.amount - a.amount);
    creditors.sort((a, b) => b.amount - a.amount);

    const transactions = [];

    let i = 0;
    let j = 0;

    while (i < debtors.length && j < creditors.length) {
        const debtor = debtors[i];
        const creditor = creditors[j];

        const amount = Math.min(debtor.amount, creditor.amount);

        if (amount > 0.01) {
            transactions.push({
                from: debtor.user,
                to: creditor.user,
                amount: Math.round(amount * 100) / 100,
            });
        }

        debtor.amount -= amount;
        creditor.amount -= amount;

        if (debtor.amount < 0.01) i++;
        if (creditor.amount < 0.01) j++;
    }

    return transactions;
};

// @desc    Get balances for a group
// @route   GET /api/settlements/group/:groupId/balances
// @access  Private
const getGroupBalances = async (req, res, next) => {
    try {
        const { groupId } = req.params;

        const group = await Group.findById(groupId).populate(
            'members.user',
            'name email avatar'
        );

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized');
        }

        const balances = await calculateBalances(groupId);

        // Format balances with user info
        const formattedBalances = [];
        for (const member of group.getActiveMembers()) {
            const userId = member.user._id.toString();
            formattedBalances.push({
                user: member.user,
                balance: Math.round((balances[userId] || 0) * 100) / 100,
            });
        }

        res.json({
            success: true,
            data: formattedBalances,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get simplified settlements for a group
// @route   GET /api/settlements/group/:groupId/simplified
// @access  Private
const getSimplifiedSettlements = async (req, res, next) => {
    try {
        const { groupId } = req.params;

        const group = await Group.findById(groupId).populate(
            'members.user',
            'name email avatar'
        );

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized');
        }

        const balances = await calculateBalances(groupId);
        const simplifiedTransactions = simplifyDebts(balances);

        // Add user info to transactions
        const memberMap = {};
        for (const member of group.members) {
            memberMap[member.user._id.toString()] = member.user;
        }

        const formattedTransactions = simplifiedTransactions.map((t) => ({
            from: memberMap[t.from],
            to: memberMap[t.to],
            amount: t.amount,
            currency: group.settings.currency,
        }));

        res.json({
            success: true,
            data: formattedTransactions,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Create a settlement
// @route   POST /api/settlements
// @access  Private
const createSettlement = async (req, res, next) => {
    try {
        const { groupId, payerId, payeeId, amount, paymentMethod, notes } = req.body;

        const group = await Group.findById(groupId);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized');
        }

        const settlement = await Settlement.create({
            group: groupId,
            payer: payerId,
            payee: payeeId,
            amount,
            currency: group.settings.currency,
            paymentMethod,
            notes,
            createdBy: req.user._id,
        });

        // Create transaction record
        await Transaction.create({
            type: 'settlement',
            group: groupId,
            settlement: settlement._id,
            fromUser: payerId,
            toUser: payeeId,
            amount,
            currency: group.settings.currency,
            description: `Settlement payment`,
        });

        // Notify payee
        if (payerId !== payeeId) {
            await createNotification({
                recipient: payeeId,
                sender: req.user._id,
                group: groupId,
                type: 'settlement_added',
                title: 'Settlement Received',
                message: `${req.user.name} recorded a settlement of ${group.settings.currency} ${amount}`,
                data: { settlementId: settlement._id },
            });
        }

        await settlement.populate('payer', 'name email avatar');
        await settlement.populate('payee', 'name email avatar');

        res.status(201).json({
            success: true,
            data: settlement,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Delete a settlement
// @route   DELETE /api/settlements/:id
// @access  Private
const deleteSettlement = async (req, res, next) => {
    try {
        const settlement = await Settlement.findById(req.params.id);

        if (!settlement) {
            res.status(404);
            throw new Error('Settlement not found');
        }

        const group = await Group.findById(settlement.group);
        const isAdmin = group.isAdmin(req.user._id);
        const isCreator = settlement.createdBy.toString() === req.user._id.toString();

        if (!isAdmin && !isCreator) {
            res.status(403);
            throw new Error('Not authorized to delete this settlement');
        }

        // Delete the settlement record (or soft delete if preferred, but Settlements usually don't have isDeleted field in this codebase based on what I see)
        await Settlement.findByIdAndDelete(req.params.id);

        // Delete associated transaction
        await Transaction.deleteMany({ settlement: req.params.id });

        // Notify payee
        if (settlement.payee.toString() !== req.user._id.toString()) {
            await createNotification({
                recipient: settlement.payee,
                sender: req.user._id,
                group: group._id,
                type: 'settlement_deleted',
                title: 'Settlement Cancelled',
                message: `${req.user.name} cancelled/deleted a settlement of ${settlement.currency} ${settlement.amount}`,
                data: { groupId: group._id },
            });
        }

        res.json({
            success: true,
            message: 'Settlement deleted successfully',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get settlement history for a group
// @route   GET /api/settlements/group/:groupId
// @access  Private
const getGroupSettlements = async (req, res, next) => {
    try {
        const { groupId } = req.params;
        const { page = 1, limit = 20 } = req.query;

        const group = await Group.findById(groupId);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized');
        }

        const settlements = await Settlement.find({ group: groupId })
            .populate('payer', 'name email avatar')
            .populate('payee', 'name email avatar')
            .sort({ settledAt: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit));

        const total = await Settlement.countDocuments({ group: groupId });

        res.json({
            success: true,
            count: settlements.length,
            total,
            pages: Math.ceil(total / limit),
            data: settlements,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get user's overall balance
// @route   GET /api/settlements/user/balance
// @access  Private
const getUserOverallBalance = async (req, res, next) => {
    try {
        // Get all groups user is a member of
        const groups = await Group.find({
            'members.user': req.user._id,
            'members.isActive': true,
            isArchived: false,
        });

        let totalOwed = 0; // What others owe user
        let totalOwing = 0; // What user owes others

        const groupBalances = [];

        for (const group of groups) {
            const balances = await calculateBalances(group._id);
            const userBalance = balances[req.user._id.toString()] || 0;

            if (userBalance > 0) {
                totalOwed += userBalance;
            } else {
                totalOwing += Math.abs(userBalance);
            }

            groupBalances.push({
                group: {
                    id: group._id,
                    name: group.name,
                },
                balance: Math.round(userBalance * 100) / 100,
            });
        }

        res.json({
            success: true,
            data: {
                totalOwed: Math.round(totalOwed * 100) / 100,
                totalOwing: Math.round(totalOwing * 100) / 100,
                netBalance: Math.round((totalOwed - totalOwing) * 100) / 100,
                groupBalances,
            },
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get transaction history
// @route   GET /api/settlements/transactions
// @access  Private
const getTransactionHistory = async (req, res, next) => {
    try {
        const { groupId, page = 1, limit = 50 } = req.query;

        const query = {
            $or: [{ fromUser: req.user._id }, { toUser: req.user._id }],
        };

        if (groupId) {
            query.group = groupId;
        }

        const transactions = await Transaction.find(query)
            .populate('fromUser', 'name email avatar')
            .populate('toUser', 'name email avatar')
            .populate('group', 'name')
            .sort({ createdAt: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit));

        const total = await Transaction.countDocuments(query);

        res.json({
            success: true,
            count: transactions.length,
            total,
            pages: Math.ceil(total / limit),
            data: transactions,
        });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    getGroupBalances,
    getSimplifiedSettlements,
    createSettlement,
    deleteSettlement,
    getGroupSettlements,
    getUserOverallBalance,
    getTransactionHistory,
};
