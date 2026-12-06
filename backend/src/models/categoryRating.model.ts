import mongoose, { Schema, Types, type HydratedDocument } from 'mongoose';

export interface ICategoryRating {
  categoryId: string;
  playerId: Types.ObjectId;
  playerName: string;
  stars: number;
  createdAt: Date;
  updatedAt: Date;
}

export type CategoryRatingDocument = HydratedDocument<ICategoryRating>;

const categoryRatingSchema = new Schema<ICategoryRating>(
  {
    categoryId: { type: String, required: true, index: true },
    playerId: {
      type: Schema.Types.ObjectId,
      ref: 'Player',
      required: true,
      index: true,
    },
    playerName: { type: String, required: true, trim: true },
    stars: { type: Number, required: true, min: 1, max: 5 },
  },
  { timestamps: true },
);

categoryRatingSchema.index({ categoryId: 1, playerId: 1 }, { unique: true });

export const CategoryRating = mongoose.model<ICategoryRating>(
  'CategoryRating',
  categoryRatingSchema,
);
