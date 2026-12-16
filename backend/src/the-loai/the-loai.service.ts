import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateTheLoaiDto } from './dto/create-the-loai.dto.js';

// Model TheLoai nen Prisma Client goi la prisma.theLoai.
@Injectable()
export class TheLoaiService {
  constructor(private readonly prisma: PrismaService) {}
  findAll() {
    return this.prisma.theLoai.findMany({ orderBy: { id: 'asc' } });
  }
  create(dto: CreateTheLoaiDto) {
    return this.prisma.theLoai.create({ data: dto });
  }
}
