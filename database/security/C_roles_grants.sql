-- =============================================================================
-- Tac gia   : C - Bui Xuan Sang
-- Muc dich  : Phan quyen toi thieu (Least Privilege) cho cac role CSDL:
--               1. role_admin      : Quan tri nghiep vu (non-superuser, chi doc audit log)
--               2. role_app        : Tai khoan ket noi tu backend NestJS/Prisma (non-superuser)
--               3. role_nhan_vien  : Nhan vien quay/rap (doc/ghi nghiep vu, khong xoa,
--                                    khong xem mat_khau_hash va nhat_ky_kiem_toan)
--               4. role_khach_hang : Khach hang (chi xem danh muc + dat ve/don hang,
--                                    khong truy cap truc tiep nguoi_dung)
-- Vi du goi :
--   psql -U cinema_owner -d cinema_booking -f database/security/C_roles_grants.sql
-- Luu y     : Co the chay lai nhieu lan (idempotent). Chay SAU khi migration tao bang.
-- =============================================================================

-- 1. Kiem tra 3 role da duoc tao (tu database/init/01-roles.sh)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_admin')
     OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_nhan_vien')
     OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_khach_hang') THEN
    RAISE EXCEPTION 'Thieu role CSDL (role_admin, role_nhan_vien, role_khach_hang). Hay chay database/init/01-roles.sh truoc.';
  END IF;
END $$;

-- 2. Seed du lieu mac dinh cho bang vai_tro (neu chua co)
INSERT INTO vai_tro (ten, mo_ta) VALUES
  ('admin', 'Quan tri vien he thong'),
  ('nhan_vien', 'Nhan vien rap phim'),
  ('khach_hang', 'Khach hang dat ve')
ON CONFLICT (ten) DO NOTHING;

-- 3. Thu hoi toan bo quyen cu de dam bao chay lai sach se
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, role_admin, role_nhan_vien, role_khach_hang;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, role_admin, role_nhan_vien, role_khach_hang;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, role_admin, role_nhan_vien, role_khach_hang;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    EXECUTE 'REVOKE ALL ON ALL TABLES IN SCHEMA public FROM role_app';
    EXECUTE 'REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM role_app';
    EXECUTE 'REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM role_app';
  END IF;
END $$;

-- Cap quyen ket noi dong theo ten database hien tai (ho tro ca Testcontainers)
DO $$
DECLARE
  v_db TEXT := current_database();
BEGIN
  EXECUTE format('GRANT CONNECT ON DATABASE %I TO role_admin, role_nhan_vien, role_khach_hang', v_db);
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO role_app', v_db);
  END IF;
END $$;

GRANT USAGE ON SCHEMA public TO role_admin, role_nhan_vien, role_khach_hang;

-- Cap nhat quyen mac dinh cho doi tuong tao moi sau nay (chi role_admin/role_app co quyen rong)
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM role_nhan_vien, role_khach_hang;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM role_nhan_vien, role_khach_hang;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO role_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO role_admin;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    EXECUTE 'GRANT USAGE ON SCHEMA public TO role_app';
    EXECUTE 'ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO role_app';
    EXECUTE 'ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO role_app';
  END IF;
END $$;

-- =============================================================================
-- 4. ROLE_ADMIN: Toan quyen tren bang nghiep vu, NHUNG nhat_ky_kiem_toan chi doc
--    (Bao toan tinh toan ven du lieu kiem toan: chi trigger SECURITY DEFINER duoc ghi)
-- =============================================================================
GRANT SELECT, INSERT, UPDATE, DELETE ON
  vai_tro, nguoi_dung,
  phim, the_loai, phim_the_loai, rap, phong_chieu, ghe, suat_chieu,
  dat_ve, ve, giu_ghe,
  don_hang, thanh_toan, combo, don_hang_combo,
  khuyen_mai, the_thanh_vien, danh_gia
TO role_admin;

GRANT SELECT ON nhat_ky_kiem_toan TO role_admin;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO role_admin;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO role_admin;

-- =============================================================================
-- 4b. ROLE_APP: Tai khoan backend NestJS/Prisma (non-superuser)
--     - CRUD tren 19 bang nghiep vu, NHUNG chi SELECT tren nhat_ky_kiem_toan
--       de dam bao chi trigger SECURITY DEFINER moi duoc ghi log kiem toan.
-- =============================================================================
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    EXECUTE '
      GRANT SELECT, INSERT, UPDATE, DELETE ON
        vai_tro, nguoi_dung,
        phim, the_loai, phim_the_loai, rap, phong_chieu, ghe, suat_chieu,
        dat_ve, ve, giu_ghe,
        don_hang, thanh_toan, combo, don_hang_combo,
        khuyen_mai, the_thanh_vien, danh_gia
      TO role_app
    ';
    EXECUTE 'GRANT SELECT ON nhat_ky_kiem_toan TO role_app';
    EXECUTE 'GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO role_app';
    EXECUTE 'GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO role_app';
  END IF;
