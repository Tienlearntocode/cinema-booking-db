import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { DatVeModule } from './dat-ve/dat-ve.module.js';

@Module({
  imports: [PrismaModule, DatVeModule],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
