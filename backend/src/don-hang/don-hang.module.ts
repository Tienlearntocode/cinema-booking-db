import { Module } from '@nestjs/common';
import { DonHangController } from './don-hang.controller.js';
import { DonHangService } from './don-hang.service.js';

@Module({
  controllers: [DonHangController],
  providers: [DonHangService],
  exports: [DonHangService],
})
export class DonHangModule {}
