import { Module } from '@nestjs/common';
import { PrismaModule } from '../prisma/prisma.module.js';
import { EController } from './e.controller.js';
import { EService } from './e.service.js';

@Module({
  imports: [PrismaModule],
  controllers: [EController],
  providers: [EService],
})
export class EModule {}
