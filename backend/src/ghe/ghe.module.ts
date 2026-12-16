import { Module } from '@nestjs/common';
import { GheController } from './ghe.controller.js';
import { GheService } from './ghe.service.js';
import { PrismaModule } from '../prisma/prisma.module.js';

@Module({
  imports: [PrismaModule],
  controllers: [GheController],
  providers: [GheService],
})
export class GheModule {}
