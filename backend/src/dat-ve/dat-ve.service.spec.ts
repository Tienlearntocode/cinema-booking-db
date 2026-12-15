import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaService } from '../prisma/prisma.service.js';
import { DatVeService } from './dat-ve.service.js';

describe('DatVeService', () => {
  let service: DatVeService;
  let prismaMock: {
    suatChieu: { findUnique: ReturnType<typeof vi.fn> };
    ghe: { findMany: ReturnType<typeof vi.fn> };
    ve: { findMany: ReturnType<typeof vi.fn>; findFirst: ReturnType<typeof vi.fn> };
    giuGhe: { findMany: ReturnType<typeof vi.fn> };
    datVe: { findMany: ReturnType<typeof vi.fn> };
    $queryRaw: ReturnType<typeof vi.fn>;
    $executeRaw: ReturnType<typeof vi.fn>;
  };

  beforeEach(() => {
    prismaMock = {
      suatChieu: { findUnique: vi.fn() },
      ghe: { findMany: vi.fn() },
      ve: { findMany: vi.fn(), findFirst: vi.fn() },
      giuGhe: { findMany: vi.fn() },
      datVe: { findMany: vi.fn() },
      $queryRaw: vi.fn(),
      $executeRaw: vi.fn(),
    };
    service = new DatVeService(prismaMock as unknown as PrismaService);
  });

  it('laySoDoGhe trả về đúng trạng thái BAO_TRI, DA_DAT, DANG_GIU, TRONG', async () => {
    prismaMock.suatChieu.findUnique.mockResolvedValue({
      id: 1,
      phong_id: 10,
      gio_bat_dau: new Date('2026-12-01T19:00:00Z'),
      gio_ket_thuc: new Date('2026-12-01T21:00:00Z'),
      gia_ve: 90000,
      phim: { id: 1, ten_phim: 'Phim Test' },
      phong_chieu: { id: 10, ten_phong: 'P1', loai_phong: '2D' },
    });
    prismaMock.ghe.findMany.mockResolvedValue([
      { id: 1, hang: 'A', so: 1, loai_ghe: 'THUONG', bao_tri: false },
      { id: 2, hang: 'A', so: 2, loai_ghe: 'THUONG', bao_tri: false },
      { id: 3, hang: 'A', so: 3, loai_ghe: 'THUONG', bao_tri: false },
      { id: 4, hang: 'A', so: 4, loai_ghe: 'VIP', bao_tri: true },
    ]);
    prismaMock.ve.findMany.mockResolvedValue([{ ghe_id: 2 }]);
    prismaMock.giuGhe.findMany.mockResolvedValue([
      { ghe_id: 3, nguoi_dung_id: 99, het_han_luc: new Date('2026-12-01T18:00:00Z') },
    ]);

    const res = await service.laySoDoGhe(1);
    expect(res.ghe.map((g) => g.trangThai)).toEqual([
      'TRONG',
      'DA_DAT',
      'DANG_GIU',
      'BAO_TRI',
    ]);
  });

  it('laySoDoGhe ném NotFoundException khi suất chiếu không tồn tại', async () => {
    prismaMock.suatChieu.findUnique.mockResolvedValue(null);
    await expect(service.laySoDoGhe(999)).rejects.toThrow(NotFoundException);
  });

  it('datVe gọi sp_dat_ve thành công và trả về datVeId, donHangId', async () => {
    prismaMock.$queryRaw.mockResolvedValue([
      { p_dat_ve_id: 101, p_don_hang_id: 202 },
    ]);

    const res = await service.datVe({
      nguoiDungId: 1,
      suatChieuId: 10,
      gheIds: [5, 6],
      phutGiu: 10,
    });

    expect(res).toEqual({
      datVeId: 101,
      donHangId: 202,
      suatChieuId: 10,
      gheIds: [5, 6],
      trangThai: 'CHO_THANH_TOAN',
    });
  });

  it('datVe ném ConflictException (409) khi PostgreSQL báo unique_violation (23505)', async () => {
    const err = new Prisma.PrismaClientKnownRequestError('Unique violation', {
      code: 'P2010',
      clientVersion: '6.19.3',
      meta: { code: '23505', message: 'Ghế đã có người đặt trước' },
    });
    prismaMock.$queryRaw.mockRejectedValue(err);

    await expect(
      service.datVe({ nguoiDungId: 1, suatChieuId: 10, gheIds: [5] }),
    ).rejects.toThrow(ConflictException);
  });

  it('datVe ném BadRequestException (400) khi trigger chặn suất đã chiếu / ghế bảo trì (P0001)', async () => {
    const err = new Prisma.PrismaClientKnownRequestError('Trigger blocked', {
      code: 'P2010',
      clientVersion: '6.19.3',
      meta: { code: 'P0001', message: 'Ghế đang bảo trì' },
    });
    prismaMock.$queryRaw.mockRejectedValue(err);

    await expect(
      service.datVe({ nguoiDungId: 1, suatChieuId: 10, gheIds: [4] }),
    ).rejects.toThrow(BadRequestException);
  });
});
