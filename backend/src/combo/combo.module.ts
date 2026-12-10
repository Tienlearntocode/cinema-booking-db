import { Module } from '@nestjs/common';
import { ComboController } from './combo.controller.js';
import { ComboService } from './combo.service.js';

@Module({
  controllers: [ComboController],
  providers: [ComboService],
  exports: [ComboService],
})
export class ComboModule {}
