import { Module } from '@nestjs/common';
import { PhongChieuController } from './phong-chieu.controller.js';
import { PhongChieuService } from './phong-chieu.service.js';
import { PrismaModule } from '../prisma/prisma.module.js';

// Gom Controller + Service cua PhongChieu lai, giong PhimModule.
@Module({
  imports: [PrismaModule],
  controllers: [PhongChieuController],
  providers: [PhongChieuService],
})
export class PhongChieuModule {}
