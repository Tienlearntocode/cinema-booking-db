import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { mapDatabaseError } from '../common/pg-error.util.js';
import { ThanhToanDto } from './dto/thanh-toan.dto.js';

@Injectable()
export class ThanhToanService {
  constructor(private readonly prisma: PrismaService) {}

  async pay(dto: ThanhToanDto) {
    try {
      const result = await this.prisma.$queryRaw<
        Array<{ p_thanh_toan_id: number | null }>
      >`
        CALL sp_thanh_toan(
          ${dto.don_hang_id}::INTEGER,
          ${dto.phuong_thuc}::phuong_thuc_thanh_toan,
          ${dto.so_tien ?? null}::NUMERIC(12, 0),
          NULL
        )
      `;

      const thanhToanId = result[0]?.p_thanh_toan_id;

      const donHang = await this.prisma.donHang.findUnique({
        where: { id: dto.don_hang_id },
        include: {
          dat_ve: { include: { ve: true } },
          thanh_toan: { orderBy: { thanh_toan_luc: 'desc' } },
        },
      });

      return {
        thanh_toan_id: thanhToanId ?? donHang?.thanh_toan[0]?.id ?? null,
        don_hang: donHang,
      };
    } catch (error) {
      mapDatabaseError(error);
    }
  }

  async findByOrder(donHangId: number) {
    const donHang = await this.prisma.donHang.findUnique({
      where: { id: donHangId },
      select: { id: true },
    });
    if (!donHang) {
      throw new NotFoundException(`Đơn hàng ID ${donHangId} không tồn tại`);
    }

    return this.prisma.thanhToan.findMany({
      where: { don_hang_id: donHangId },
      orderBy: { thanh_toan_luc: 'desc' },
    });
  }
}
