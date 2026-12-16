import { Module } from '@nestjs/common';
import { PhimTheLoaiController } from './phim-the-loai.controller.js';
import { PhimTheLoaiService } from './phim-the-loai.service.js';
import { PrismaModule } from '../prisma/prisma.module.js';

@Module({
  imports: [PrismaModule],
  controllers: [PhimTheLoaiController],
  providers: [PhimTheLoaiService],
})
export class PhimTheLoaiModule {}
