const Message = require('../models/Message');
const Group = require('../models/Group');

const getGroupMessages = async (req, res, next) => {
    try {
        const { groupId } = req.params;
        const { page = 1, limit = 50 } = req.query;

        // Check if user is member of group
        const group = await Group.findById(groupId);
        if (!group) {
            return res.status(404).json({
                success: false,
                message: 'Group not found'
            });
        }

        const isMember = group.members.some(
            member => member.user.toString() === req.user.id
        );

        if (!isMember) {
            return res.status(403).json({
                success: false,
                message: 'Not authorized to view messages for this group'
            });
        }

        const messages = await Message.find({ group: groupId })
            .sort({ timestamp: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit))
            .populate('sender', 'name email')
            .populate('relatedId'); // Populate expense or settlement if exists

        res.status(200).json({
            success: true,
            data: messages.reverse(), // Send oldest first for chat UI
            pagination: {
                page: parseInt(page),
                limit: parseInt(limit)
            }
        });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    getGroupMessages
};
