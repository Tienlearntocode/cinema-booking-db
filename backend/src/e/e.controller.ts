import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Post,
  Query,
  ValidationPipe,
} from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import {
  KiemTraKhuyenMaiDto,
  TaoDanhGiaDto,
  TaoKhuyenMaiDto,
} from './khuyen-mai-dto.js';
import { EService } from './e.service.js';

@ApiTags('Khuyến mãi - thành viên - đánh giá')
@Controller()
export class EController {
  constructor(private readonly service: EService) {}

  @Post('khuyen-mai')
  @ApiOperation({ summary: 'Tạo mã khuyến mãi' })
  taoKhuyenMai(
    @Body(new ValidationPipe({ whitelist: true, transform: true }))
    dto: TaoKhuyenMaiDto,
  ) {
    return this.service.taoKhuyenMai(dto);
  }

  @Get('khuyen-mai/:ma/check')
  @ApiOperation({ summary: 'Kiểm tra mã và tính số tiền giảm' })
  kiemTraKhuyenMai(
    @Param('ma') ma: string,
    @Query(new ValidationPipe({ whitelist: true, transform: true }))
    dto: KiemTraKhuyenMaiDto,
  ) {
    return this.service.kiemTraKhuyenMai(ma, dto);
  }

  @Post('danh-gia')
  @ApiOperation({ summary: 'Gửi đánh giá phim' })
  taoDanhGia(
    @Body(new ValidationPipe({ whitelist: true, transform: true }))
    dto: TaoDanhGiaDto,
  ) {
    return this.service.taoDanhGia(dto);
  }

  @Get('phim/:phimId/danh-gia')
  @ApiOperation({ summary: 'Xem đánh giá và điểm trung bình của phim' })
  layDanhGiaPhim(@Param('phimId', ParseIntPipe) phimId: number) {
    return this.service.layDanhGiaPhim(phimId);
  }

  @Get('the-thanh-vien/:nguoiDungId')
  @ApiOperation({ summary: 'Xem thẻ thành viên' })
  layTheThanhVien(
    @Param('nguoiDungId', ParseIntPipe) nguoiDungId: number,
  ) {
    return this.service.layTheThanhVien(nguoiDungId);
  }

  @Post('don-hang/:donHangId/cong-diem-thanh-vien')
  @ApiOperation({ summary: 'Cộng điểm sau khi đơn hoàn tất thanh toán' })
  async congDiem(@Param('donHangId', ParseIntPipe) donHangId: number) {
    await this.service.congDiemTheoDonHang(donHangId);
    return { message: 'Đã cộng điểm tích lũy', don_hang_id: donHangId };
  }
}
