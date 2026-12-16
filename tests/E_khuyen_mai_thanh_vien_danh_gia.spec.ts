import { describe, expect, it, vi } from 'vitest';
import { ConflictException, NotFoundException } from '@nestjs/common';
import { EService } from '../backend/src/e/e.service.js';

function taoMockPrisma() {
  return {
    khuyenMai: {
      create: vi.fn(),
    },
    danhGia: {
      create: vi.fn(),
      findMany: vi.fn(),
    },
    phim: {
      findUnique: vi.fn(),
    },
    theThanhVien: {
      findUnique: vi.fn(),
    },
    $queryRaw: vi.fn(),
    $executeRaw: vi.fn(),
  };
}

describe('Mảng E - khuyến mãi và đánh giá', () => {
  it('trả về mã không hợp lệ khi function SQL không có kết quả', async () => {
    const prisma = taoMockPrisma();
    prisma.$queryRaw.mockResolvedValue([]);
    const service = new EService(prisma as never);

    await expect(
      service.kiemTraKhuyenMai('XYZ', { tong_tien: 100000 }),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('chuyển kết quả function SQL thành số tiền giảm', async () => {
    const prisma = taoMockPrisma();
    prisma.$queryRaw.mockResolvedValue([
      {
        hop_le: true,
        khuyen_mai_id: 3,
        so_tien_giam: 30000,
        thong_bao: 'Mã khuyến mãi hợp lệ',
      },
    ]);
    const service = new EService(prisma as never);

    await expect(
      service.kiemTraKhuyenMai('cine10', { tong_tien: 300000 }),
    ).resolves.toEqual({
      hop_le: true,
      khuyen_mai_id: 3,
      so_tien_giam: 30000,
      thong_bao: 'Mã khuyến mãi hợp lệ',
    });
  });

  it('từ chối đánh giá trùng khách hàng và phim', async () => {
    const prisma = taoMockPrisma();
    prisma.danhGia.create.mockRejectedValue({
      code: 'P2002',
      name: 'PrismaClientKnownRequestError',
    });
    const service = new EService(prisma as never);

    await expect(
      service.taoDanhGia({
        nguoi_dung_id: 1,
        phim_id: 2,
        diem_so: 5,
      }),
    ).rejects.toBeInstanceOf(ConflictException);
  });

  it('từ chối khoảng ngày khuyến mãi không hợp lệ', async () => {
    const prisma = taoMockPrisma();
    const service = new EService(prisma as never);

    await expect(
      service.taoKhuyenMai({
        ma: 'TEST',
        loai: 'SO_TIEN' as never,
        gia_tri: 10000,
        so_luong_con_lai: 10,
        ngay_bat_dau: '2026-12-31',
        ngay_ket_thuc: '2026-12-10',
      }),
    ).rejects.toBeInstanceOf(ConflictException);
  });

  it('gọi stored procedure cộng điểm bằng tham số hóa', async () => {
    const prisma = taoMockPrisma();
    const service = new EService(prisma as never);

    await service.congDiemTheoDonHang(42);

    expect(prisma.$executeRaw).toHaveBeenCalledOnce();
  });
});
