import { Module } from '@nestjs/common';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { PhimModule } from './phim/phim.module.js';


@Module({ 
  imports: [PrismaModule, PhimModule],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
