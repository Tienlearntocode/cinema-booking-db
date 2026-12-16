// DTO = hinh dang du lieu gui len khi them rap (POST /rap) - ban repo.
// Ten truong lay dung tu model Rap trong schema.prisma:
// ten_rap, dia_chi, thanh_pho bat buoc; so_dien_thoai co the khong gui.
// Vi du body: { "ten_rap": "CGV Ha Dong", "dia_chi": "Ha Dong", "thanh_pho": "Ha Noi" }
export class CreateRapDto {
  ten_rap!: string; // bat buoc, ten rap, vi du "CGV Ha Dong"
  dia_chi!: string; // bat buoc, dia chi rap
  thanh_pho!: string; // bat buoc, thanh pho, vi du "Ha Noi"
  so_dien_thoai?: string; // dau ? nghia la co the khong gui
}
