import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseIntPipe,
  Post,
  Query,
} from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { DatVeService } from './dat-ve.service.js';
import { DatVeDto } from './dto/dat-ve.dto.js';
import { GiuGheDto } from './dto/giu-ghe.dto.js';
import { HuyDatVeDto } from './dto/huy-dat-ve.dto.js';

@ApiTags('Đặt vé & Ghế (A)')
@Controller('dat-ve')
export class DatVeController {
  constructor(private readonly datVeService: DatVeService) {}

  @Get('suat-chieu/:suatChieuId/ghe')
  @ApiOperation({ summary: 'Lấy sơ đồ ghế và trạng thái (TRONG / DANG_GIU / DA_DAT / BAO_TRI)' })
  @ApiResponse({ status: 200, description: 'Danh sách ghế của suất chiếu' })
  @ApiResponse({ status: 404, description: 'Không tìm thấy suất chiếu' })
  laySoDoGhe(@Param('suatChieuId', ParseIntPipe) suatChieuId: number) {
    return this.datVeService.laySoDoGhe(suatChieuId);
  }

  @Post('giu-ghe')
  @ApiOperation({ summary: 'Giữ ghế tạm thời qua sp_giu_ghe' })
  @ApiResponse({ status: 201, description: 'Giữ ghế thành công' })
  @ApiResponse({ status: 409, description: 'Ghế đang được người khác giữ hoặc đã đặt' })
  giuGhe(@Body() dto: GiuGheDto) {
    return this.datVeService.giuGhe(dto);
  }

  @Post()
  @ApiOperation({
    summary: 'Đặt vé an toàn đồng thời qua sp_dat_ve (SELECT ... FOR UPDATE + UNIQUE)',
  })
  @ApiResponse({ status: 201, description: 'Đặt vé thành công' })
  @ApiResponse({ status: 409, description: 'Ghế đã bị đặt hoặc đang được giữ bởi người khác' })
  datVe(@Body() dto: DatVeDto) {
    return this.datVeService.datVe(dto);
  }

  @Post('unsafe')
  @ApiOperation({
    summary: '[Demo lỗi đồng thời] Đặt vé KHÔNG khóa hàng — chỉ dùng cho test tái hiện lỗi k6',
  })
  @ApiResponse({ status: 201, description: 'Đặt vé thành công' })
  @ApiResponse({ status: 409, description: 'Phát hiện ghế đã đặt (khi không race)' })
  datVeKhongKhoa(@Body() dto: DatVeDto) {
    return this.datVeService.datVeKhongKhoa(dto);
  }

  @Post(':id/huy')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Hủy đặt vé qua sp_huy_dat_ve để giải phóng ghế' })
  @ApiResponse({ status: 200, description: 'Hủy đặt vé thành công' })
  huyDatVe(
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: HuyDatVeDto,
  ) {
    return this.datVeService.huyDatVe(id, dto.nguoiDungId);
  }

  @Get('lich-su')
  @ApiOperation({ summary: 'Xem lịch sử đặt vé của người dùng' })
  lichSu(@Query('nguoiDungId', ParseIntPipe) nguoiDungId: number) {
    return this.datVeService.lichSuDatVe(nguoiDungId);
  }
}
