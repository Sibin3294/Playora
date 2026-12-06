import mongoose from 'mongoose';
import { Player } from '../models/player.model';
import { Game } from '../models/game.model';
import { CategoryRating } from '../models/categoryRating.model';
import { AppError } from '../errors/AppError';

export type AdminUserRow = {
  id: string;
  name: string | null;
  email: string | null;
  deviceId: string | null;
  isGuest: boolean;
  totalPoints: number;
  campaignCleared: boolean;
  selectedLevelId: number;
  huntCount: number;
  createdAt: string | null;
  updatedAt: string | null;
};

function toRow(
  player: {
    _id: unknown;
    name?: string | null;
    email?: string | null;
    deviceId?: string | null;
    totalPoints?: number;
    campaignCleared?: boolean;
    selectedLevelId?: number;
    createdAt?: Date;
    updatedAt?: Date;
  },
  huntCount = 0,
): AdminUserRow {
  const email = player.email || null;
  return {
    id: String(player._id),
    name: player.name || null,
    email,
    deviceId: player.deviceId || null,
    isGuest: !email,
    totalPoints: player.totalPoints ?? 0,
    campaignCleared: Boolean(player.campaignCleared),
    selectedLevelId: player.selectedLevelId ?? 1,
    huntCount,
    createdAt: player.createdAt ? player.createdAt.toISOString() : null,
    updatedAt: player.updatedAt ? player.updatedAt.toISOString() : null,
  };
}

export async function countUsers(): Promise<{
  total: number;
  accounts: number;
  guests: number;
}> {
  const [total, accounts] = await Promise.all([
    Player.countDocuments({}),
    Player.countDocuments({ email: { $exists: true, $nin: [null, ''] } }),
  ]);
  return {
    total,
    accounts,
    guests: Math.max(0, total - accounts),
  };
}

export async function listUsers(input?: {
  q?: string;
  kind?: string;
  limit?: number;
}): Promise<{ users: AdminUserRow[]; total: number }> {
  const q = String(input?.q || '').trim();
  const kind = String(input?.kind || 'all').trim().toLowerCase();
  const limit = Math.min(Math.max(Number(input?.limit) || 200, 1), 500);

  const clauses: Record<string, unknown>[] = [];
  if (kind === 'account') {
    clauses.push({ email: { $exists: true, $nin: [null, ''] } });
  } else if (kind === 'guest') {
    clauses.push({
      $or: [
        { email: { $exists: false } },
        { email: null },
        { email: '' },
      ],
    });
  }

  if (q) {
    const regex = new RegExp(q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i');
    clauses.push({
      $or: [{ name: regex }, { email: regex }, { deviceId: regex }],
    });
  }

  const filter =
    clauses.length === 0
      ? {}
      : clauses.length === 1
        ? clauses[0]
        : { $and: clauses };

  const players = await Player.find(filter)
    .sort({ updatedAt: -1 })
    .limit(limit)
    .lean();

  const ids = players.map((p) => p._id);
  const huntCounts = await Game.aggregate<{ _id: mongoose.Types.ObjectId; count: number }>([
    { $match: { playerId: { $in: ids } } },
    { $group: { _id: '$playerId', count: { $sum: 1 } } },
  ]);
  const huntMap = new Map(
    huntCounts.map((row) => [String(row._id), row.count]),
  );

  return {
    total: players.length,
    users: players.map((player) =>
      toRow(player, huntMap.get(String(player._id)) ?? 0),
    ),
  };
}

export async function updateUser(
  userId: string,
  input: {
    name?: unknown;
    totalPoints?: unknown;
    selectedLevelId?: unknown;
    campaignCleared?: unknown;
  },
): Promise<AdminUserRow> {
  if (!mongoose.isValidObjectId(userId)) {
    throw new AppError(400, 'Invalid user id.');
  }
  const player = await Player.findById(userId);
  if (!player) throw new AppError(404, 'User not found.');

  if (input.name !== undefined) {
    const name = String(input.name || '').trim();
    if (!name) throw new AppError(400, 'Name is required.');
    if (name.length > 40) throw new AppError(400, 'Name is too long.');
    player.name = name;
  }
  if (input.totalPoints !== undefined) {
    const points = Number(input.totalPoints);
    if (!Number.isFinite(points) || points < 0) {
      throw new AppError(400, 'totalPoints must be a non-negative number.');
    }
    player.totalPoints = Math.floor(points);
  }
  if (input.selectedLevelId !== undefined) {
    const level = Number(input.selectedLevelId);
    if (!Number.isFinite(level) || level < 1) {
      throw new AppError(400, 'selectedLevelId must be >= 1.');
    }
    player.selectedLevelId = Math.floor(level);
  }
  if (input.campaignCleared !== undefined) {
    player.campaignCleared = Boolean(input.campaignCleared);
  }

  await player.save();
  const huntCount = await Game.countDocuments({ playerId: player._id });
  return toRow(player, huntCount);
}

export async function deleteUser(userId: string): Promise<void> {
  if (!mongoose.isValidObjectId(userId)) {
    throw new AppError(400, 'Invalid user id.');
  }
  const player = await Player.findById(userId);
  if (!player) throw new AppError(404, 'User not found.');

  await Promise.all([
    Game.deleteMany({ playerId: player._id }),
    CategoryRating.deleteMany({ playerId: player._id }),
    Player.deleteOne({ _id: player._id }),
  ]);
}
