const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema(
    {
        recipient: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
        sender: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
        group: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Group',
        },
        type: {
            type: String,
            enum: [
                'expense_added',
                'expense_updated',
                'expense_deleted',
                'settlement_added',
                'settlement_deleted',
                'member_added',
                'group_added',
                'group_deleted',
                'payment_reminder',
                'friend_request_received',
                'friend_request_accepted',
                'friend_removed',
            ],
            required: true,
        },
        title: {
            type: String,
            required: true,
        },
        message: {
            type: String,
            required: true,
        },
        isRead: {
            type: Boolean,
            default: false,
        },
        data: {
            type: mongoose.Schema.Types.Mixed, // For item IDs, etc.
        },
    },
    {
        timestamps: true,
    }
);

// Index for performance
notificationSchema.index({ recipient: 1, createdAt: -1 });

module.exports = mongoose.model('Notification', notificationSchema);
