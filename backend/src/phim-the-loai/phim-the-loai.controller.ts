import { Controller, Get, Post, Body } from '@nestjs/common';
import { PhimTheLoaiService } from './phim-the-loai.service.js';
import { CreatePhimTheLoaiDto } from './dto/create-phim-the-loai.dto.js';

@Controller('phim-the-loai')
export class PhimTheLoaiController {
  constructor(private readonly phimTheLoaiService: PhimTheLoaiService) {}
  @Get()
  findAll() { return this.phimTheLoaiService.findAll(); }
  @Post()
  create(@Body() dto: CreatePhimTheLoaiDto) { return this.phimTheLoaiService.create(dto); }
}
