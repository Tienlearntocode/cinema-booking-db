// DTO them suat chieu (POST /suat-chieu). Field theo model SuatChieu.
// phim_id, phong_id la khoa ngoai: phim va phong phai ton tai truoc.
// gio_bat_dau, gio_ket_thuc gui dang chuoi ISO, vi du "2026-12-20T19:00:00.000Z".
// gia_ve la so, vi du 90000. Trong DB cot nay kieu Decimal(12,0).
// Vi du: { "phim_id": 1, "phong_id": 1, "gio_bat_dau": "2026-12-20T19:00:00.000Z", "gio_ket_thuc": "2026-12-20T21:00:00.000Z", "gia_ve": 90000 }
export class CreateSuatChieuDto {
  phim_id!: number;
  phong_id!: number;
  gio_bat_dau!: string;
  gio_ket_thuc!: string;
  gia_ve!: number;
}
