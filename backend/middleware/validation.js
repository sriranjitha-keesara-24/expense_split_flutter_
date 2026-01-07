const { body, param, query, validationResult } = require('express-validator');

// Handle validation errors
const validate = (req, res, next) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({
            success: false,
            errors: errors.array().map((err) => ({
                field: err.path,
                message: err.msg,
            })),
        });
    }
    next();
};

// User validation rules
const userValidation = {
    register: [
        body('name')
            .trim()
            .notEmpty()
            .withMessage('Name is required')
            .isLength({ min: 2, max: 50 })
            .withMessage('Name must be between 2 and 50 characters'),
        body('email')
            .trim()
            .notEmpty()
            .withMessage('Email is required')
            .isEmail()
            .withMessage('Please enter a valid email')
            .normalizeEmail(),
        body('password')
            .notEmpty()
            .withMessage('Password is required')
            .isLength({ min: 6 })
            .withMessage('Password must be at least 6 characters'),
        body('phone')
            .optional()
            .isMobilePhone()
            .withMessage('Please enter a valid phone number'),
    ],
    login: [
        body('email')
            .trim()
            .notEmpty()
            .withMessage('Email is required')
            .isEmail()
            .withMessage('Please enter a valid email'),
        body('password').notEmpty().withMessage('Password is required'),
    ],
    updateProfile: [
        body('name')
            .optional()
            .trim()
            .isLength({ min: 2, max: 50 })
            .withMessage('Name must be between 2 and 50 characters'),
        body('phone')
            .optional()
            .isMobilePhone()
            .withMessage('Please enter a valid phone number'),
    ],
};

// Group validation rules
const groupValidation = {
    create: [
        body('name')
            .trim()
            .notEmpty()
            .withMessage('Group name is required')
            .isLength({ min: 2, max: 100 })
            .withMessage('Group name must be between 2 and 100 characters'),
        body('description')
            .optional()
            .trim()
            .isLength({ max: 500 })
            .withMessage('Description cannot exceed 500 characters'),
        body('currency')
            .optional()
            .isIn(['USD', 'EUR', 'GBP', 'INR', 'AUD', 'CAD'])
            .withMessage('Invalid currency'),
        body('defaultSplitType')
            .optional()
            .isIn(['equal', 'unequal', 'percentage', 'shares'])
            .withMessage('Invalid split type'),
    ],
    addMember: [
        body('userId')
            .notEmpty()
            .withMessage('User ID is required')
            .isMongoId()
            .withMessage('Invalid user ID'),
        body('role')
            .optional()
            .isIn(['admin', 'member'])
            .withMessage('Role must be admin or member'),
    ],
};

// Expense validation rules
const expenseValidation = {
    create: [
        body('description')
            .trim()
            .notEmpty()
            .withMessage('Description is required')
            .isLength({ max: 200 })
            .withMessage('Description cannot exceed 200 characters'),
        body('amount')
            .notEmpty()
            .withMessage('Amount is required')
            .isFloat({ min: 0.01 })
            .withMessage('Amount must be greater than 0'),
        body('groupId')
            .notEmpty()
            .withMessage('Group ID is required')
            .isMongoId()
            .withMessage('Invalid group ID'),
        body('paidBy')
            .notEmpty()
            .withMessage('Paid by user ID is required'),
        body('splitType')
            .optional()
            .isIn(['equal', 'unequal', 'percentage', 'shares', 'item'])
            .withMessage('Invalid split type'),
        body('category')
            .optional()
            .isIn([
                'food',
                'transport',
                'accommodation',
                'entertainment',
                'shopping',
                'utilities',
                'healthcare',
                'other',
            ])
            .withMessage('Invalid category'),
        body('date')
            .optional()
            .isISO8601()
            .withMessage('Invalid date format'),
    ],
    update: [
        body('description')
            .optional()
            .trim()
            .isLength({ max: 200 })
            .withMessage('Description cannot exceed 200 characters'),
        body('amount')
            .optional()
            .isFloat({ min: 0.01 })
            .withMessage('Amount must be greater than 0'),
    ],
};

// Settlement validation rules
const settlementValidation = {
    create: [
        body('groupId')
            .notEmpty()
            .withMessage('Group ID is required')
            .isMongoId()
            .withMessage('Invalid group ID'),
        body('payerId')
            .notEmpty()
            .withMessage('Payer ID is required')
            .isMongoId()
            .withMessage('Invalid payer ID'),
        body('payeeId')
            .notEmpty()
            .withMessage('Payee ID is required')
            .isMongoId()
            .withMessage('Invalid payee ID'),
        body('amount')
            .notEmpty()
            .withMessage('Amount is required')
            .isFloat({ min: 0.01 })
            .withMessage('Amount must be greater than 0'),
    ],
};

// MongoDB ObjectId validation
const mongoIdValidation = [
    param('id').isMongoId().withMessage('Invalid ID format'),
];

module.exports = {
    validate,
    userValidation,
    groupValidation,
    expenseValidation,
    settlementValidation,
    mongoIdValidation,
};