END $$;

-- =============================================================================
-- 5. ROLE_NHAN_VIEN: Doc danh muc/nghiep vu + Them/Sua nghiep vu quay ve
--    - KHONG duoc DELETE tren bat ky bang nao
--    - KHONG duoc doc truc tiep bang nguoi_dung (phai dung View v_nguoi_dung_an_toan)
--    - KHONG duoc truy cap bang nhat_ky_kiem_toan
-- =============================================================================
GRANT SELECT ON
  vai_tro,
  phim, the_loai, phim_the_loai, rap, phong_chieu, ghe, suat_chieu,
  dat_ve, ve, giu_ghe,
  don_hang, thanh_toan, combo, don_hang_combo,
  khuyen_mai, the_thanh_vien, danh_gia
TO role_nhan_vien;

GRANT INSERT, UPDATE ON
  phim, the_loai, phim_the_loai, rap, phong_chieu, ghe, suat_chieu,
  dat_ve, ve, giu_ghe,
  don_hang, thanh_toan, combo, don_hang_combo,
  the_thanh_vien
TO role_nhan_vien;

GRANT USAGE, SELECT ON SEQUENCE
  phim_id_seq, the_loai_id_seq, rap_id_seq, phong_chieu_id_seq, ghe_id_seq, suat_chieu_id_seq,
  dat_ve_id_seq, ve_id_seq, giu_ghe_id_seq,
  don_hang_id_seq, thanh_toan_id_seq, combo_id_seq, the_thanh_vien_id_seq
TO role_nhan_vien;

-- =============================================================================
-- 6. ROLE_KHACH_HANG: Chi doc thong tin cong khai + dat ve / thanh toan / danh gia
--    - KHONG duoc truy cap truc tiep nguoi_dung hay nhat_ky_kiem_toan
--    - KHONG duoc sua gia ve, phim, suat chieu, khuyen mai, combo
-- =============================================================================
GRANT SELECT ON
  vai_tro,
  phim, the_loai, phim_the_loai, rap, phong_chieu, ghe, suat_chieu,
  combo, khuyen_mai, the_thanh_vien, danh_gia
TO role_khach_hang;

GRANT SELECT, INSERT ON
  dat_ve, ve, giu_ghe, don_hang, don_hang_combo, thanh_toan, danh_gia
TO role_khach_hang;

GRANT UPDATE ON dat_ve, giu_ghe, danh_gia TO role_khach_hang;
GRANT DELETE ON giu_ghe TO role_khach_hang;

GRANT USAGE, SELECT ON SEQUENCE
  dat_ve_id_seq, ve_id_seq, giu_ghe_id_seq,
  don_hang_id_seq, thanh_toan_id_seq, danh_gia_id_seq
TO role_khach_hang;

-- =============================================================================
-- 7. Cap lai quyen tren cac View bao mat (neu da duoc tao truoc do)
-- =============================================================================
DO $$
BEGIN
  IF to_regclass('public.v_nguoi_dung_an_toan') IS NOT NULL THEN
    EXECUTE 'GRANT SELECT ON v_nguoi_dung_an_toan TO role_admin, role_nhan_vien, role_khach_hang';
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
      EXECUTE 'GRANT SELECT ON v_nguoi_dung_an_toan TO role_app';
    END IF;
  END IF;

  IF to_regclass('public.v_thong_tin_ca_nhan') IS NOT NULL THEN
    EXECUTE 'GRANT SELECT ON v_thong_tin_ca_nhan TO role_admin, role_khach_hang';
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
      EXECUTE 'GRANT SELECT ON v_thong_tin_ca_nhan TO role_app';
    END IF;
  END IF;

  IF to_regclass('public.v_nhat_ky_kiem_toan_doc') IS NOT NULL THEN
    EXECUTE 'GRANT SELECT ON v_nhat_ky_kiem_toan_doc TO role_admin';
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
      EXECUTE 'GRANT SELECT ON v_nhat_ky_kiem_toan_doc TO role_app';
    END IF;
  END IF;
END $$;

-- =============================================================================
-- 8. Huong dan kiem thu nhanh quyen toi thieu bang psql:
--   SET ROLE role_khach_hang;
--   SELECT * FROM v_nguoi_dung_an_toan LIMIT 5; -- THANH CONG (an mat_khau_hash)
--   SELECT * FROM nguoi_dung LIMIT 1;           -- LOI: permission denied
--   SELECT * FROM nhat_ky_kiem_toan LIMIT 1;    -- LOI: permission denied
--   RESET ROLE;
-- =============================================================================
