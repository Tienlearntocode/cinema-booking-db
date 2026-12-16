// DTO = hinh dang du lieu gui len khi them phong chieu (POST /phong-chieu) - ban repo.
// Ten truong lay dung tu model PhongChieu trong schema.prisma:
// rap_id, ten_phong bat buoc; loai_phong neu khong gui thi DB tu lay mac dinh "2D".
// Vi du body: { "rap_id": 1, "ten_phong": "Phong 1", "loai_phong": "2D" }
// Chu y: rap_id phai la id cua 1 rap da ton tai, khong thi loi khoa ngoai.
// @@unique([rap_id, ten_phong]) nghia la trong cung 1 rap, ten phong khong duoc trung.
export class CreatePhongChieuDto {
  rap_id!: number; // bat buoc, id cua rap, vi du 1
  ten_phong!: string; // bat buoc, ten phong, vi du "Phong 1"
  loai_phong?: string; // neu khong gui thi mac dinh "2D", co the la "3D", "IMAX"
}
