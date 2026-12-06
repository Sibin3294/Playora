import type { Request, Response } from 'express';
import * as ratingService from '../services/rating.service';
import { asyncHandler } from '../middleware/asyncHandler';

export const getSummaries = asyncHandler(async (_req: Request, res: Response) => {
  const summaries = await ratingService.summaries();
  res.json({ summaries });
});

export const getCategoryRatings = asyncHandler(
  async (req: Request, res: Response) => {
    const payload = await ratingService.listForCategory(req.params.categoryId);
    res.json(payload);
  },
);

export const postRating = asyncHandler(async (req: Request, res: Response) => {
  const result = await ratingService.upsertRating(req.body);
  res.status(201).json(result);
});
