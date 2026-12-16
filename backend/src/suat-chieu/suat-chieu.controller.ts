import { Controller, Get, Post, Body } from '@nestjs/common';
import { SuatChieuService } from './suat-chieu.service.js';
import { CreateSuatChieuDto } from './dto/create-suat-chieu.dto.js';

@Controller('suat-chieu')
export class SuatChieuController {
  constructor(private readonly suatChieuService: SuatChieuService) {}
  @Get()
  findAll() { return this.suatChieuService.findAll(); }
  @Post()
  create(@Body() dto: CreateSuatChieuDto) { return this.suatChieuService.create(dto); }
}
