// DTO them the loai (POST /the-loai). Field theo model TheLoai.
// ten bat buoc va duy nhat (@unique). parent_id co the khong gui:
// khong gui = the loai goc, gui so = the loai con cua the loai cha do.
// Vi du: { "ten": "Hoat hinh" } hoac { "ten": "Vo thuat", "parent_id": 1 }
export class CreateTheLoaiDto {
  ten!: string;
  parent_id?: number;
}
