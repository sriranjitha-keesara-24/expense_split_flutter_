const Group = require('../models/Group');
const User = require('../models/User');
const Message = require('../models/Message');
const { createNotification } = require('./notificationController');


// @desc    Create a new group
// @route   POST /api/groups
// @access  Private
const createGroup = async (req, res, next) => {
    try {
        const { name, description, category, settings, members, budget } = req.body;

        // Create group with creator as admin
        const group = await Group.create({
            name,
            description,
            category,
            settings,
            budget: budget || 0,
            createdBy: req.user._id,
            members: [
                {
                    user: req.user._id,
                    role: 'admin',
                },
            ],
        });

        // Add other members if provided
        if (members && members.length > 0) {
            for (const memberId of members) {
                if (memberId !== req.user._id.toString()) {
                    group.members.push({
                        user: memberId,
                        role: 'member',
                    });
                }
            }
            await group.save();
        }

        // Notify invited members
        if (members && members.length > 0) {
            for (const memberId of members) {
                if (memberId !== req.user._id.toString()) {
                    await createNotification({
                        recipient: memberId,
                        sender: req.user._id,
                        group: group._id,
                        type: 'group_added',
                        title: 'Added to New Group',
                        message: `${req.user.name} added you to the group "${name}"`,
                        data: { groupId: group._id },
                    });
                }
            }
        }

        // Populate members
        await group.populate('members.user', 'name email avatar');

        res.status(201).json({
            success: true,
            data: group,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get all groups for current user
// @route   GET /api/groups
// @access  Private
const getGroups = async (req, res, next) => {
    try {
        const { archived } = req.query;

        // Use $elemMatch to ensure BOTH user AND isActive are checked on the SAME member
        const groups = await Group.find({
            members: {
                $elemMatch: {
                    user: req.user._id,
                    isActive: true,
                },
            },
            isArchived: archived === 'true',
        })
            .populate('members.user', 'name email avatar')
            .populate('createdBy', 'name email avatar')
            .sort({ updatedAt: -1 });

        const groupsWithUnread = await Promise.all(groups.map(async (group) => {
            const member = group.members.find(
                (m) => (m.user._id || m.user).toString() === req.user._id.toString()
            );

            let unreadCount = 0;
            if (member && member.lastViewed) {
                unreadCount = await Message.countDocuments({
                    group: group._id,
                    timestamp: { $gt: member.lastViewed }
                });
            } else if (member) {
                // If no lastViewed (legacy), count all? Or specific date? 
                // Let's assume 0 or count all if strictly needed. 
                // For now, default to 0 to avoid massive numbers on legacy
                unreadCount = 0;
            }

            return {
                ...group.toObject(),
                unreadCount
            };
        }));

        res.json({
            success: true,
            count: groupsWithUnread.length,
            data: groupsWithUnread,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get single group
// @route   GET /api/groups/:id
// @access  Private
const getGroup = async (req, res, next) => {
    try {
        const group = await Group.findById(req.params.id)
            .populate('members.user', 'name email avatar')
            .populate('createdBy', 'name email avatar');

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        // Check if user is a member
        if (!group.isMember(req.user._id)) {
            res.status(403);
            throw new Error('Not authorized to access this group');
        }

        res.json({
            success: true,
            data: group,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Update group
// @route   PUT /api/groups/:id
// @access  Private (Admin only)
const updateGroup = async (req, res, next) => {
    try {
        const { name, description, category, settings, image, budget } = req.body;

        let group = await Group.findById(req.params.id);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        // Check if user is admin
        if (!group.isAdmin(req.user._id)) {
            res.status(403);
            throw new Error('Only admins can update group settings');
        }

        if (name) group.name = name;
        if (description !== undefined) group.description = description;
        if (category) group.category = category;
        if (image) group.image = image;
        if (budget !== undefined) group.budget = budget;
        if (settings) {
            group.settings = { ...group.settings, ...settings };
        }

        await group.save();
        await group.populate('members.user', 'name email avatar');

        res.json({
            success: true,
            data: group,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Add member to group
// @route   POST /api/groups/:id/members
// @access  Private (Admin only)
const addMember = async (req, res, next) => {
    try {
        const { userId, role = 'member' } = req.body;

        const group = await Group.findById(req.params.id);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        // Check if user is admin
        if (!group.isAdmin(req.user._id)) {
            res.status(403);
            throw new Error('Only admins can add members');
        }

        // Check if user exists
        const user = await User.findById(userId);
        if (!user) {
            res.status(404);
            throw new Error('User not found');
        }

        // Check if already a member
        const existingMember = group.members.find(
            (m) => m.user.toString() === userId
        );

        if (existingMember) {
            if (existingMember.isActive) {
                res.status(400);
                throw new Error('User is already a member of this group');
            } else {
                // Reactivate member
                existingMember.isActive = true;
                existingMember.role = role;
            }
        } else {
            group.members.push({
                user: userId,
                role,
            });
        }

        await group.save();
        await group.populate('members.user', 'name email avatar');

        res.json({
            success: true,
            data: group,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Remove member from group
// @route   DELETE /api/groups/:id/members/:memberId
// @access  Private (Admin only or self)
const removeMember = async (req, res, next) => {
    try {
        const { memberId } = req.params;

        const group = await Group.findById(req.params.id);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        const isAdmin = group.isAdmin(req.user._id);
        const isSelf = memberId === req.user._id.toString();

        // Only admin or the member themselves can remove
        if (!isAdmin && !isSelf) {
            res.status(403);
            throw new Error('Not authorized to remove this member');
        }

        // Find member
        const memberIndex = group.members.findIndex(
            (m) => m.user.toString() === memberId
        );

        if (memberIndex === -1) {
            res.status(404);
            throw new Error('Member not found');
        }

        // Check if trying to remove the only admin
        if (group.members[memberIndex].role === 'admin') {
            const adminCount = group.members.filter(
                (m) => m.role === 'admin' && m.isActive
            ).length;

            if (adminCount === 1) {
                res.status(400);
                throw new Error('Cannot remove the only admin. Assign another admin first.');
            }
        }

        // Soft delete - mark as inactive
        group.members[memberIndex].isActive = false;
        await group.save();

        res.json({
            success: true,
            message: 'Member removed successfully',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Update member role
// @route   PUT /api/groups/:id/members/:memberId/role
// @access  Private (Admin only)
const updateMemberRole = async (req, res, next) => {
    try {
        const { memberId } = req.params;
        const { role } = req.body;

        const group = await Group.findById(req.params.id);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isAdmin(req.user._id)) {
            res.status(403);
            throw new Error('Only admins can update member roles');
        }

        const member = group.members.find(
            (m) => m.user.toString() === memberId && m.isActive
        );

        if (!member) {
            res.status(404);
            throw new Error('Member not found');
        }

        // Check if demoting the only admin
        if (member.role === 'admin' && role === 'member') {
            const adminCount = group.members.filter(
                (m) => m.role === 'admin' && m.isActive
            ).length;

            if (adminCount === 1) {
                res.status(400);
                throw new Error('Cannot demote the only admin');
            }
        }

        member.role = role;
        await group.save();

        res.json({
            success: true,
            message: 'Member role updated',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Archive group
// @route   PUT /api/groups/:id/archive
// @access  Private (Admin only)
const archiveGroup = async (req, res, next) => {
    try {
        const group = await Group.findById(req.params.id);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isAdmin(req.user._id)) {
            res.status(403);
            throw new Error('Only admins can archive groups');
        }

        group.isArchived = true;
        group.archivedAt = new Date();
        await group.save();

        res.json({
            success: true,
            message: 'Group archived successfully',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Unarchive group
// @route   PUT /api/groups/:id/unarchive
// @access  Private (Admin only)
const unarchiveGroup = async (req, res, next) => {
    try {
        const group = await Group.findById(req.params.id);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isAdmin(req.user._id)) {
            res.status(403);
            throw new Error('Only admins can unarchive groups');
        }

        group.isArchived = false;
        group.archivedAt = null;
        await group.save();

        res.json({
            success: true,
            message: 'Group unarchived successfully',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Delete group
// @route   DELETE /api/groups/:id
// @access  Private (Admin only)
const deleteGroup = async (req, res, next) => {
    try {
        const group = await Group.findById(req.params.id);

        if (!group) {
            res.status(404);
            throw new Error('Group not found');
        }

        if (!group.isAdmin(req.user._id)) {
            res.status(403);
            throw new Error('Only admins can delete groups');
        }

        // Notify members before deletion
        const activeMembers = group.members.filter(m => m.isActive && (m.user._id || m.user).toString() !== req.user._id.toString());
        for (const member of activeMembers) {
            const memberId = member.user._id || member.user;
            await createNotification({
                recipient: memberId,
                sender: req.user._id,
                group: group._id,
                type: 'group_deleted',
                title: 'Group Deleted',
                message: `${req.user.name} deleted the group "${group.name}"`,
            });
        }

        await Group.findByIdAndDelete(req.params.id);


        res.json({
            success: true,
            message: 'Group deleted successfully',
        });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    createGroup,
    getGroups,
    getGroup,
    updateGroup,
    addMember,
    removeMember,
    updateMemberRole,
    archiveGroup,
    unarchiveGroup,
    deleteGroup,
};
