import { ExecutionContext, ForbiddenException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { vi } from 'vitest';
import { RolesGuard } from './roles.guard.js';

function createMockContext(user?: { id: number; email: string; vaiTro: string }): ExecutionContext {
  return {
    getHandler: vi.fn(),
    getClass: vi.fn(),
    switchToHttp: () => ({
      getRequest: () => ({ user }),
    }),
  } as unknown as ExecutionContext;
}

describe('RolesGuard', () => {
  it('cho phep truy cap khi route khong yeu cau @Roles', () => {
    const reflector = {
      getAllAndOverride: vi.fn().mockReturnValue(undefined),
    } as unknown as Reflector;
    const guard = new RolesGuard(reflector);

    expect(guard.canActivate(createMockContext())).toBe(true);
  });

  it('cho phep khi vaiTro nam trong danh sach @Roles', () => {
    const reflector = {
      getAllAndOverride: vi.fn().mockReturnValue(['admin', 'nhan_vien']),
    } as unknown as Reflector;
    const guard = new RolesGuard(reflector);

    expect(
      guard.canActivate(
        createMockContext({ id: 1, email: 'nv@cinema.vn', vaiTro: 'nhan_vien' }),
      ),
    ).toBe(true);
  });

  it('nem 403 ForbiddenException khi vaiTro khong duoc phep', () => {
    const reflector = {
      getAllAndOverride: vi.fn().mockReturnValue(['admin']),
    } as unknown as Reflector;
    const guard = new RolesGuard(reflector);

    expect(() =>
      guard.canActivate(
        createMockContext({ id: 2, email: 'kh@cinema.vn', vaiTro: 'khach_hang' }),
      ),
    ).toThrow(ForbiddenException);
  });
});
