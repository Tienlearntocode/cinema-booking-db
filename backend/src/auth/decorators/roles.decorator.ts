import { SetMetadata } from '@nestjs/common';

export const ROLES_KEY = 'roles';

/** Gan danh sach vai tro duoc phep truy cap route (dung kem JwtAuthGuard + RolesGuard). */
export const Roles = (...roles: string[]) => SetMetadata(ROLES_KEY, roles);
