// DTO noi phim voi the loai (POST /phim-the-loai).
// Bang PhimTheLoai chi co 2 cot: phim_id va the_loai_id, gop lai la khoa chinh @@id.
// Vi du Conan (phim_id 1) la Hoat hinh (the_loai_id 1): { "phim_id": 1, "the_loai_id": 1 }
export class CreatePhimTheLoaiDto {
  phim_id!: number;
  the_loai_id!: number;
}
