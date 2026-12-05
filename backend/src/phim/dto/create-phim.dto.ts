// DTO = hinh dang du lieu gui len khi them phim (POST /phim) - ban repo.
// Khac mini starter: dung ten truong snake_case theo schema.prisma cua repo.
// Vi du body gui len: { "ten_phim": "Conan", "mo_ta": "Hoat hinh", "thoi_luong": 110 }
export class CreatePhimDto {
  ten_phim!: string; // bat buoc, giong String ten ben Java, ten cot trong DB la ten_phim
  mo_ta?: string; // dau ? nghia la: co the khong gui
  thoi_luong!: number; // bat buoc, so phut, vi du 110
  ngay_khoi_chieu?: string; // neu gui thi dang "2026-12-25", Prisma tu doi sang Date
  gioi_han_tuoi?: number; // neu khong gui thi DB tu lay mac dinh 0
}
