import { Body, Controller, Get, Param, ParseIntPipe, Post } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ThanhToanDto } from './dto/thanh-toan.dto.js';
import { ThanhToanService } from './thanh-toan.service.js';

@ApiTags('Thanh toán')
@Controller('thanh-toan')
export class ThanhToanController {
  constructor(private readonly thanhToanService: ThanhToanService) {}

  @Post()
  @ApiOperation({ summary: 'Thanh toán đơn hàng qua stored procedure sp_thanh_toan()' })
  pay(@Body() dto: ThanhToanDto) {
    return this.thanhToanService.pay(dto);
  }

  @Get('don-hang/:donHangId')
  @ApiOperation({ summary: 'Lấy lịch sử giao dịch thanh toán theo đơn hàng' })
  findByOrder(@Param('donHangId', ParseIntPipe) donHangId: number) {
    return this.thanhToanService.findByOrder(donHangId);
  }
}
