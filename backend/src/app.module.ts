import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { ComboModule } from './combo/combo.module.js';
import { DoanhThuModule } from './doanh-thu/doanh-thu.module.js';
import { DonHangModule } from './don-hang/don-hang.module.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { EModule } from './e/e.module.js';
import { DatVeModule } from './dat-ve/dat-ve.module.js';
@Module({
  imports: [PrismaModule, EModule, DatVeModule],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
