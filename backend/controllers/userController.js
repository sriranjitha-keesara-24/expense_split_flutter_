const User = require('../models/User');
const { createNotification } = require('./notificationController');

// @desc    Get user profile
// @route   GET /api/users/:id
// @access  Private
const getUserProfile = async (req, res, next) => {
    try {
        const user = await User.findById(req.params.id)
            .select('-password')
            .populate('friends', 'name email avatar');

        if (!user) {
            res.status(404);
            throw new Error('User not found');
        }

        res.json({
            success: true,
            data: user.getPublicProfile(),
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Update user profile
// @route   PUT /api/users/profile
// @access  Private
const updateProfile = async (req, res, next) => {
    try {
        const { name, phone, avatar, settings } = req.body;

        const user = await User.findById(req.user._id);

        if (name) user.name = name;
        if (phone) user.phone = phone;
        if (avatar) user.avatar = avatar;
        if (settings) {
            // Deep merge settings to preserve nested objects
            if (settings.privacy) {
                user.settings.privacy = {
                    ...user.settings.privacy,
                    ...settings.privacy
                };
            }
            if (settings.notifications) {
                user.settings.notifications = {
                    ...user.settings.notifications,
                    ...settings.notifications
                };
            }
            if (settings.currency) {
                user.settings.currency = settings.currency;
            }
        }

        const updatedUser = await user.save();

        res.json({
            success: true,
            data: {
                id: updatedUser._id,
                name: updatedUser.name,
                email: updatedUser.email,
                phone: updatedUser.phone,
                avatar: updatedUser.avatar,
                settings: updatedUser.settings,
            },
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Search users
// @route   GET /api/users/search
// @access  Private
const searchUsers = async (req, res, next) => {
    try {
        const { query } = req.query;

        if (!query || query.length < 2) {
            return res.json({
                success: true,
                data: [],
            });
        }

        const users = await User.find({
            $and: [
                { _id: { $ne: req.user._id } },
                {
                    $or: [
                        { name: { $regex: query, $options: 'i' } },
                        { email: { $regex: query, $options: 'i' } },
                    ],
                },
            ],
        })
            .select('name email avatar')
            .limit(10);

        res.json({
            success: true,
            data: users,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Send friend request
// @route   POST /api/users/friends/request
// @access  Private
const sendFriendRequest = async (req, res, next) => {
    try {
        const { userId } = req.body;

        if (userId === req.user._id.toString()) {
            res.status(400);
            throw new Error('Cannot send friend request to yourself');
        }

        const targetUser = await User.findById(userId);

        if (!targetUser) {
            res.status(404);
            throw new Error('User not found');
        }

        // Check if already friends
        if (req.user.friends.includes(userId)) {
            res.status(400);
            throw new Error('Already friends with this user');
        }

        // Check if request already exists
        const existingRequest = targetUser.friendRequests.find(
            (fr) => fr.from.toString() === req.user._id.toString()
        );

        if (existingRequest) {
            res.status(400);
            throw new Error('Friend request already sent');
        }

        // Add friend request
        targetUser.friendRequests.push({
            from: req.user._id,
            status: 'pending',
        });

        await targetUser.save();

        // Send notification
        await createNotification({
            recipient: userId,
            sender: req.user._id,
            type: 'friend_request_received',
            title: 'New Friend Request',
            message: `${req.user.name} sent you a friend request`,
        });

        res.json({
            success: true,
            message: 'Friend request sent successfully',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Accept/Reject friend request
// @route   PUT /api/users/friends/request/:requestId
// @access  Private
const respondToFriendRequest = async (req, res, next) => {
    try {
        const { requestId } = req.params;
        const { action } = req.body; // 'accept' or 'reject'

        const user = await User.findById(req.user._id);
        const requestIndex = user.friendRequests.findIndex(
            (r) => r._id.toString() === requestId
        );

        if (requestIndex === -1) {
            res.status(404);
            throw new Error('Friend request not found');
        }

        const request = user.friendRequests[requestIndex];

        if (action === 'accept') {
            // Add to friends list for both users
            user.friends.push(request.from);
            await User.findByIdAndUpdate(request.from, {
                $push: { friends: req.user._id },
            });

            request.status = 'accepted';

            // Send notification
            await createNotification({
                recipient: request.from,
                sender: req.user._id,
                type: 'friend_request_accepted',
                title: 'Friend Request Accepted',
                message: `${req.user.name} accepted your friend request`,
            });
        } else {
            request.status = 'rejected';
        }

        // Remove the request
        user.friendRequests.splice(requestIndex, 1);
        await user.save();

        res.json({
            success: true,
            message: `Friend request ${action}ed`,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get friend requests
// @route   GET /api/users/friends/requests
// @access  Private
const getFriendRequests = async (req, res, next) => {
    try {
        const user = await User.findById(req.user._id).populate(
            'friendRequests.from',
            'name email avatar'
        );

        const pendingRequests = user.friendRequests.filter(
            (r) => r.status === 'pending'
        );

        res.json({
            success: true,
            data: pendingRequests,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Get friends list
// @route   GET /api/users/friends
// @access  Private
const getFriends = async (req, res, next) => {
    try {
        const user = await User.findById(req.user._id).populate(
            'friends',
            'name email avatar'
        );

        res.json({
            success: true,
            data: user.friends,
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Remove friend
// @route   DELETE /api/users/friends/:friendId
// @access  Private
const removeFriend = async (req, res, next) => {
    try {
        const { id: friendId } = req.params;

        // Remove from both users
        await User.findByIdAndUpdate(req.user._id, {
            $pull: { friends: friendId },
        });

        await User.findByIdAndUpdate(friendId, {
            $pull: { friends: req.user._id },
        });

        const friend = await User.findById(friendId);
        if (friend) {
            await createNotification({
                recipient: friendId,
                sender: req.user._id,
                type: 'friend_removed',
                title: 'Friend Removed',
                message: `${req.user.name} removed you from their friends`,
            });
        }

        res.json({
            success: true,
            message: 'Friend removed successfully',
        });
    } catch (error) {
        next(error);
    }
};

// @desc    Delete user account
// @route   DELETE /api/users/account
// @access  Private
const deleteAccount = async (req, res, next) => {
    try {
        const { password } = req.body;

        // Get user with password for verification
        const user = await User.findById(req.user._id).select('+password');

        if (!user) {
            res.status(404);
            throw new Error('User not found');
        }

        // Verify password before deletion
        if (!(await user.matchPassword(password))) {
            res.status(400);
            throw new Error('Password is incorrect');
        }

        // Remove user from all friends lists
        await User.updateMany(
            { friends: req.user._id },
            { $pull: { friends: req.user._id } }
        );

        // Remove friend requests from/to user
        await User.updateMany(
            { 'friendRequests.from': req.user._id },
            { $pull: { friendRequests: { from: req.user._id } } }
        );

        // Delete the user
        await User.findByIdAndDelete(req.user._id);

        res.json({
            success: true,
            message: 'Account deleted successfully',
        });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    getUserProfile,
    updateProfile,
    searchUsers,
    sendFriendRequest,
    respondToFriendRequest,
    getFriendRequests,
    getFriends,
    removeFriend,
    deleteAccount,
};

