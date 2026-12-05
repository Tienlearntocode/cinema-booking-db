import { Controller, Get, Post, Body } from '@nestjs/common';
import { PhimService } from './phim.service.js';
import { CreatePhimDto } from './dto/create-phim.dto.js';

// Controller = noi nhan yeu cau tu trinh duyet / Postman, giong @RestController ben Spring Boot.
// @Controller('phim') nghia la: moi duong dan bat dau bang /phim deu vao day.
@Controller('phim')
export class PhimController {
  // NestJS tu "tiem" PhimService vao day (dependency injection),
  // giong @Autowired ben Spring ma ban da hoc.
  constructor(private readonly phimService: PhimService) {}

  // GET http://localhost:3000/phim -> tra ve danh sach phim.
  @Get()
  findAll() {
    return this.phimService.findAll();
  }

  // POST http://localhost:3000/phim, body JSON: { "ten_phim": "Conan", "thoi_luong": 110 }
  // Chu y: dung ten_phim / thoi_luong, khong dung ten / thoiLuong nhu mini starter nua.
  @Post()
  create(@Body() dto: CreatePhimDto) {
    return this.phimService.create(dto);
  }
}
