const mongoose = require('mongoose');

const settlementSchema = new mongoose.Schema(
    {
        group: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Group',
            required: true,
        },
        payer: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
        payee: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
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
        status: {
            type: String,
            enum: ['pending', 'completed', 'cancelled'],
            default: 'completed',
        },
        paymentMethod: {
            type: String,
            enum: ['cash', 'bank_transfer', 'upi', 'paypal', 'venmo', 'other'],
            default: 'other',
        },
        notes: {
            type: String,
            maxlength: 500,
        },
        settledAt: {
            type: Date,
            default: Date.now,
        },
        createdBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
    },
    {
        timestamps: true,
    }
);

// Indexes
settlementSchema.index({ group: 1, settledAt: -1 });
settlementSchema.index({ payer: 1 });
settlementSchema.index({ payee: 1 });

module.exports = mongoose.model('Settlement', settlementSchema);
