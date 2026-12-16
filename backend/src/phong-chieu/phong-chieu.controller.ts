import { Controller, Get, Post, Body } from '@nestjs/common';
import { PhongChieuService } from './phong-chieu.service.js';
import { CreatePhongChieuDto } from './dto/create-phong-chieu.dto.js';

// @Controller('phong-chieu') nghia la moi duong dan bat dau bang /phong-chieu deu vao day.
@Controller('phong-chieu')
export class PhongChieuController {
  constructor(private readonly phongChieuService: PhongChieuService) {}

  // GET http://localhost:3000/phong-chieu -> tra ve danh sach phong chieu.
  @Get()
  findAll() {
    return this.phongChieuService.findAll();
  }

  // POST http://localhost:3000/phong-chieu
  // Body JSON: { "rap_id": 1, "ten_phong": "Phong 1", "loai_phong": "2D" }
  @Post()
  create(@Body() dto: CreatePhongChieuDto) {
    return this.phongChieuService.create(dto);
  }
}
