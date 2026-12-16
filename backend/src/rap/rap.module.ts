import { Module } from '@nestjs/common';
import { RapController } from './rap.controller.js';
import { RapService } from './rap.service.js';
import { PrismaModule } from '../prisma/prisma.module.js';

// Gom Controller + Service cua Rap lai, giong PhimModule.
@Module({
  imports: [PrismaModule],
  controllers: [RapController],
  providers: [RapService],
})
export class RapModule {}
