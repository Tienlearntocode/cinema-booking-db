// DTO them ghe (POST /ghe). Field theo model Ghe trong schema.prisma.
// phong_id, hang, so bat buoc. loai_ghe mac dinh "THUONG", bao_tri mac dinh false.
// Vi du: { "phong_id": 1, "hang": "A", "so": 1, "loai_ghe": "THUONG" }
// @@unique([phong_id, hang, so]): trong cung 1 phong, ghe A1 chi co 1 cai.
export class CreateGheDto {
  phong_id!: number;
  hang!: string;
  so!: number;
  loai_ghe?: string;
  bao_tri?: boolean;
}
