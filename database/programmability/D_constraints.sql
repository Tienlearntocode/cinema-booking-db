-- =====================================================================
-- Người viết : D (Đoàn Nguyên Đức)
-- Mục đích   : Bổ sung các ràng buộc CHECK cho các bảng của mảng D
--              (don_hang, thanh_toan, combo, don_hang_combo)
--              theo docs/ERD.md (các ràng buộc Prisma không tự sinh).
-- Ghi chú    : Idempotent (chạy lại nhiều lần không lỗi).
-- Ví dụ gọi  : psql -U cinema_owner -d cinema_booking -f database/programmability/D_constraints.sql
-- =====================================================================

-- 1. Bảng thanh_toan: số tiền giao dịch phải dương
ALTER TABLE thanh_toan
  DROP CONSTRAINT IF EXISTS ck_thanh_toan_so_tien;
ALTER TABLE thanh_toan
  ADD CONSTRAINT ck_thanh_toan_so_tien CHECK (so_tien > 0);

-- 2. Bảng combo: tồn kho không âm và giá bán không âm
ALTER TABLE combo
  DROP CONSTRAINT IF EXISTS ck_combo_ton_kho;
ALTER TABLE combo
  ADD CONSTRAINT ck_combo_ton_kho CHECK (ton_kho >= 0);

ALTER TABLE combo
  DROP CONSTRAINT IF EXISTS ck_combo_gia;
ALTER TABLE combo
  ADD CONSTRAINT ck_combo_gia CHECK (gia >= 0);

-- 3. Bảng don_hang_combo: số lượng > 0 và đơn giá >= 0
ALTER TABLE don_hang_combo
  DROP CONSTRAINT IF EXISTS ck_dhc_so_luong;
ALTER TABLE don_hang_combo
  ADD CONSTRAINT ck_dhc_so_luong CHECK (so_luong > 0);

ALTER TABLE don_hang_combo
  DROP CONSTRAINT IF EXISTS ck_dhc_don_gia;
ALTER TABLE don_hang_combo
  ADD CONSTRAINT ck_dhc_don_gia CHECK (don_gia >= 0);

-- 4. Bảng don_hang: tổng tiền >= 0 và số tiền giảm >= 0
ALTER TABLE don_hang
  DROP CONSTRAINT IF EXISTS ck_don_hang_tong_tien;
ALTER TABLE don_hang
  ADD CONSTRAINT ck_don_hang_tong_tien CHECK (tong_tien >= 0);

ALTER TABLE don_hang
  DROP CONSTRAINT IF EXISTS ck_don_hang_so_tien_giam;
ALTER TABLE don_hang
  ADD CONSTRAINT ck_don_hang_so_tien_giam CHECK (so_tien_giam >= 0);
