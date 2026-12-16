import { Controller, Get, Post, Body } from '@nestjs/common';
import { GheService } from './ghe.service.js';
import { CreateGheDto } from './dto/create-ghe.dto.js';

@Controller('ghe')
export class GheController {
  constructor(private readonly gheService: GheService) {}
  @Get()
  findAll() { return this.gheService.findAll(); }
  @Post()
  create(@Body() dto: CreateGheDto) { return this.gheService.create(dto); }
}
