const express = require('express');
const router = express.Router();
const {
    getGroupBalances,
    getSimplifiedSettlements,
    createSettlement,
    deleteSettlement,
    getGroupSettlements,
    getUserOverallBalance,
    getTransactionHistory,
} = require('../controllers/settlementController');
const { protect } = require('../middleware/auth');
const { settlementValidation, validate, mongoIdValidation } = require('../middleware/validation');

// All routes are protected
router.use(protect);

// User balance
router.get('/user/balance', getUserOverallBalance);

// Transaction history
router.get('/transactions', getTransactionHistory);

// Group balances and settlements
router.get('/group/:groupId/balances', getGroupBalances);
router.get('/group/:groupId/simplified', getSimplifiedSettlements);
router.get('/group/:groupId', getGroupSettlements);

// Create settlement
router.post('/', settlementValidation.create, validate, createSettlement);

// Delete settlement
router.delete('/:id', deleteSettlement);

module.exports = router;
