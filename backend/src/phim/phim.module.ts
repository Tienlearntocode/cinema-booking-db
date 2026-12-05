import { Module } from '@nestjs/common';
import { PhimController } from './phim.controller.js';
import { PhimService } from './phim.service.js';
import { PrismaModule } from '../prisma/prisma.module.js';

// Gom Controller + Service cua Phim lai.
// PrismaModule khong can viet lai, chi can import de PhimService dung duoc PrismaService.
@Module({
  imports: [PrismaModule],
  controllers: [PhimController],
  providers: [PhimService],
})
export class PhimModule {}
