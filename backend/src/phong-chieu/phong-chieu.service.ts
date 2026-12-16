import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreatePhongChieuDto } from './dto/create-phong-chieu.dto.js';

// Service = noi xu ly logic, giong PhimService.
// Model ten la PhongChieu nen Prisma Client goi la prisma.phongChieu (chu p thuong).
@Injectable()
export class PhongChieuService {
  constructor(private readonly prisma: PrismaService) {}

  // Lay tat ca phong chieu, sap xep theo id tang dan.
  // Prisma dich thanh SQL: SELECT * FROM "phong_chieu" ORDER BY "id" ASC
  findAll() {
    return this.prisma.phongChieu.findMany({ orderBy: { id: 'asc' } });
  }

  // Them 1 phong chieu moi.
  // Neu rap_id khong ton tai -> loi khoa ngoai.
  // Neu trung ten_phong trong cung 1 rap -> loi @@unique([rap_id, ten_phong]).
  create(dto: CreatePhongChieuDto) {
    return this.prisma.phongChieu.create({ data: dto });
  }
}
