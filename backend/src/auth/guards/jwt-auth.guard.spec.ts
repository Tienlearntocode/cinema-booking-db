import { ExecutionContext, UnauthorizedException } from '@nestjs/common';
import { vi } from 'vitest';
import type { AuthService } from '../auth.service.js';
import type { AuthenticatedRequest } from '../types/auth-user.type.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';

function createMockContext(authorization?: string): {
  context: ExecutionContext;
  request: Partial<AuthenticatedRequest>;
} {
  const request: Partial<AuthenticatedRequest> = {
    headers: authorization ? { authorization } : {},
  };
  const context = {
    switchToHttp: () => ({
      getRequest: () => request,
    }),
  } as unknown as ExecutionContext;
  return { context, request };
}

describe('JwtAuthGuard', () => {
  it('nem 401 khi thieu Authorization Bearer header', async () => {
    const authService = { verifyAndLoadUser: vi.fn() } as unknown as AuthService;
    const guard = new JwtAuthGuard(authService);
    const { context } = createMockContext();

    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
  });

  it('nem 401 khi token khong hop le hoac het han', async () => {
    const authService = {
      verifyAndLoadUser: vi.fn().mockResolvedValue(null),
    } as unknown as AuthService;
    const guard = new JwtAuthGuard(authService);
    const { context } = createMockContext('Bearer invalid.token.here');

    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
  });

  it('gan request.user va tra ve true khi token hop le', async () => {
    const mockUser = { id: 7, email: 'sang@cinema.vn', vaiTro: 'admin' };
    const authService = {
      verifyAndLoadUser: vi.fn().mockResolvedValue(mockUser),
    } as unknown as AuthService;
    const guard = new JwtAuthGuard(authService);
    const { context, request } = createMockContext('Bearer valid.jwt.token');

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(request.user).toEqual(mockUser);
  });
});
