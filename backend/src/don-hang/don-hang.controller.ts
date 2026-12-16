import {
  BadRequestException,
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ApiOperation, ApiQuery, ApiTags } from '@nestjs/swagger';
import { TrangThaiDonHang } from '@prisma/client';
import { AddComboDto } from './dto/add-combo.dto.js';
import { CreateDonHangDto } from './dto/create-don-hang.dto.js';
import { DonHangService } from './don-hang.service.js';

@ApiTags('Đơn hàng')
@Controller('don-hang')
export class DonHangController {
  constructor(private readonly donHangService: DonHangService) {}

  @Get()
  @ApiOperation({ summary: 'Lấy danh sách đơn hàng' })
  @ApiQuery({ name: 'nguoi_dung_id', required: false, type: Number })
  @ApiQuery({ name: 'trang_thai', required: false, enum: TrangThaiDonHang })
  findAll(
    @Query('nguoi_dung_id') nguoiDungId?: string,
    @Query('trang_thai') trangThai?: TrangThaiDonHang,
  ) {
    let parsedUserId: number | undefined;
    if (nguoiDungId !== undefined) {
      parsedUserId = Number(nguoiDungId);
      if (!Number.isInteger(parsedUserId) || parsedUserId <= 0) {
        throw new BadRequestException('nguoi_dung_id phải là số nguyên dương');
      }
    }
    if (trangThai !== undefined && !Object.values(TrangThaiDonHang).includes(trangThai)) {
      throw new BadRequestException('trang_thai không hợp lệ');
    }
    return this.donHangService.findAll(parsedUserId, trangThai);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Xem chi tiết đơn hàng (gồm vé, combo và tổng tiền)' })
  findOne(@Param('id', ParseIntPipe) id: number) {
    return this.donHangService.findOne(id);
  }

  @Get(':id/tong-tien')
  @ApiOperation({ summary: 'Tính chi tiết tiền đơn hàng qua fn_chi_tiet_tien_don()' })
  getBreakdown(@Param('id', ParseIntPipe) id: number) {
    return this.donHangService.getOrderAmountBreakdown(id);
  }

  @Post()
  @ApiOperation({ summary: 'Tạo đơn hàng mới từ đặt vé và danh sách combo (nếu có)' })
  create(@Body() dto: CreateDonHangDto) {
    return this.donHangService.create(dto);
  }

  @Post(':id/combo')
  @ApiOperation({ summary: 'Thêm combo vào đơn hàng đang chờ thanh toán' })
  addCombos(@Param('id', ParseIntPipe) id: number, @Body() dto: AddComboDto) {
    return this.donHangService.addCombos(id, dto);
  }

  @Patch(':id/huy')
  @ApiOperation({ summary: 'Hủy đơn hàng đang chờ thanh toán' })
  cancel(@Param('id', ParseIntPipe) id: number) {
    return this.donHangService.cancel(id);
  }
}
