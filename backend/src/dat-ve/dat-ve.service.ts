import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  InternalServerErrorException,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { DatVeDto } from './dto/dat-ve.dto.js';
import { GiuGheDto } from './dto/giu-ghe.dto.js';

export type TrangThaiGhe = 'TRONG' | 'DANG_GIU' | 'DA_DAT' | 'BAO_TRI';

export interface SoDoGheItem {
  gheId: number;
  hang: string;
  so: number;
  loaiGhe: string;
  trangThai: TrangThaiGhe;
  nguoiGiuId: number | null;
  giuDenLuc: Date | null;
}

interface SpDatVeRow {
  p_dat_ve_id: number;
  p_don_hang_id: number;
}

interface SpGiuGheRow {
  p_giu_ghe_id: number;
}

@Injectable()
export class DatVeService {
  constructor(private readonly prisma: PrismaService) {}

  async laySoDoGhe(suatChieuId: number) {
    const suatChieu = await this.prisma.suatChieu.findUnique({
      where: { id: suatChieuId },
      include: {
        phim: { select: { id: true, ten_phim: true } },
        phong_chieu: {
          select: { id: true, ten_phong: true, loai_phong: true },
        },
      },
    });

    if (!suatChieu) {
      throw new NotFoundException(`Suất chiếu id=${suatChieuId} không tồn tại`);
    }

    const now = new Date();
    const [danhSachGhe, veDaDat, giuGheHienTai] = await Promise.all([
      this.prisma.ghe.findMany({
        where: { phong_id: suatChieu.phong_id },
        orderBy: [{ hang: 'asc' }, { so: 'asc' }],
      }),
      this.prisma.ve.findMany({
        where: {
          suat_chieu_id: suatChieuId,
          trang_thai: { not: 'DA_HUY' },
        },
        select: { ghe_id: true },
      }),
      this.prisma.giuGhe.findMany({
        where: {
          suat_chieu_id: suatChieuId,
          het_han_luc: { gt: now },
        },
        select: { ghe_id: true, nguoi_dung_id: true, het_han_luc: true },
      }),
    ]);

    const daDatSet = new Set(veDaDat.map((v) => v.ghe_id));
    const giuGheMap = new Map(giuGheHienTai.map((g) => [g.ghe_id, g]));

    const soDo: SoDoGheItem[] = danhSachGhe.map((g) => {
      let trangThai: TrangThaiGhe = 'TRONG';
      let nguoiGiuId: number | null = null;
      let giuDenLuc: Date | null = null;

      if (g.bao_tri) {
        trangThai = 'BAO_TRI';
      } else if (daDatSet.has(g.id)) {
        trangThai = 'DA_DAT';
      } else {
        const giu = giuGheMap.get(g.id);
        if (giu) {
          trangThai = 'DANG_GIU';
          nguoiGiuId = giu.nguoi_dung_id;
          giuDenLuc = giu.het_han_luc;
        }
      }

      return {
        gheId: g.id,
        hang: g.hang,
        so: g.so,
        loaiGhe: g.loai_ghe,
        trangThai,
        nguoiGiuId,
        giuDenLuc,
      };
    });

    return {
      suatChieu: {
        id: suatChieu.id,
        gioBatDau: suatChieu.gio_bat_dau,
        gioKetThuc: suatChieu.gio_ket_thuc,
        giaVe: Number(suatChieu.gia_ve),
        phim: suatChieu.phim,
        phongChieu: suatChieu.phong_chieu,
      },
      ghe: soDo,
    };
  }

  async giuGhe(dto: GiuGheDto) {
    const phutGiu = dto.phutGiu ?? 10;
    try {
      const rows = await this.prisma.$queryRaw<SpGiuGheRow[]>`
        CALL sp_giu_ghe(
          ${dto.nguoiDungId}::int,
          ${dto.suatChieuId}::int,
          ${dto.gheId}::int,
          ${phutGiu}::int,
          NULL::int
        )
      `;
      return {
        giuGheId: rows[0]?.p_giu_ghe_id ?? null,
        suatChieuId: dto.suatChieuId,
        gheId: dto.gheId,
        phutGiu,
      };
    } catch (error) {
      this.rethrowPostgresError(error);
    }
  }

