import { Module } from '@nestjs/common';
import { TheLoaiController } from './the-loai.controller.js';
import { TheLoaiService } from './the-loai.service.js';
import { PrismaModule } from '../prisma/prisma.module.js';

@Module({
  imports: [PrismaModule],
  controllers: [TheLoaiController],
  providers: [TheLoaiService],
})
export class TheLoaiModule {}
