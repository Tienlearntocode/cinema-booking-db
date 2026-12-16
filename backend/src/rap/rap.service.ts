import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateRapDto } from './dto/create-rap.dto.js';

// Service = noi xu ly logic, giong @Service ben Spring Boot.
// Giong het PhimService, chi doi prisma.phim thanh prisma.rap.
@Injectable()
export class RapService {
  constructor(private readonly prisma: PrismaService) {}

  // Lay tat ca rap, sap xep theo id tang dan.
  // Prisma dich thanh SQL: SELECT * FROM "rap" ORDER BY "id" ASC
  findAll() {
    return this.prisma.rap.findMany({ orderBy: { id: 'asc' } });
  }

  // Them 1 rap moi.
  // Prisma dich thanh SQL: INSERT INTO "rap" ("ten_rap", "dia_chi", "thanh_pho", ...) VALUES (...)
  create(dto: CreateRapDto) {
    return this.prisma.rap.create({ data: dto });
  }
}
