import mongoose from 'mongoose';
import { CategoryRating } from '../models/categoryRating.model';
import { Player } from '../models/player.model';
import { AppError } from '../errors/AppError';

function clampStars(stars: unknown): number {
  const value = Number(stars);
  if (!Number.isFinite(value)) {
    throw new AppError(400, 'Stars must be a number from 1 to 5.');
  }
  const clamped = Math.round(value);
  if (clamped < 1 || clamped > 5) {
    throw new AppError(400, 'Stars must be between 1 and 5.');
  }
  return clamped;
}

export async function upsertRating(input: {
  categoryId?: unknown;
  playerId?: unknown;
  stars?: unknown;
}): Promise<{
  categoryId: string;
  average: number;
  count: number;
  rating: {
    id: string;
    playerId: string;
    playerName: string;
    stars: number;
    updatedAt: string;
  };
}> {
  const categoryId = String(input.categoryId || '').trim();
  const playerId = String(input.playerId || '').trim();
  if (!categoryId) throw new AppError(400, 'categoryId is required.');
  if (!mongoose.isValidObjectId(playerId)) {
    throw new AppError(400, 'A valid playerId is required to rate.');
  }

  const player = await Player.findById(playerId);
  if (!player) throw new AppError(404, 'Player not found.');

  const stars = clampStars(input.stars);
  const playerName =
    (player.name && player.name.trim()) ||
    (player.email ? player.email.split('@')[0] : 'Player');

  const rating = await CategoryRating.findOneAndUpdate(
    { categoryId, playerId: player._id },
    { categoryId, playerId: player._id, playerName, stars },
    { upsert: true, new: true, setDefaultsOnInsert: true },
  );

  const summary = await summaryFor(categoryId);
  return {
    categoryId,
    average: summary.average,
    count: summary.count,
    rating: {
      id: String(rating!._id),
      playerId: String(rating!.playerId),
      playerName: rating!.playerName,
      stars: rating!.stars,
      updatedAt: rating!.updatedAt.toISOString(),
    },
  };
}

export async function summaryFor(categoryId: string): Promise<{
  categoryId: string;
  average: number;
  count: number;
}> {
  const rows = await CategoryRating.aggregate<{
    _id: string;
    sum: number;
    count: number;
  }>([
    { $match: { categoryId } },
    {
      $group: {
        _id: '$categoryId',
        sum: { $sum: '$stars' },
        count: { $sum: 1 },
      },
    },
  ]);

  const row = rows[0];
  if (!row || row.count <= 0) {
    return { categoryId, average: 0, count: 0 };
  }
  return {
    categoryId,
    average: row.sum / row.count,
    count: row.count,
  };
}

export async function summaries(): Promise<
  Array<{ categoryId: string; average: number; count: number }>
> {
  const rows = await CategoryRating.aggregate<{
    _id: string;
    sum: number;
    count: number;
  }>([
    {
      $group: {
        _id: '$categoryId',
        sum: { $sum: '$stars' },
        count: { $sum: 1 },
      },
    },
  ]);

  return rows.map((row) => ({
    categoryId: row._id,
    average: row.count > 0 ? row.sum / row.count : 0,
    count: row.count,
  }));
}

export async function listForCategory(categoryId: string): Promise<{
  categoryId: string;
  average: number;
  count: number;
  ratings: Array<{
    id: string;
    playerId: string;
    playerName: string;
    stars: number;
    updatedAt: string;
  }>;
}> {
  const id = String(categoryId || '').trim();
  if (!id) throw new AppError(400, 'categoryId is required.');

  const ratings = await CategoryRating.find({ categoryId: id })
    .sort({ updatedAt: -1 })
    .limit(200)
    .lean();

  const summary = await summaryFor(id);
  return {
    categoryId: id,
    average: summary.average,
    count: summary.count,
    ratings: ratings.map((row) => ({
      id: String(row._id),
      playerId: String(row.playerId),
      playerName: row.playerName,
      stars: row.stars,
      updatedAt: new Date(row.updatedAt).toISOString(),
    })),
  };
}
