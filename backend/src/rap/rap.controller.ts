import { Controller, Get, Post, Body } from '@nestjs/common';
import { RapService } from './rap.service.js';
import { CreateRapDto } from './dto/create-rap.dto.js';

// Controller = noi nhan yeu cau tu trinh duyet, giong @RestController ben Spring Boot.
// @Controller('rap') nghia la moi duong dan bat dau bang /rap deu vao day.
@Controller('rap')
export class RapController {
  constructor(private readonly rapService: RapService) {}

  // GET http://localhost:3000/rap -> tra ve danh sach rap.
  @Get()
  findAll() {
    return this.rapService.findAll();
  }

  // POST http://localhost:3000/rap
  // Body JSON: { "ten_rap": "CGV Ha Dong", "dia_chi": "Ha Dong", "thanh_pho": "Ha Noi" }
  // Phai tao Rap truoc, roi moi tao PhongChieu duoc, vi PhongChieu.rap_id la khoa ngoai sang Rap.id.
  @Post()
  create(@Body() dto: CreateRapDto) {
    return this.rapService.create(dto);
  }
}
