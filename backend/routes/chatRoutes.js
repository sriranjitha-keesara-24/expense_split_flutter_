const express = require('express');
const router = express.Router();
const { getGroupMessages } = require('../controllers/chatController');
const { protect } = require('../middleware/auth');


router.get('/:groupId/messages', protect, getGroupMessages);

module.exports = router;

