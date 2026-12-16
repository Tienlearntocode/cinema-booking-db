import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  KiemTraKhuyenMaiDto,
  TaoDanhGiaDto,
  TaoKhuyenMaiDto,
} from './khuyen-mai-dto.js';

type KetQuaKhuyenMai = {
  hop_le: boolean;
  khuyen_mai_id: number | null;
  so_tien_giam: number;
  thong_bao: string;
};

@Injectable()
export class EService {
  constructor(private readonly prisma: PrismaService) {}

  async taoKhuyenMai(dto: TaoKhuyenMaiDto) {
    if (dto.ngay_ket_thuc < dto.ngay_bat_dau) {
      throw new ConflictException('Ngày kết thúc phải không trước ngày bắt đầu');
    }

    try {
      return await this.prisma.khuyenMai.create({
        data: {
          ma: dto.ma.trim().toUpperCase(),
          mo_ta: dto.mo_ta,
          loai: dto.loai,
          gia_tri: new Prisma.Decimal(dto.gia_tri),
          so_luong_con_lai: dto.so_luong_con_lai,
          ngay_bat_dau: new Date(`${dto.ngay_bat_dau}T00:00:00Z`),
          ngay_ket_thuc: new Date(`${dto.ngay_ket_thuc}T00:00:00Z`),
        },
      });
    } catch (error) {
      if (this.isPrismaError(error, 'P2002')) {
        throw new ConflictException('Mã khuyến mãi đã tồn tại');
      }
      throw error;
    }
  }

  async kiemTraKhuyenMai(ma: string, dto: KiemTraKhuyenMaiDto) {
    const rows = await this.prisma.$queryRaw<KetQuaKhuyenMai[]>(
      Prisma.sql`
        SELECT * FROM fn_tinh_giam_khuyen_mai(
          ${ma.trim().toUpperCase()},
          ${dto.tong_tien}
        )
      `,
    );

    const row = rows[0];
    if (!row) {
      throw new NotFoundException('Không thể kiểm tra mã khuyến mãi');
    }

    return {
      hop_le: row.hop_le,
      khuyen_mai_id: row.khuyen_mai_id,
      so_tien_giam: Number(row.so_tien_giam),
      thong_bao: row.thong_bao,
    };
  }

  async taoDanhGia(dto: TaoDanhGiaDto) {
    try {
      return await this.prisma.danhGia.create({
        data: dto,
      });
    } catch (error) {
      if (this.isPrismaError(error, 'P2002')) {
        throw new ConflictException('Khách hàng đã đánh giá phim này');
      }
      if (this.isPrismaError(error, 'P2003')) {
        throw new NotFoundException('Người dùng hoặc phim không tồn tại');
      }
      throw error;
    }
  }

  async layDanhGiaPhim(phimId: number) {
    const phim = await this.prisma.phim.findUnique({ where: { id: phimId } });
    if (!phim) {
      throw new NotFoundException('Không tìm thấy phim');
    }

    const danhSach = await this.prisma.danhGia.findMany({
      where: { phim_id: phimId },
      include: {
        nguoi_dung: {
          select: { id: true, ho_ten: true },
        },
      },
      orderBy: { tao_luc: 'desc' },
    });

    const tongDiem = danhSach.reduce((tong, muc) => tong + muc.diem_so, 0);

    return {
      phim_id: phimId,
      ten_phim: phim.ten_phim,
      so_luot_danh_gia: danhSach.length,
      diem_trung_binh: danhSach.length
        ? Number((tongDiem / danhSach.length).toFixed(2))
        : null,
      danh_gia: danhSach,
    };
  }

  async layTheThanhVien(nguoiDungId: number) {
    const the = await this.prisma.theThanhVien.findUnique({
      where: { nguoi_dung_id: nguoiDungId },
      include: {
        nguoi_dung: {
          select: { id: true, ho_ten: true, email: true },
        },
      },
    });
    if (!the) {
      throw new NotFoundException('Người dùng chưa có thẻ thành viên');
    }
    return the;
  }

  async congDiemTheoDonHang(donHangId: number) {
    await this.prisma.$executeRaw(
      Prisma.sql`CALL sp_cong_diem_tich_luy(${donHangId})`,
    );
  }

  private isPrismaError(error: unknown, code: string): boolean {
    return typeof error === 'object'
      && error !== null
      && 'code' in error
      && error.code === code;
  }
}
