const Expense = require('../models/Expense');
const Group = require('../models/Group');
const Transaction = require('../models/Transaction');
const { createNotification } = require('./notificationController');


// Helper function to calculate splits
const calculateSplits = (amount, splitType, splitDetails, members) => {
    const splits = [];

    switch (splitType) {
        case 'equal':
            const equalAmount = amount / members.length;
            members.forEach((member) => {
                splits.push({
                    user: member.user._id || member.user,
                    amount: Math.round(equalAmount * 100) / 100,
                });
            });
            break;

        case 'unequal':
            // splitDetails contains { user, amount } objects
            splitDetails.forEach((detail) => {
                splits.push({
                    user: detail.user,
                    amount: detail.amount,
                });
            });
            break;

        case 'percentage':
            // splitDetails contains { user, percentage } objects
            splitDetails.forEach((detail) => {
                splits.push({
                    user: detail.user,
                    amount: Math.round((amount * detail.percentage) / 100 * 100) / 100,
                    percentage: detail.percentage,
                });
            });
            break;

        case 'shares':
            // splitDetails contains { user, shares } objects
            const totalShares = splitDetails.reduce((sum, d) => sum + d.shares, 0);
            splitDetails.forEach((detail) => {
                splits.push({
                    user: detail.user,
                    amount: Math.round((amount * detail.shares) / totalShares * 100) / 100,
                    shares: detail.shares,
                });
            });
            break;

        case 'item':
            // splitDetails contains { user, amount } for specific items
            splitDetails.forEach((detail) => {
                splits.push({
                    user: detail.user,
                    amount: detail.amount,
                });
            });
            break;

        default:
            throw new Error('Invalid split type');
    }

    return splits;
};

