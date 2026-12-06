import type { Request, Response } from 'express';
import { privacyHtml, termsHtml } from '../legal/pages';

export function privacy(_req: Request, res: Response) {
  res.type('html').send(privacyHtml);
}

export function terms(_req: Request, res: Response) {
  res.type('html').send(termsHtml);
}
