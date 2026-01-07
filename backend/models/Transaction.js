const mongoose = require('mongoose');

const transactionSchema = new mongoose.Schema(
    {
        type: {
            type: String,
            enum: ['expense', 'settlement', 'adjustment'],
            required: true,
        },
        group: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Group',
            required: true,
        },
        expense: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Expense',
        },
        settlement: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Settlement',
        },
        fromUser: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
        toUser: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
        amount: {
            type: Number,
            required: true,
        },
        currency: {
            type: String,
            enum: ['USD', 'EUR', 'GBP', 'INR', 'AUD', 'CAD'],
            default: 'USD',
        },
        description: {
            type: String,
            required: true,
        },
        balanceAfter: {
            fromUser: Number,
            toUser: Number,
        },
    },
    {
        timestamps: true,
    }
);

// Indexes
transactionSchema.index({ group: 1, createdAt: -1 });
transactionSchema.index({ fromUser: 1 });
transactionSchema.index({ toUser: 1 });

module.exports = mongoose.model('Transaction', transactionSchema);
