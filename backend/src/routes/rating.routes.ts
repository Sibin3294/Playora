import { Router } from 'express';
import * as ratingController from '../controllers/rating.controller';

const router = Router();

router.get('/summary', ratingController.getSummaries);
router.get('/:categoryId', ratingController.getCategoryRatings);
router.post('/', ratingController.postRating);

export default router;