// @desc    Create a new expense
// @route   POST /api/expenses
// @access  Private
const createExpense = async (req, res, next) => {
    try {
        const {
            description,
            amount,
            groupId,
            paidBy,
            splitType = 'equal',
            splitDetails,
            category,
            date,
            notes,
            isRecurring,
            recurringPattern,
        } = req.body;

        // Get group and verify membership
        const group = await Group.findById(groupId).populate('members.user', 'name');

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized to add expenses to this group');
        }

        // Get active members
        const activeMembers = group.getActiveMembers();

        // Calculate splits
        let calculatedSplits;
        if (splitType === 'equal') {
            calculatedSplits = calculateSplits(amount, splitType, null, activeMembers);
        } else {
            calculatedSplits = calculateSplits(amount, splitType, splitDetails, activeMembers);
        }

        // Create expense
        const expense = await Expense.create({
            description,
            amount,
            currency: group.settings.currency,
            group: groupId,
            createdBy: req.user._id,
            paidBy: Array.isArray(paidBy) ? paidBy : [{ user: paidBy, amount }],
            splitType,
            splitDetails: calculatedSplits,
            category,
            date: date || new Date(),
            notes,
            isRecurring,
            recurringPattern,
        });

        // Update group total
        group.totalExpenses += amount;
        await group.save();

        // Create transaction records
        for (const split of calculatedSplits) {
            const payer = expense.paidBy[0]; // Simplified for single payer
            if (split.user.toString() !== payer.user.toString()) {
                await Transaction.create({
                    type: 'expense',
                    group: groupId,
                    expense: expense._id,
                    fromUser: split.user,
                    toUser: payer.user,
                    amount: split.amount,
                    currency: group.settings.currency,
                    description: `Share of "${description}"`,
                });
            }
        }

        // Notify group members
        for (const member of group.getActiveMembers()) {
            const memberId = member.user._id || member.user;
            if (memberId.toString() !== req.user._id.toString()) {
                await createNotification({
                    recipient: memberId,
                    sender: req.user._id,
                    group: groupId,
                    type: 'expense_added',
                    title: 'New Expense Added',
                    message: `${req.user.name} added "${description}" in ${group.name}`,
                    data: { expenseId: expense._id },
                });
            }
        }

        // Populate and return
        await expense.populate('paidBy.user', 'name email avatar');
        await expense.populate('splitDetails.user', 'name email avatar');
        await expense.populate('createdBy', 'name email avatar');

        res.status(201).json({
            success: true,
            data: expense,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get all expenses for a group
// @route   GET /api/expenses/group/:groupId
// @access  Private
const getGroupExpenses = async (req, res, next) => {
    try {
        const { groupId } = req.params;
        const { page = 1, limit = 20, category, startDate, endDate } = req.query;

        // Verify membership
        const group = await Group.findById(groupId);
        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized to view these expenses');
        }

        // Build query
        const query = { group: groupId, isDeleted: false };

        if (category) {
            query.category = category;
        }

        if (startDate || endDate) {
            query.date = {};
            if (startDate) query.date.$gte = new Date(startDate);
            if (endDate) query.date.$lte = new Date(endDate);
        }

        const expenses = await Expense.find(query)
            .populate('paidBy.user', 'name email avatar')
            .populate('splitDetails.user', 'name email avatar')
            .populate('createdBy', 'name email avatar')
            .sort({ date: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit));

        const total = await Expense.countDocuments(query);

        res.json({
            success: true,
            count: expenses.length,
            total,
            pages: Math.ceil(total / limit),
            currentPage: parseInt(page),
            data: expenses,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get single expense
// @route   GET /api/expenses/:id
// @access  Private
const getExpense = async (req, res, next) => {
    try {
        const expense = await Expense.findById(req.params.id)
            .populate('paidBy.user', 'name email avatar')
            .populate('splitDetails.user', 'name email avatar')
            .populate('createdBy', 'name email avatar')
            .populate('comments.user', 'name email avatar');

        if (!expense) {
            res.status(404);
            throw new Error('Expense not found');
        }

        // Verify membership
        const group = await Group.findById(expense.group);
        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized to view this expense');
        }

        res.json({
            success: true,
            data: expense,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Update expense
// @route   PUT /api/expenses/:id
// @access  Private
const updateExpense = async (req, res, next) => {
    try {
        console.log('=== UPDATE EXPENSE DEBUG ===');
        console.log('Expense ID:', req.params.id);
        console.log('User ID:', req.user._id);
        console.log('Request body:', JSON.stringify(req.body, null, 2));

        const {
            description,
            amount,
            paidBy,
            splitType,
            splitDetails,
            category,
            date,
            notes,
        } = req.body;

        let expense = await Expense.findById(req.params.id);
        console.log('Expense found:', expense ? 'Yes' : 'No');

        if (!expense) {
            res.status(404);
            throw new Error('Expense not found');
        }

        console.log('Expense createdBy:', expense.createdBy);
        console.log('Expense paidBy:', JSON.stringify(expense.paidBy, null, 2));

        // Get group for recalculating splits
        const group = await Group.findById(expense.group);
        console.log('Group found:', group ? group.name : 'No');

        const isAdmin = group.isAdmin(req.user._id);
        console.log('Is Admin:', isAdmin);

        // Handle both populated and non-populated createdBy field
        const creatorId = expense.createdBy._id ? expense.createdBy._id : expense.createdBy;
        const isCreator = creatorId.toString() === req.user._id.toString();
        console.log('Creator ID:', creatorId);
        console.log('Is Creator:', isCreator);

        // Check if current user is one of the payers
        const isPayer = expense.paidBy.some((p) => {
            const payerId = p.user._id ? p.user._id : p.user;
            return payerId.toString() === req.user._id.toString();
        });
        console.log('Is Payer:', isPayer);

        // Allow creator, admin, or payer to update
        if (!isAdmin && !isCreator && !isPayer) {
            console.log('NOT AUTHORIZED - isAdmin:', isAdmin, 'isCreator:', isCreator, 'isPayer:', isPayer);
            res.status(403);
            throw new Error('Not authorized to update this expense');
        }

        console.log('Authorization passed!');

        const activeMembers = group.getActiveMembers();
        console.log('Active members count:', activeMembers.length);

        // Update fields
        if (description) expense.description = description;
        if (category) expense.category = category;
        if (date) expense.date = date;
        if (notes !== undefined) expense.notes = notes;
        console.log('Basic fields updated');

        // Handle amount and split changes
        if (amount && amount !== expense.amount) {
            console.log('Updating amount from', expense.amount, 'to', amount);
            // Update group total
            group.totalExpenses = group.totalExpenses - expense.amount + amount;
            await group.save();

            expense.amount = amount;

            // Recalculate splits
            if (splitType || expense.splitType === 'equal') {
                console.log('Recalculating splits...');
                expense.splitDetails = calculateSplits(
                    amount,
                    splitType || expense.splitType,
                    splitDetails || expense.splitDetails,
                    activeMembers
                );
                console.log('Splits recalculated');
            }
        }

        if (paidBy) {
            expense.paidBy = Array.isArray(paidBy) ? paidBy : [{ user: paidBy, amount: expense.amount }];
        }

        if (splitType && splitType !== expense.splitType) {
            expense.splitType = splitType;
            expense.splitDetails = calculateSplits(
                expense.amount,
                splitType,
                splitDetails,
                activeMembers
            );
        }

        // console.log('About to save expense...');
        await expense.save();
        // console.log('Expense saved successfully!');

        // console.log('Populating fields...');
        await expense.populate('paidBy.user', 'name email avatar');
        await expense.populate('splitDetails.user', 'name email avatar');
        await expense.populate('createdBy', 'name email avatar');
        // console.log('Population complete!');

        res.json({
            success: true,
            data: expense,
        });
    } catch (error) {
        console.log('ERROR in updateExpense:', error.message);
        console.log('Error stack:', error.stack);
        next(error);
    }
};

// @desc    Delete expense
// @route   DELETE /api/expenses/:id
// @access  Private
const deleteExpense = async (req, res, next) => {
    try {
        const expense = await Expense.findById(req.params.id);

        if (!expense) {
            res.status(404);
            throw new Error('Expense not found');
        }

        // Verify group membership and authorization
        const group = await Group.findById(expense.group);
        const isAdmin = group.isAdmin(req.user._id);
        const isCreator = expense.createdBy.toString() === req.user._id.toString();

        if (!isAdmin && !isCreator) {
            res.status(403);
            throw new Error('Not authorized to delete this expense');
        }

        // Soft delete
        expense.isDeleted = true;
        expense.deletedAt = new Date();
        expense.deletedBy = req.user._id;
        await expense.save();

        // Notify group members
        const activeMembers = group.getActiveMembers();
        for (const member of activeMembers) {
            const memberId = member.user._id || member.user;
            if (memberId.toString() !== req.user._id.toString()) {
                await createNotification({
                    recipient: memberId,
                    sender: req.user._id,
                    group: group._id,
                    type: 'expense_deleted',
                    title: 'Expense Deleted',
                    message: `${req.user.name} deleted the expense "${expense.description}" from ${group.name}`,
                    data: { groupId: group._id }
                });
            }
        }

        // Update group total
        group.totalExpenses -= expense.amount;
        await group.save();

        res.json({
            success: true,
            message: 'Expense deleted successfully',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Add comment to expense
// @route   POST /api/expenses/:id/comments
// @access  Private
const addComment = async (req, res, next) => {
    try {
        const { text } = req.body;

        const expense = await Expense.findById(req.params.id);

        if (!expense) {
            res.status(404);
            throw new Error('Expense not found');
        }

        // Verify membership
        const group = await Group.findById(expense.group);
        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized');
        }

        expense.comments.push({
            user: req.user._id,
            text,
        });

        await expense.save();
        await expense.populate('comments.user', 'name email avatar');

        res.json({
            success: true,
            data: expense.comments,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Upload receipt
// @route   POST /api/expenses/:id/receipt
// @access  Private
const uploadReceipt = async (req, res, next) => {
    try {
        if (!req.file) {
            res.status(400);
            throw new Error('Please upload a file');
        }

        const expense = await Expense.findById(req.params.id);

        if (!expense) {
            res.status(404);
            throw new Error('Expense not found');
        }

        expense.receipt = `/uploads/${req.file.filename}`;
        await expense.save();

        res.json({
            success: true,
            data: {
                receipt: expense.receipt,
            },
        });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    createExpense,
    getGroupExpenses,
    getExpense,
    updateExpense,
    deleteExpense,
    addComment,
    uploadReceipt,
};