  async datVe(dto: DatVeDto) {
    const phutGiu = dto.phutGiu ?? 10;
    try {
      const rows = await this.prisma.$queryRaw<SpDatVeRow[]>`
        CALL sp_dat_ve(
          ${dto.nguoiDungId}::int,
          ${dto.suatChieuId}::int,
          ${dto.gheIds}::int[],
          ${phutGiu}::int,
          NULL::int,
          NULL::int
        )
      `;
      const result = rows[0];
      return {
        datVeId: result?.p_dat_ve_id ?? null,
        donHangId: result?.p_don_hang_id ?? null,
        suatChieuId: dto.suatChieuId,
        gheIds: dto.gheIds,
        trangThai: 'CHO_THANH_TOAN',
      };
    } catch (error) {
      this.rethrowPostgresError(error);
    }
  }

  /**
   * Endpoint không khóa (chỉ dùng để tái hiện lỗi race condition khi test k6 trước khi sửa).
   * Kiểm tra ghế ở tầng ứng dụng bằng findFirst rồi mới insert, không dùng SELECT ... FOR UPDATE.
   */
  async datVeKhongKhoa(dto: DatVeDto) {
    const phutGiu = dto.phutGiu ?? 10;
    const suatChieu = await this.prisma.suatChieu.findUnique({
      where: { id: dto.suatChieuId },
    });
    if (!suatChieu) {
      throw new NotFoundException(`Suất chiếu id=${dto.suatChieuId} không tồn tại`);
    }

    const daDat = await this.prisma.ve.findFirst({
      where: {
        suat_chieu_id: dto.suatChieuId,
        ghe_id: { in: dto.gheIds },
        trang_thai: { not: 'DA_HUY' },
      },
    });
    if (daDat) {
      throw new ConflictException(`Ghế id=${daDat.ghe_id} đã có người đặt`);
    }

    // Cố tình tạo khoảng trễ nhỏ mô phỏng xử lý nghiệp vụ trước khi ghi DB
    await new Promise((resolve) => setTimeout(resolve, 30));

    const hetHan = new Date(Date.now() + phutGiu * 60_000);
    const datVe = await this.prisma.datVe.create({
      data: {
        nguoi_dung_id: dto.nguoiDungId,
        suat_chieu_id: dto.suatChieuId,
        trang_thai: 'CHO_THANH_TOAN',
        het_han_luc: hetHan,
      },
    });

    await this.prisma.ve.createMany({
      data: dto.gheIds.map((gheId) => ({
        dat_ve_id: datVe.id,
        suat_chieu_id: dto.suatChieuId,
        ghe_id: gheId,
        gia: suatChieu.gia_ve,
        trang_thai: 'DA_DAT' as const,
      })),
    });

    return {
      datVeId: datVe.id,
      suatChieuId: dto.suatChieuId,
      gheIds: dto.gheIds,
      trangThai: 'CHO_THANH_TOAN',
    };
  }

  async huyDatVe(datVeId: number, nguoiDungId: number) {
    try {
      await this.prisma.$executeRaw`
        CALL sp_huy_dat_ve(${datVeId}::int, ${nguoiDungId}::int)
      `;
      return { datVeId, trangThai: 'DA_HUY' };
    } catch (error) {
      this.rethrowPostgresError(error);
    }
  }

  async lichSuDatVe(nguoiDungId: number) {
    return this.prisma.datVe.findMany({
      where: { nguoi_dung_id: nguoiDungId },
      orderBy: { tao_luc: 'desc' },
      include: {
        suat_chieu: {
          include: {
            phim: { select: { id: true, ten_phim: true } },
            phong_chieu: {
              include: { rap: { select: { id: true, ten_rap: true } } },
            },
          },
        },
        ve: {
          include: {
            ghe: { select: { id: true, hang: true, so: true, loai_ghe: true } },
          },
        },
        don_hang: true,
      },
    });
  }

  private rethrowPostgresError(error: unknown): never {
    if (error instanceof Prisma.PrismaClientKnownRequestError) {
      const meta = error.meta as { code?: string; message?: string } | undefined;
      const pgCode = meta?.code ?? error.code;
      const msg = meta?.message ?? error.message;

      if (pgCode === '23505' || pgCode === 'P2002') {
        throw new ConflictException(msg);
      }
      if (pgCode === 'P0002') {
        throw new NotFoundException(msg);
      }
      if (pgCode === '42501') {
        throw new ForbiddenException(msg);
      }
      if (pgCode === 'P0001' || pgCode === '22023' || pgCode === '23503' || pgCode === '23514') {
        throw new BadRequestException(msg);
      }
    }

    if (error instanceof Error) {
      throw new InternalServerErrorException(error.message);
    }
    throw new InternalServerErrorException('Lỗi không xác định khi xử lý đặt vé');
  }
}
