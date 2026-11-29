import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { EModule } from './e/e.module.js';

@Module({ 
  imports: [PrismaModule, EModule],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
