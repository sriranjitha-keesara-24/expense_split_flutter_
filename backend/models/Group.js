const mongoose = require('mongoose');

const memberSchema = new mongoose.Schema({
    user: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
    },
    role: {
        type: String,
        enum: ['admin', 'member'],
        default: 'member',
    },
    joinedAt: {
        type: Date,
        default: Date.now,
    },
    isActive: {
        type: Boolean,
        default: true,
    },
    lastViewed: {
        type: Date,
        default: Date.now,
    },
});

const groupSchema = new mongoose.Schema(
    {
        name: {
            type: String,
            required: [true, 'Group name is required'],
            trim: true,
            minlength: [2, 'Group name must be at least 2 characters'],
            maxlength: [100, 'Group name cannot exceed 100 characters'],
        },
        description: {
            type: String,
            trim: true,
            maxlength: [500, 'Description cannot exceed 500 characters'],
        },
        image: {
            type: String,
            default: '',
        },
        createdBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'User',
            required: true,
        },
        members: [memberSchema],
        settings: {
            currency: {
                type: String,
                enum: ['USD', 'EUR', 'GBP', 'INR', 'AUD', 'CAD'],
                default: 'USD',
            },
            defaultSplitType: {
                type: String,
                enum: ['equal', 'unequal', 'percentage', 'shares'],
                default: 'equal',
            },
            simplifyDebts: {
                type: Boolean,
                default: true,
            },
        },
        category: {
            type: String,
            enum: ['trip', 'home', 'couple', 'other'],
            default: 'other',
        },
        isArchived: {
            type: Boolean,
            default: false,
        },
        archivedAt: {
            type: Date,
        },
        totalExpenses: {
            type: Number,
            default: 0,
        },
        budget: {
            type: Number,
            default: 0,
            min: [0, 'Budget cannot be negative'],
        },
    },
    {
        timestamps: true,
    }
);

// Index for faster queries
groupSchema.index({ 'members.user': 1 });
groupSchema.index({ createdBy: 1 });

// Check if user is a member
groupSchema.methods.isMember = function (userId) {
    return this.members.some((member) => {
        // Handle both populated and non-populated user field
        const memberId = member.user._id ? member.user._id : member.user;
        return memberId.toString() === userId.toString() && member.isActive;
    });
};

// Check if user is admin
groupSchema.methods.isAdmin = function (userId) {
    return this.members.some((member) => {
        // Handle both populated and non-populated user field
        const memberId = member.user._id ? member.user._id : member.user;
        return (
            memberId.toString() === userId.toString() &&
            member.role === 'admin' &&
            member.isActive
        );
    });
};

// Get active members
groupSchema.methods.getActiveMembers = function () {
    return this.members.filter((member) => member.isActive);
};

module.exports = mongoose.model('Group', groupSchema);
