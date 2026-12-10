import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { DonHangService } from './don-hang.service.js';
import type { PrismaService } from '../prisma/prisma.service.js';

describe('DonHangService', () => {
  const mockTx = {
    nguoiDung: { findUnique: vi.fn() },
    datVe: { findUnique: vi.fn() },
    khuyenMai: { findUnique: vi.fn() },
    donHang: { create: vi.fn(), update: vi.fn(), findUnique: vi.fn() },
    combo: { findMany: vi.fn() },
    donHangCombo: { findUnique: vi.fn(), create: vi.fn(), update: vi.fn() },
    $queryRaw: vi.fn(),
  };

  const mockPrisma = {
    donHang: {
      findMany: vi.fn(),
      findUnique: vi.fn(),
      update: vi.fn(),
    },
    $queryRaw: vi.fn(),
    $transaction: vi.fn(async (cb: (tx: typeof mockTx) => Promise<unknown>) => cb(mockTx)),
  };

  let service: DonHangService;

  beforeEach(() => {
    vi.clearAllMocks();
    service = new DonHangService(mockPrisma as unknown as PrismaService);
  });

  it('ném ConflictException khi đặt vé đã có đơn hàng', async () => {
    mockTx.nguoiDung.findUnique.mockResolvedValue({ id: 1 });
    mockTx.datVe.findUnique.mockResolvedValue({
      id: 10,
      nguoi_dung_id: 1,
      trang_thai: 'CHO_THANH_TOAN',
      don_hang: { id: 5 },
    });

    await expect(
      service.create({ nguoi_dung_id: 1, dat_ve_id: 10 }),
    ).rejects.toThrow(ConflictException);
  });

  it('ném BadRequestException khi đặt vé không thuộc về người dùng', async () => {
    mockTx.nguoiDung.findUnique.mockResolvedValue({ id: 1 });
    mockTx.datVe.findUnique.mockResolvedValue({
      id: 10,
      nguoi_dung_id: 2,
      trang_thai: 'CHO_THANH_TOAN',
      don_hang: null,
    });

    await expect(
      service.create({ nguoi_dung_id: 1, dat_ve_id: 10 }),
    ).rejects.toThrow(BadRequestException);
  });

  it('ném ConflictException khi hủy đơn hàng đã thanh toán', async () => {
    mockPrisma.donHang.findUnique.mockResolvedValue({
      id: 1,
      trang_thai: 'DA_THANH_TOAN',
    });

    await expect(service.cancel(1)).rejects.toThrow(ConflictException);
  });

  it('ném NotFoundException khi xem chi tiết đơn hàng không tồn tại', async () => {
    mockPrisma.donHang.findUnique.mockResolvedValue(null);

    await expect(service.findOne(999)).rejects.toThrow(NotFoundException);
  });
});
