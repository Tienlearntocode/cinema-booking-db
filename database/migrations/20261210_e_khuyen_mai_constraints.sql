ALTER TABLE khuyen_mai DROP CONSTRAINT IF EXISTS ck_km_so_luong;
ALTER TABLE khuyen_mai ADD CONSTRAINT ck_km_so_luong
  CHECK (so_luong_con_lai >= 0);

ALTER TABLE khuyen_mai DROP CONSTRAINT IF EXISTS ck_km_ngay;
ALTER TABLE khuyen_mai ADD CONSTRAINT ck_km_ngay
  CHECK (ngay_ket_thuc >= ngay_bat_dau);

ALTER TABLE the_thanh_vien DROP CONSTRAINT IF EXISTS ck_ttv_diem;
ALTER TABLE the_thanh_vien ADD CONSTRAINT ck_ttv_diem
  CHECK (diem_tich_luy >= 0);

ALTER TABLE danh_gia DROP CONSTRAINT IF EXISTS ck_dg_diem;
ALTER TABLE danh_gia ADD CONSTRAINT ck_dg_diem
  CHECK (diem_so BETWEEN 1 AND 5);
