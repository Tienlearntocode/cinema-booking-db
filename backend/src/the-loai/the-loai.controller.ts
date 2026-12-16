import { Controller, Get, Post, Body } from '@nestjs/common';
import { TheLoaiService } from './the-loai.service.js';
import { CreateTheLoaiDto } from './dto/create-the-loai.dto.js';

@Controller('the-loai')
export class TheLoaiController {
  constructor(private readonly theLoaiService: TheLoaiService) {}
  @Get()
  findAll() { return this.theLoaiService.findAll(); }
  @Post()
  create(@Body() dto: CreateTheLoaiDto) { return this.theLoaiService.create(dto); }
}
