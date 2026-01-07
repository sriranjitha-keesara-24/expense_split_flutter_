const express = require('express');
const router = express.Router();
const {
    register,
    login,
    getMe,
    updatePassword,
    forgotPassword,
} = require('../controllers/authController');
const { protect } = require('../middleware/auth');
const { userValidation, validate } = require('../middleware/validation');

// Public routes
router.post('/register', userValidation.register, validate, register);
router.post('/login', userValidation.login, validate, login);
router.post('/forgot-password', forgotPassword);

// Protected routes
router.get('/me', protect, getMe);
router.put('/password', protect, updatePassword);

module.exports = router;
