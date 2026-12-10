import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { TrangThaiDonHang } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { mapDatabaseError } from '../common/pg-error.util.js';
import { AddComboDto } from './dto/add-combo.dto.js';
import { ComboItemDto, CreateDonHangDto } from './dto/create-don-hang.dto.js';

export interface ChiTietTienDon {
  don_hang_id: number;
  tien_ve: number;
  tien_combo: number;
  so_tien_giam: number;
  tong_thanh_toan: number;
}

@Injectable()
export class DonHangService {
  constructor(private readonly prisma: PrismaService) {}

  private mergeComboItems(items: ComboItemDto[]): Map<number, number> {
    const merged = new Map<number, number>();
    for (const item of items) {
      merged.set(item.combo_id, (merged.get(item.combo_id) ?? 0) + item.so_luong);
    }
    return merged;
  }

  findAll(nguoiDungId?: number, trangThai?: TrangThaiDonHang) {
    return this.prisma.donHang.findMany({
      where: {
        ...(nguoiDungId !== undefined ? { nguoi_dung_id: nguoiDungId } : {}),
        ...(trangThai !== undefined ? { trang_thai: trangThai } : {}),
      },
      include: {
        combo: { include: { combo: true } },
        thanh_toan: true,
      },
      orderBy: { id: 'desc' },
    });
  }

  async findOne(id: number) {
    const donHang = await this.prisma.donHang.findUnique({
      where: { id },
      include: {
        nguoi_dung: {
          select: {
            id: true,
            ho_ten: true,
            email: true,
          },
        },
        dat_ve: {
          include: {
            ve: true,
            suat_chieu: {
              include: {
                phim: true,
                phong_chieu: { include: { rap: true } },
              },
            },
          },
        },
        khuyen_mai: true,
        combo: {
          include: { combo: true },
        },
        thanh_toan: {
          orderBy: { thanh_toan_luc: 'desc' },
        },
      },
    });

    if (!donHang) {
      throw new NotFoundException(`Đơn hàng ID ${id} không tồn tại`);
    }

    const breakdown = await this.getOrderAmountBreakdown(id);

    return {
      ...donHang,
      chi_tiet_tien: breakdown,
    };
  }

  async getOrderAmountBreakdown(donHangId: number): Promise<ChiTietTienDon> {
    try {
      const rows = await this.prisma.$queryRaw<
        Array<{
          don_hang_id: number;
          tien_ve: unknown;
          tien_combo: unknown;
          so_tien_giam: unknown;
          tong_thanh_toan: unknown;
        }>
      >`SELECT * FROM fn_chi_tiet_tien_don(${donHangId})`;

      const row = rows[0];
      if (!row) {
        throw new NotFoundException(`Đơn hàng ID ${donHangId} không tồn tại`);
      }

      return {
        don_hang_id: Number(row.don_hang_id),
        tien_ve: Number(row.tien_ve),
        tien_combo: Number(row.tien_combo),
        so_tien_giam: Number(row.so_tien_giam),
        tong_thanh_toan: Number(row.tong_thanh_toan),
      };
    } catch (error) {
      mapDatabaseError(error, `Đơn hàng ID ${donHangId} không tồn tại`);
    }
  }

  async create(dto: CreateDonHangDto) {
    try {
      const createdId = await this.prisma.$transaction(async (tx) => {
        const nguoiDung = await tx.nguoiDung.findUnique({
          where: { id: dto.nguoi_dung_id },
          select: { id: true },
        });
        if (!nguoiDung) {
          throw new NotFoundException(`Người dùng ID ${dto.nguoi_dung_id} không tồn tại`);
        }

        const datVe = await tx.datVe.findUnique({
          where: { id: dto.dat_ve_id },
          include: { don_hang: { select: { id: true } } },
        });
        if (!datVe) {
          throw new NotFoundException(`Đặt vé ID ${dto.dat_ve_id} không tồn tại`);
        }
        if (datVe.nguoi_dung_id !== dto.nguoi_dung_id) {
          throw new BadRequestException('Đặt vé không thuộc về người dùng này');
        }
        if (datVe.trang_thai !== 'CHO_THANH_TOAN') {
          throw new ConflictException(
            `Đặt vé ID ${dto.dat_ve_id} đang ở trạng thái ${datVe.trang_thai}, không thể tạo đơn hàng`,
          );
        }
        if (datVe.don_hang) {
          throw new ConflictException(`Đặt vé ID ${dto.dat_ve_id} đã có đơn hàng`);
        }

        if (dto.khuyen_mai_id !== undefined) {
          const khuyenMai = await tx.khuyenMai.findUnique({
            where: { id: dto.khuyen_mai_id },
            select: { id: true },
          });
          if (!khuyenMai) {
            throw new NotFoundException(`Khuyến mãi ID ${dto.khuyen_mai_id} không tồn tại`);
          }
        }

        const donHang = await tx.donHang.create({
          data: {
            nguoi_dung_id: dto.nguoi_dung_id,
            dat_ve_id: dto.dat_ve_id,
            khuyen_mai_id: dto.khuyen_mai_id ?? null,
            so_tien_giam: dto.so_tien_giam ?? 0,
            tong_tien: 0,
            trang_thai: 'CHO_THANH_TOAN',
          },
        });

        if (dto.combos && dto.combos.length > 0) {
          const merged = this.mergeComboItems(dto.combos);
          const comboIds = [...merged.keys()];
          const combos = await tx.combo.findMany({
            where: { id: { in: comboIds } },
          });
          const comboMap = new Map(combos.map((c) => [c.id, c]));

          for (const [comboId, soLuong] of merged.entries()) {
            const combo = comboMap.get(comboId);
            if (!combo) {
              throw new NotFoundException(`Combo ID ${comboId} không tồn tại`);
            }
            if (!combo.dang_ban) {
              throw new BadRequestException(`Combo "${combo.ten}" hiện đã ngừng bán`);
            }
            if (combo.ton_kho < soLuong) {
              throw new BadRequestException(
                `Combo "${combo.ten}" không đủ tồn kho (còn ${combo.ton_kho}, cần ${soLuong})`,
              );
            }

            await tx.donHangCombo.create({
              data: {
                don_hang_id: donHang.id,
                combo_id: comboId,
                so_luong: soLuong,
                don_gia: combo.gia,
              },
            });
          }
        }

        const totalRows = await tx.$queryRaw<Array<{ tong_tien: unknown }>>`
          SELECT fn_tinh_tong_tien_don(${donHang.id}) AS tong_tien
        `;
        const tongTien = Number(totalRows[0]?.tong_tien ?? 0);

        await tx.donHang.update({
          where: { id: donHang.id },
          data: { tong_tien: tongTien },
        });

        return donHang.id;
      });

      return this.findOne(createdId);
    } catch (error) {
      mapDatabaseError(error);
    }
  }

