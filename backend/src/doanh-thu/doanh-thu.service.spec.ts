import { beforeEach, describe, expect, it, vi } from 'vitest';
import { DoanhThuService } from './doanh-thu.service.js';
import type { PrismaService } from '../prisma/prisma.service.js';

describe('DoanhThuService', () => {
  const mockPrisma = {
    $queryRaw: vi.fn(),
  };

  let service: DoanhThuService;

  beforeEach(() => {
    vi.clearAllMocks();
    service = new DoanhThuService(mockPrisma as unknown as PrismaService);
  });

  it('chuẩn hóa số liệu doanh thu theo rạp từ view vw_doanh_thu_theo_rap', async () => {
    mockPrisma.$queryRaw.mockResolvedValue([
      {
        rap_id: 1,
        ten_rap: 'CGV Vincom',
        thanh_pho: 'Hà Nội',
        so_don_hang: 3,
        so_ve_ban: 6,
        doanh_thu_ve: '600000',
        doanh_thu_combo: '150000',
        tong_giam_gia: '50000',
        tong_doanh_thu: '700000',
      },
    ]);

    const result = await service.getByCinema();

    expect(result).toEqual([
      {
        rap_id: 1,
        ten_rap: 'CGV Vincom',
        thanh_pho: 'Hà Nội',
        so_don_hang: 3,
        so_ve_ban: 6,
        doanh_thu_ve: 600000,
        doanh_thu_combo: 150000,
        tong_giam_gia: 50000,
        tong_doanh_thu: 700000,
      },
    ]);
  });

  it('chuẩn hóa doanh thu lũy kế theo ngày', async () => {
    const day = new Date('2026-12-01T00:00:00.000Z');
    mockPrisma.$queryRaw.mockResolvedValue([
      {
        ngay: day,
        so_don_hang: 2,
        doanh_thu_ngay: '300000',
        doanh_thu_luy_ke: '500000',
      },
    ]);

    const result = await service.getCumulativeDaily('2026-12-01', '2026-12-31');

    expect(result).toEqual([
      {
        ngay: day,
        so_don_hang: 2,
        doanh_thu_ngay: 300000,
        doanh_thu_luy_ke: 500000,
      },
    ]);
  });
});
