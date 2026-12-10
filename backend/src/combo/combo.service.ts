import {
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { mapDatabaseError } from '../common/pg-error.util.js';
import { CreateComboDto } from './dto/create-combo.dto.js';
import { UpdateComboDto } from './dto/update-combo.dto.js';

export interface ComboChuaBanRow {
  combo_id: number;
  ten: string;
  gia: number;
  ton_kho: number;
  dang_ban: boolean;
}

@Injectable()
export class ComboService {
  constructor(private readonly prisma: PrismaService) {}

  findAll(dangBan?: boolean) {
    return this.prisma.combo.findMany({
      where: dangBan === undefined ? undefined : { dang_ban: dangBan },
      orderBy: { id: 'asc' },
    });
  }

  async findNeverSold(): Promise<ComboChuaBanRow[]> {
    const rows = await this.prisma.$queryRaw<
      Array<{
        combo_id: number;
        ten: string;
        gia: unknown;
        ton_kho: number;
        dang_ban: boolean;
      }>
    >`
      SELECT
        c.id AS combo_id,
        c.ten,
        c.gia,
        c.ton_kho,
        c.dang_ban
      FROM combo c
      LEFT JOIN (
        SELECT DISTINCT dhc.combo_id
        FROM don_hang_combo dhc
        JOIN don_hang dh ON dh.id = dhc.don_hang_id
        WHERE dh.trang_thai = 'DA_THANH_TOAN'
      ) da_ban ON da_ban.combo_id = c.id
      WHERE da_ban.combo_id IS NULL
      ORDER BY c.id ASC
    `;

    return rows.map((row) => ({
      combo_id: Number(row.combo_id),
      ten: row.ten,
      gia: Number(row.gia),
      ton_kho: Number(row.ton_kho),
      dang_ban: row.dang_ban,
    }));
  }

  async findOne(id: number) {
    const combo = await this.prisma.combo.findUnique({ where: { id } });
    if (!combo) {
      throw new NotFoundException(`Combo ID ${id} không tồn tại`);
    }
    return combo;
  }

  async create(dto: CreateComboDto) {
    try {
      return await this.prisma.combo.create({
        data: {
          ten: dto.ten,
          mo_ta: dto.mo_ta,
          gia: dto.gia,
          ton_kho: dto.ton_kho ?? 0,
          dang_ban: dto.dang_ban ?? true,
        },
      });
    } catch (error) {
      mapDatabaseError(error);
    }
  }

  async update(id: number, dto: UpdateComboDto) {
    await this.findOne(id);
    try {
      return await this.prisma.combo.update({
        where: { id },
        data: dto,
      });
    } catch (error) {
      mapDatabaseError(error);
    }
  }

  async remove(id: number) {
    await this.findOne(id);
    const usedCount = await this.prisma.donHangCombo.count({
      where: { combo_id: id },
    });
    if (usedCount > 0) {
      throw new ConflictException(
        `Combo ID ${id} đã xuất hiện trong đơn hàng, hãy chuyển dang_ban = false thay vì xóa`,
      );
    }
    return this.prisma.combo.delete({ where: { id } });
  }
}
