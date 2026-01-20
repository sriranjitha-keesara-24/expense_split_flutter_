const mongoose = require('mongoose');

const splitDetailSchema = new mongoose.Schema({
    user: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
    },
    amount: {
        type: Number,
        required: true,
        min: 0,
    },
    percentage: {
        type: Number,
        min: 0,
        max: 100,
    },
    shares: {
        type: Number,
        min: 0,
    },
    isPaid: {
        type: Boolean,
        default: false,
    },
});

const paidBySchema = new mongoose.Schema({
    user: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
    },
    amount: {
        type: Number,
        required: true,
        min: 0,
    },
});

const commentSchema = new mongoose.Schema({
    user: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
    },
    text: {
        type: String,
        required: true,
        maxlength: 500,
    },
    createdAt: {
        type: Date,
        default: Date.now,
    },
});

const expenseSchema = new mongoose.Schema(
    {
        description: {
            type: String,
            required: [true, 'Description is required'],
            trim: true,
            maxlength: [200, 'Description cannot exceed 200 characters'],
        },
        amount: {
            type: Number,
            required: [true, 'Amount is required'],
            min: [0.01, 'Amount must be greater than 0'],
        },
        currency: {
            type: String,
            enum: ['USD', 'EUR', 'GBP', 'INR', 'AUD', 'CAD'],
            default: 'USD',
        },
        group: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Group',
            required: true,
        },
        createdBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
        paidBy: [paidBySchema],
        splitType: {
            type: String,
            enum: ['equal', 'unequal', 'percentage', 'shares', 'item'],
            default: 'equal',
        },
        splitDetails: [splitDetailSchema],
        category: {
            type: String,
            enum: [
                'food',
                'transport',
                'accommodation',
                'entertainment',
                'shopping',
                'utilities',
                'healthcare',
                'other',
            ],
            default: 'other',
        },
        date: {
            type: Date,
            default: Date.now,
        },
        receipt: {
            type: String,
            default: '',
        },
        notes: {
            type: String,
            maxlength: 1000,
        },
        comments: [commentSchema],
        isRecurring: {
            type: Boolean,
            default: false,
        },
        recurringPattern: {
            frequency: {
                type: String,
                enum: ['daily', 'weekly', 'monthly', 'yearly'],
            },
            endDate: Date,
            nextDueDate: Date,
        },
        status: {
            type: String,
            enum: ['pending', 'approved', 'rejected', 'settled'],
            default: 'approved',
        },
        approvedBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
        },
        isDeleted: {
            type: Boolean,
            default: false,
        },
        deletedAt: {
            type: Date,
        },
        deletedBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
        },
    },
    {
        timestamps: true,
    }
);

// Indexes
expenseSchema.index({ group: 1, date: -1 });
expenseSchema.index({ createdBy: 1 });
expenseSchema.index({ 'paidBy.user': 1 });
expenseSchema.index({ 'splitDetails.user': 1 });

// Calculate total paid
expenseSchema.methods.getTotalPaid = function () {
    return this.paidBy.reduce((sum, p) => sum + p.amount, 0);
};

// Get user's share
expenseSchema.methods.getUserShare = function (userId) {
    const detail = this.splitDetails.find(
        (d) => {
            const dUserId = d.user._id ? d.user._id.toString() : d.user.toString();
            return dUserId === userId.toString();
        }
    );
    return detail ? detail.amount : 0;
};

// Get user's paid amount
expenseSchema.methods.getUserPaidAmount = function (userId) {
    const paid = this.paidBy.find(
        (p) => {
            const pUserId = p.user._id ? p.user._id.toString() : p.user.toString();
            return pUserId === userId.toString();
        }
    );
    return paid ? paid.amount : 0;
};

module.exports = mongoose.model('Expense', expenseSchema);
