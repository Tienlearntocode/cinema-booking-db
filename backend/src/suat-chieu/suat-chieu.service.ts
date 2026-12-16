import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateSuatChieuDto } from './dto/create-suat-chieu.dto.js';

// Model SuatChieu nen Prisma Client goi la prisma.suatChieu.
@Injectable()
export class SuatChieuService {
  constructor(private readonly prisma: PrismaService) {}
  findAll() {
    return this.prisma.suatChieu.findMany({ orderBy: { id: 'asc' } });
  }
  create(dto: CreateSuatChieuDto) {
    return this.prisma.suatChieu.create({ data: dto });
  }
}
