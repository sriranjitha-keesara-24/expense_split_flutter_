const express = require('express');
const router = express.Router();
const {
    createGroup,
    getGroups,
    getGroup,
    updateGroup,
    addMember,
    removeMember,
    updateMemberRole,
    archiveGroup,
    unarchiveGroup,
    deleteGroup,
} = require('../controllers/groupController');
const { protect } = require('../middleware/auth');
const { groupValidation, validate, mongoIdValidation } = require('../middleware/validation');

// All routes are protected
router.use(protect);

// Group CRUD
router.route('/')
    .get(getGroups)
    .post(groupValidation.create, validate, createGroup);

router.route('/:id')
    .get(mongoIdValidation, validate, getGroup)
    .put(mongoIdValidation, validate, updateGroup)
    .delete(mongoIdValidation, validate, deleteGroup);

// Member management
router.post('/:id/members', mongoIdValidation, groupValidation.addMember, validate, addMember);
router.delete('/:id/members/:memberId', removeMember);
router.put('/:id/members/:memberId/role', updateMemberRole);

// Archive/Unarchive
router.put('/:id/archive', mongoIdValidation, validate, archiveGroup);
router.put('/:id/unarchive', mongoIdValidation, validate, unarchiveGroup);

module.exports = router;
