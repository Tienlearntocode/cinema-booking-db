import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateGheDto } from './dto/create-ghe.dto.js';

@Injectable()
export class GheService {
  constructor(private readonly prisma: PrismaService) {}
  findAll() {
    return this.prisma.ghe.findMany({ orderBy: { id: 'asc' } });
  }
  create(dto: CreateGheDto) {
    return this.prisma.ghe.create({ data: dto });
  }
}
