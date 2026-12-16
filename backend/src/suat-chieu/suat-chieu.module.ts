import { Module } from '@nestjs/common';
import { SuatChieuController } from './suat-chieu.controller.js';
import { SuatChieuService } from './suat-chieu.service.js';
import { PrismaModule } from '../prisma/prisma.module.js';

@Module({
  imports: [PrismaModule],
  controllers: [SuatChieuController],
  providers: [SuatChieuService],
})
export class SuatChieuModule {}
