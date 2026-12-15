import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseIntPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ApiOperation, ApiQuery, ApiTags } from '@nestjs/swagger';
import { ComboService } from './combo.service.js';
import { CreateComboDto } from './dto/create-combo.dto.js';
import { UpdateComboDto } from './dto/update-combo.dto.js';

@ApiTags('Combo')
@Controller('combo')
export class ComboController {
  constructor(private readonly comboService: ComboService) {}

  @Get()
  @ApiOperation({ summary: 'Lấy danh sách combo bắp nước' })
  @ApiQuery({ name: 'dang_ban', required: false, type: Boolean })
  findAll(@Query('dang_ban') dangBan?: string) {
    const parsedDangBan =
      dangBan === undefined
        ? undefined
        : dangBan === 'true'
          ? true
          : dangBan === 'false'
            ? false
            : undefined;
    return this.comboService.findAll(parsedDangBan);
  }

  @Get('chua-tung-ban')
  @ApiOperation({ summary: 'Tìm các combo chưa từng được bán (OUTER JOIN)' })
  findNeverSold() {
    return this.comboService.findNeverSold();
  }

  @Get(':id')
  @ApiOperation({ summary: 'Xem chi tiết combo theo ID' })
  findOne(@Param('id', ParseIntPipe) id: number) {
    return this.comboService.findOne(id);
  }

  @Post()
  @ApiOperation({ summary: 'Tạo combo mới' })
  create(@Body() dto: CreateComboDto) {
    return this.comboService.create(dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Cập nhật thông tin / tồn kho combo' })
  update(@Param('id', ParseIntPipe) id: number, @Body() dto: UpdateComboDto) {
    return this.comboService.update(id, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Xóa combo chưa từng phát sinh đơn hàng' })
  remove(@Param('id', ParseIntPipe) id: number) {
    return this.comboService.remove(id);
  }
}
