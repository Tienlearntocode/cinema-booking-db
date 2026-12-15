import { ConflictException, NotFoundException } from '@nestjs/common';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { ComboService } from './combo.service.js';
import type { PrismaService } from '../prisma/prisma.service.js';

describe('ComboService', () => {
  const mockPrisma = {
    combo: {
      findMany: vi.fn(),
      findUnique: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
      delete: vi.fn(),
    },
    donHangCombo: {
      count: vi.fn(),
    },
    $queryRaw: vi.fn(),
  };

  let service: ComboService;

  beforeEach(() => {
    vi.clearAllMocks();
    service = new ComboService(mockPrisma as unknown as PrismaService);
  });

  it('lấy danh sách combo đang bán khi truyền dangBan = true', async () => {
    mockPrisma.combo.findMany.mockResolvedValue([{ id: 1, ten: 'Combo 1' }]);

    const result = await service.findAll(true);

    expect(mockPrisma.combo.findMany).toHaveBeenCalledWith({
      where: { dang_ban: true },
      orderBy: { id: 'asc' },
    });
    expect(result).toHaveLength(1);
  });

  it('ném NotFoundException khi tìm combo không tồn tại', async () => {
    mockPrisma.combo.findUnique.mockResolvedValue(null);

    await expect(service.findOne(999)).rejects.toThrow(NotFoundException);
  });

  it('ném ConflictException khi xóa combo đã nằm trong đơn hàng', async () => {
    mockPrisma.combo.findUnique.mockResolvedValue({ id: 1, ten: 'Combo 1' });
    mockPrisma.donHangCombo.count.mockResolvedValue(2);

    await expect(service.remove(1)).rejects.toThrow(ConflictException);
    expect(mockPrisma.combo.delete).not.toHaveBeenCalled();
  });

  it('chuẩn hóa kiểu số cho danh sách combo chưa từng bán (OUTER JOIN)', async () => {
    mockPrisma.$queryRaw.mockResolvedValue([
      { combo_id: 3, ten: 'Combo Ế', gia: '95000', ton_kho: 20, dang_ban: true },
    ]);

    const result = await service.findNeverSold();

    expect(result).toEqual([
      { combo_id: 3, ten: 'Combo Ế', gia: 95000, ton_kho: 20, dang_ban: true },
    ]);
  });
});
