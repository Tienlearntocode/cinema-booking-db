import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import { PhuongThucThanhToan } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { ThanhToanService } from './thanh-toan.service.js';
import type { PrismaService } from '../prisma/prisma.service.js';

describe('ThanhToanService', () => {
  const mockPrisma = {
    $queryRaw: vi.fn(),
    donHang: {
      findUnique: vi.fn(),
    },
    thanhToan: {
      findMany: vi.fn(),
    },
  };

  let service: ThanhToanService;

  beforeEach(() => {
    vi.clearAllMocks();
    service = new ThanhToanService(mockPrisma as unknown as PrismaService);
  });

  it('gọi sp_thanh_toan và trả về thanh_toan_id cùng đơn hàng đã cập nhật', async () => {
    mockPrisma.$queryRaw.mockResolvedValue([{ p_thanh_toan_id: 12 }]);
    mockPrisma.donHang.findUnique.mockResolvedValue({
      id: 1,
      trang_thai: 'DA_THANH_TOAN',
      thanh_toan: [{ id: 12, so_tien: 200000 }],
    });

    const result = await service.pay({
      don_hang_id: 1,
      phuong_thuc: PhuongThucThanhToan.THE,
    });

    expect(result.thanh_toan_id).toBe(12);
    expect(result.don_hang?.trang_thai).toBe('DA_THANH_TOAN');
  });

  it('chuyển lỗi PostgreSQL P0002 thành NotFoundException', async () => {
    mockPrisma.$queryRaw.mockRejectedValue({
      code: 'P2010',
      meta: { code: 'P0002', message: 'Đơn hàng ID 999 không tồn tại' },
    });

    await expect(
      service.pay({ don_hang_id: 999, phuong_thuc: PhuongThucThanhToan.THE }),
    ).rejects.toThrow(NotFoundException);
  });

  it('chuyển lỗi đơn đã thanh toán thành ConflictException', async () => {
    mockPrisma.$queryRaw.mockRejectedValue({
      code: 'P2010',
      meta: { code: 'P0001', message: 'Đơn hàng ID 1 đã được thanh toán trước đó' },
    });

    await expect(
      service.pay({ don_hang_id: 1, phuong_thuc: PhuongThucThanhToan.THE }),
    ).rejects.toThrow(ConflictException);
  });

  it('chuyển lỗi thiếu tồn kho combo thành BadRequestException', async () => {
    mockPrisma.$queryRaw.mockRejectedValue({
      code: 'P2010',
      meta: { code: 'P0001', message: 'Combo "Bắp Nước" không đủ tồn kho' },
    });

    await expect(
      service.pay({ don_hang_id: 1, phuong_thuc: PhuongThucThanhToan.TIEN_MAT }),
    ).rejects.toThrow(BadRequestException);
  });
});
