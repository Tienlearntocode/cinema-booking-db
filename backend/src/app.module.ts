import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { ComboModule } from './combo/combo.module.js';
import { DoanhThuModule } from './doanh-thu/doanh-thu.module.js';
import { DonHangModule } from './don-hang/don-hang.module.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { PhimModule } from './phim/phim.module.js';
import { RapModule } from './rap/rap.module.js';
import { PhongChieuModule } from './phong-chieu/phong-chieu.module.js';
import { GheModule } from './ghe/ghe.module.js';
import { SuatChieuModule } from './suat-chieu/suat-chieu.module.js';
import { TheLoaiModule } from './the-loai/the-loai.module.js';
import { PhimTheLoaiModule } from './phim-the-loai/phim-the-loai.module.js';
import { EModule } from './e/e.module.js';
import { DatVeModule } from './dat-ve/dat-ve.module.js';

@Module({
  imports: [
    PrismaModule,
    ComboModule,
    DoanhThuModule,
    DonHangModule,
    PhimModule,
    RapModule,
    PhongChieuModule,
    GheModule,
    SuatChieuModule,
    TheLoaiModule,
    PhimTheLoaiModule,
    EModule,
    DatVeModule,
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
