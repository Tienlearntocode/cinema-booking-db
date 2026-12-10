import { Controller, Get, Query } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ComboService } from '../combo/combo.service.js';
import { DoanhThuLuyKeQueryDto } from './dto/doanh-thu-query.dto.js';
import { DoanhThuService } from './doanh-thu.service.js';

@ApiTags('Doanh thu')
@Controller('doanh-thu')
export class DoanhThuController {
  constructor(
    private readonly doanhThuService: DoanhThuService,
    private readonly comboService: ComboService,
  ) {}

  @Get('theo-rap')
  @ApiOperation({ summary: 'Báo cáo doanh thu theo rạp (vw_doanh_thu_theo_rap)' })
  getByCinema() {
    return this.doanhThuService.getByCinema();
  }

  @Get('theo-phim')
  @ApiOperation({ summary: 'Báo cáo & xếp hạng doanh thu theo phim (RANK() OVER)' })
  getByMovie() {
    return this.doanhThuService.getByMovie();
  }

  @Get('theo-thang')
  @ApiOperation({ summary: 'Báo cáo doanh thu theo tháng (vw_doanh_thu_theo_thang)' })
  getByMonth() {
    return this.doanhThuService.getByMonth();
  }

  @Get('luy-ke')
  @ApiOperation({ summary: 'Doanh thu theo ngày và doanh thu lũy kế (Window Function)' })
  getCumulativeDaily(@Query() query: DoanhThuLuyKeQueryDto) {
    return this.doanhThuService.getCumulativeDaily(query.tu_ngay, query.den_ngay);
  }

  @Get('combo-chua-ban')
  @ApiOperation({ summary: 'Danh sách combo chưa từng được bán (OUTER JOIN)' })
  getNeverSoldCombos() {
    return this.comboService.findNeverSold();
  }

  @Get('phuong-thuc-thanh-toan')
  @ApiOperation({ summary: 'Thống kê doanh thu theo phương thức thanh toán' })
  getPaymentMethodStats() {
    return this.doanhThuService.getPaymentMethodStats();
  }
}
