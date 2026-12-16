import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { PhimModule } from './phim/phim.module.js';
import { RapModule } from './rap/rap.module.js';
import { PhongChieuModule } from './phong-chieu/phong-chieu.module.js';
import { GheModule } from './ghe/ghe.module.js';
import { SuatChieuModule } from './suat-chieu/suat-chieu.module.js';
import { TheLoaiModule } from './the-loai/the-loai.module.js';
import { PhimTheLoaiModule } from './phim-the-loai/phim-the-loai.module.js';


@Module({ 
  imports: [PrismaModule, PhimModule, RapModule, PhongChieuModule, GheModule, SuatChieuModule, TheLoaiModule, PhimTheLoaiModule],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
