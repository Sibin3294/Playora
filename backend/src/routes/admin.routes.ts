import { Router } from 'express';
import * as adminController from '../controllers/admin.controller';
import { requireAdmin } from '../middleware/adminAuth';

const router = Router();

router.post('/login', adminController.login);

router.use(requireAdmin);
router.get('/overview', adminController.overview);
router.get('/users', adminController.listUsers);
router.patch('/users/:userId', adminController.updateUser);
router.delete('/users/:userId', adminController.deleteUser);
router.get('/catalog', adminController.getCatalog);
router.put('/catalog/sports-face-puzzles', adminController.replaceSportsFacePuzzles);
router.put('/catalog/hub-categories', adminController.replaceHubCategories);
router.put('/catalog/hunt-levels', adminController.replaceHuntLevels);
router.put('/catalog/trump-config', adminController.replaceTrumpConfig);
router.put('/catalog/national-teams', adminController.replaceNationalTeams);
router.post('/catalog/national-teams/sync', adminController.syncNationalTeams);
router.put('/catalog/ipl-teams', adminController.replaceIplTeams);
router.post('/catalog/ipl-teams/sync', adminController.syncIplTeams);
router.put('/catalog/venues', adminController.replaceVenues);

export default router;
