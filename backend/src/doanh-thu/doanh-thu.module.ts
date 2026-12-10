import { Module } from '@nestjs/common';
import { ComboModule } from '../combo/combo.module.js';
import { DoanhThuController } from './doanh-thu.controller.js';
import { DoanhThuService } from './doanh-thu.service.js';

@Module({
  imports: [ComboModule],
  controllers: [DoanhThuController],
  providers: [DoanhThuService],
})
export class DoanhThuModule {}
