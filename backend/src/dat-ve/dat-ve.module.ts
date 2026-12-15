import { Module } from '@nestjs/common';
import { DatVeController } from './dat-ve.controller.js';
import { DatVeService } from './dat-ve.service.js';

@Module({
  controllers: [DatVeController],
  providers: [DatVeService],
  exports: [DatVeService],
})
export class DatVeModule {}
