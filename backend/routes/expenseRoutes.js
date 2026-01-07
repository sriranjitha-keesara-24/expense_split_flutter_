const express = require('express');
const router = express.Router();
const {
    createExpense,
    getGroupExpenses,
    getExpense,
    updateExpense,
    deleteExpense,
    addComment,
    uploadReceipt,
} = require('../controllers/expenseController');
const { protect } = require('../middleware/auth');
const { expenseValidation, validate, mongoIdValidation } = require('../middleware/validation');
const upload = require('../middleware/upload');

// All routes are protected
router.use(protect);

// Expense CRUD
router.post('/', expenseValidation.create, validate, createExpense);
router.get('/group/:groupId', getGroupExpenses);

router.route('/:id')
    .get(mongoIdValidation, validate, getExpense)
    .put(mongoIdValidation, expenseValidation.update, validate, updateExpense)
    .delete(mongoIdValidation, validate, deleteExpense);

// Comments
router.post('/:id/comments', mongoIdValidation, validate, addComment);

// Receipt upload
router.post('/:id/receipt', mongoIdValidation, validate, upload.single('receipt'), uploadReceipt);

module.exports = router;
