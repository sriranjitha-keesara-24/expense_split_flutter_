const express = require('express');
const router = express.Router();
const {
    getOverview,
    getCategoryBreakdown,
    getTrends,
    getIndividualVsGroup,
    getExportData,
    getRecurringExpenses,
} = require('../controllers/analyticsController');
const { protect } = require('../middleware/auth');

// All routes are protected
router.use(protect);

router.get('/overview', getOverview);
router.get('/categories', getCategoryBreakdown);
router.get('/trends', getTrends);
router.get('/individual-vs-group', getIndividualVsGroup);
router.get('/export', getExportData);
router.get('/recurring', getRecurringExpenses);

module.exports = router;
