import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreatePhimTheLoaiDto } from './dto/create-phim-the-loai.dto.js';

// Model PhimTheLoai nen Prisma Client goi la prisma.phimTheLoai.
// Bang nay khong co cot id rieng, khoa chinh la cap (phim_id, the_loai_id),
// nen sap xep theo phim_id roi the_loai_id.
@Injectable()
export class PhimTheLoaiService {
  constructor(private readonly prisma: PrismaService) {}
  findAll() {
    return this.prisma.phimTheLoai.findMany({
      orderBy: [{ phim_id: 'asc' }, { the_loai_id: 'asc' }],
    });
  }
  create(dto: CreatePhimTheLoaiDto) {
    return this.prisma.phimTheLoai.create({ data: dto });
  }
}
