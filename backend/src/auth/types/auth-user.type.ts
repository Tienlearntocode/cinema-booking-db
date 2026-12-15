import type { Request } from 'express';

export interface AuthenticatedUser {
  id: number;
  email: string;
  vaiTro: string;
}

export interface JwtPayload {
  sub: number;
  email: string;
  vaiTro: string;
  iat: number;
  exp: number;
}

export interface AuthenticatedRequest extends Request {
  user?: AuthenticatedUser;
}