  async addCombos(id: number, dto: AddComboDto) {
    try {
      await this.prisma.$transaction(async (tx) => {
        const donHang = await tx.donHang.findUnique({
          where: { id },
        });
        if (!donHang) {
          throw new NotFoundException(`Đơn hàng ID ${id} không tồn tại`);
        }
        if (donHang.trang_thai !== 'CHO_THANH_TOAN') {
          throw new ConflictException(
            `Đơn hàng ID ${id} đang ở trạng thái ${donHang.trang_thai}, không thể thêm combo`,
          );
        }

        const merged = this.mergeComboItems(dto.combos);
        const comboIds = [...merged.keys()];
        const combos = await tx.combo.findMany({
          where: { id: { in: comboIds } },
        });
        const comboMap = new Map(combos.map((c) => [c.id, c]));

        for (const [comboId, addQty] of merged.entries()) {
          const combo = comboMap.get(comboId);
          if (!combo) {
            throw new NotFoundException(`Combo ID ${comboId} không tồn tại`);
          }
          if (!combo.dang_ban) {
            throw new BadRequestException(`Combo "${combo.ten}" hiện đã ngừng bán`);
          }

          const existing = await tx.donHangCombo.findUnique({
            where: {
              don_hang_id_combo_id: {
                don_hang_id: id,
                combo_id: comboId,
              },
            },
          });

          const newQty = (existing?.so_luong ?? 0) + addQty;
          if (combo.ton_kho < newQty) {
            throw new BadRequestException(
              `Combo "${combo.ten}" không đủ tồn kho (còn ${combo.ton_kho}, cần ${newQty})`,
            );
          }

          if (existing) {
            await tx.donHangCombo.update({
              where: {
                don_hang_id_combo_id: {
                  don_hang_id: id,
                  combo_id: comboId,
                },
              },
              data: {
                so_luong: newQty,
                don_gia: combo.gia,
              },
            });
          } else {
            await tx.donHangCombo.create({
              data: {
                don_hang_id: id,
                combo_id: comboId,
                so_luong: newQty,
                don_gia: combo.gia,
              },
            });
          }
        }

        const totalRows = await tx.$queryRaw<Array<{ tong_tien: unknown }>>`
          SELECT fn_tinh_tong_tien_don(${id}) AS tong_tien
        `;
        const tongTien = Number(totalRows[0]?.tong_tien ?? 0);

        await tx.donHang.update({
          where: { id },
          data: { tong_tien: tongTien },
        });
      });

      return this.findOne(id);
    } catch (error) {
      mapDatabaseError(error);
    }
  }

  async cancel(id: number) {
    const donHang = await this.prisma.donHang.findUnique({ where: { id } });
    if (!donHang) {
      throw new NotFoundException(`Đơn hàng ID ${id} không tồn tại`);
    }
    if (donHang.trang_thai === 'DA_THANH_TOAN') {
      throw new ConflictException(`Đơn hàng ID ${id} đã thanh toán, không thể hủy`);
    }
    if (donHang.trang_thai === 'DA_HUY') {
      throw new ConflictException(`Đơn hàng ID ${id} đã bị hủy trước đó`);
    }

    return this.prisma.donHang.update({
      where: { id },
      data: { trang_thai: 'DA_HUY' },
    });
  }
}
