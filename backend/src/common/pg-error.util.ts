import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';

interface PrismaLikeError {
  code?: string;
  meta?: {
    code?: string;
    message?: string;
  };
  message?: string;
}

function asPrismaLikeError(error: unknown): PrismaLikeError | null {
  if (typeof error === 'object' && error !== null) {
    return error as PrismaLikeError;
  }
  return null;
}

/**
 * Chuyển đổi lỗi từ Prisma / PostgreSQL (CONSTRAINT, RAISE EXCEPTION)
 * sang HTTP exception phù hợp theo quy ước API của dự án.
 */
export function mapDatabaseError(error: unknown, fallbackMessage?: string): never {
  const err = asPrismaLikeError(error);
  const code = err?.code;
  const pgCode = err?.meta?.code;
  const rawMessage = err?.meta?.message ?? err?.message ?? fallbackMessage ?? 'Lỗi cơ sở dữ liệu';

  // Prisma Client known errors
  if (code === 'P2002') {
    throw new ConflictException('Dữ liệu bị trùng lặp (vi phạm ràng buộc UNIQUE)');
  }
  if (code === 'P2003') {
    throw new BadRequestException('Tham chiếu khóa ngoại không hợp lệ');
  }
  if (code === 'P2025') {
    throw new NotFoundException(fallbackMessage ?? 'Không tìm thấy bản ghi');
  }

  // Raw SQL / PostgreSQL errors (P2010 from $queryRaw/$executeRaw)
  if (pgCode === 'P0002') {
    throw new NotFoundException(rawMessage);
  }
  if (pgCode === '23505') {
    throw new ConflictException(rawMessage);
  }
  if (pgCode === 'P0001') {
    if (
      rawMessage.includes('đã được thanh toán') ||
      rawMessage.includes('đã bị hủy') ||
      rawMessage.includes('quá hạn')
    ) {
      throw new ConflictException(rawMessage);
    }
    throw new BadRequestException(rawMessage);
  }
  if (pgCode === '23514' || pgCode === '23503' || pgCode === '22P02') {
    throw new BadRequestException(rawMessage);
  }

  throw error;
}
