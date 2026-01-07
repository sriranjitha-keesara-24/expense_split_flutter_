const express = require('express');
const router = express.Router();
const {
    getUserProfile,
    updateProfile,
    searchUsers,
    sendFriendRequest,
    respondToFriendRequest,
    getFriendRequests,
    getFriends,
    removeFriend,
    deleteAccount,
} = require('../controllers/userController');
const { protect } = require('../middleware/auth');
const { userValidation, validate, mongoIdValidation } = require('../middleware/validation');
const upload = require('../middleware/upload');

// All routes are protected
router.use(protect);

// Profile routes
router.get('/search', searchUsers);
router.get('/profile/:id', mongoIdValidation, validate, getUserProfile);
router.put('/profile', userValidation.updateProfile, validate, updateProfile);
router.delete('/account', deleteAccount);
router.post('/profile/avatar', upload.single('avatar'), (req, res) => {
    if (!req.file) {
        return res.status(400).json({ success: false, message: 'No file uploaded' });
    }
    res.json({
        success: true,
        data: { avatar: `/uploads/${req.file.filename}` },
    });
});

// Friend routes
router.get('/friends', getFriends);
router.get('/friends/requests', getFriendRequests);
router.post('/friends/request', sendFriendRequest);
router.put('/friends/request/:requestId', respondToFriendRequest);
router.delete('/friends/:friendId', mongoIdValidation, validate, removeFriend);

module.exports = router;

