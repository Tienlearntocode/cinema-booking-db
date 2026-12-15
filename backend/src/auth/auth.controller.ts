// ============================================================
// [M4-C] Auth Controller: Dang ky, Dang nhap, Ho so, Nguoi dung & Audit Log
// Tac gia: C - Bui Xuan Sang
// ============================================================

import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { AuthService } from './auth.service.js';
import { CurrentUser } from './decorators/current-user.decorator.js';
import { Roles } from './decorators/roles.decorator.js';
import { DangKyDto } from './dto/dang-ky.dto.js';
import { DangNhapDto } from './dto/dang-nhap.dto.js';
import { NhatKyQueryDto } from './dto/nhat-ky-query.dto.js';
import { JwtAuthGuard } from './guards/jwt-auth.guard.js';
import { RolesGuard } from './guards/roles.guard.js';
import type { AuthenticatedUser } from './types/auth-user.type.js';

@ApiTags('Xac thuc & Bao mat (Auth)')
@Controller('api/auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Post('dang-ky')
  @ApiOperation({ summary: 'Dang ky tai khoan moi (hash mat khau bang Argon2id)' })
  @ApiResponse({ status: 201, description: 'Dang ky thanh cong' })
  @ApiResponse({ status: 400, description: 'Du lieu dau vao khong hop le' })
  @ApiResponse({ status: 409, description: 'Email da ton tai' })
  async dangKy(@Body() dto: DangKyDto) {
    return this.authService.dangKy(dto);
  }

  @Post('dang-nhap')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Dang nhap va nhan JWT access token' })
  @ApiResponse({ status: 200, description: 'Dang nhap thanh cong' })
  @ApiResponse({ status: 401, description: 'Email hoac mat khau khong dung' })
  async dangNhap(@Body() dto: DangNhapDto) {
    return this.authService.dangNhap(dto);
  }

  @Get('ho-so')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Xem thong tin ca nhan an toan (an mat khau, che SDT)' })
  @ApiResponse({ status: 200, description: 'Thong tin ho so ca nhan' })
  @ApiResponse({ status: 401, description: 'Chua dang nhap hoac token het han' })
  async hoSo(@CurrentUser() user: AuthenticatedUser) {
    const profile = await this.authService.layHoSo(user.id);
    return { nguoi_dung: profile };
  }

  @Get('nguoi-dung')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles('admin', 'nhan_vien')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Danh sach nguoi dung an toan (chi admin / nhan_vien)' })
  @ApiResponse({ status: 200, description: 'Danh sach nguoi dung da che thong tin nhay cam' })
  @ApiResponse({ status: 403, description: 'Khong du quyen truy cap' })
  async danhSachNguoiDung() {
    const danhSach = await this.authService.layDanhSachNguoiDungAnToan();
    return { danh_sach: danhSach };
  }

  @Get('kiem-toan')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles('admin')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Tra cuu nhat ky kiem toan (chi admin)' })
  @ApiResponse({ status: 200, description: 'Danh sach ban ghi nhat_ky_kiem_toan' })
  @ApiResponse({ status: 403, description: 'Chi admin moi duoc xem nhat ky kiem toan' })
  async nhatKyKiemToan(@Query() query: NhatKyQueryDto) {
    const nhatKy = await this.authService.layNhatKyKiemToan(query);
    return { nhat_ky: nhatKy };
  }
}
