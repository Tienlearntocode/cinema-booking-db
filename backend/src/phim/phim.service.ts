import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreatePhimDto } from './dto/create-phim.dto.js';

// Service = noi xu ly logic, giong @Service ben Spring Boot.
// Controller chi goi Service, Service moi goi Prisma (DB). Khong goi DB truc tiep tu Controller.
// PrismaService o repo giong het mini starter: extends PrismaClient, nen goi prisma.phim nhu cu.
@Injectable()
export class PhimService {
  constructor(private readonly prisma: PrismaService) {}

  // Lay tat ca phim, sap xep theo id tang dan: 1 Doraemon, 2 Avengers.
  // Prisma dich dong nay thanh SQL: SELECT * FROM "phim" ORDER BY "id" ASC
  findAll() {
    return this.prisma.phim.findMany({ orderBy: { id: 'asc' } });
  }

  // Them 1 phim moi.
  // Prisma dich thanh SQL: INSERT INTO "phim" ("ten_phim", "thoi_luong", ...) VALUES (...)
  create(dto: CreatePhimDto) {
    return this.prisma.phim.create({ data: dto });
  }
}
