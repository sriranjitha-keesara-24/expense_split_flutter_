const express = require('express');
const router = express.Router();
const {
    getOverview,
    getCategoryBreakdown,
    getMonthlyTrends,
    getExportData,
    getRecurringExpenses,
} = require('../controllers/analyticsController');
const { protect } = require('../middleware/auth');

// All routes are protected
router.use(protect);

router.get('/overview', getOverview);
router.get('/categories', getCategoryBreakdown);
router.get('/monthly', getMonthlyTrends);
router.get('/export', getExportData);
router.get('/recurring', getRecurringExpenses);

module.exports = router;
