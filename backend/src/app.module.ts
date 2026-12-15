import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { ComboModule } from './combo/combo.module.js';
import { DoanhThuModule } from './doanh-thu/doanh-thu.module.js';
import { DonHangModule } from './don-hang/don-hang.module.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { ThanhToanModule } from './thanh-toan/thanh-toan.module.js';

@Module({
  imports: [
    PrismaModule,
    ComboModule,
    DonHangModule,
    ThanhToanModule,
    DoanhThuModule,
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
