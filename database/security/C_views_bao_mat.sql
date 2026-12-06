-- =============================================================================
-- Tac gia   : C - Bui Xuan Sang
-- Muc dich  : Tao cac View bao mat an cot nhay cam (mat_khau_hash, so_dien_thoai)
--             va ho tro tra cuu kiem toan an toan theo vai tro.
-- Vi du goi :
--   psql -U cinema_owner -d cinema_booking -f database/security/C_views_bao_mat.sql
--   SELECT * FROM v_nguoi_dung_an_toan;
-- Luu y     : View mac dinh chay voi quyen chu so huu (cinema_owner), nen
--             role_nhan_vien va role_khach_hang doc duoc qua View ma khong can
--             cap quyen SELECT truc tiep len bang nguoi_dung.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. v_nguoi_dung_an_toan
--    An hoan toan mat_khau_hash, che so_dien_thoai chi giu 4 so cuoi.
--    Dung cho nhan vien tra cuu khach hang tai quay va hien thi cong khai.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_nguoi_dung_an_toan AS
SELECT
  nd.id,
  nd.ho_ten,
  nd.email,
  CASE
    WHEN nd.so_dien_thoai IS NULL THEN NULL
    ELSE REPEAT('*', GREATEST(LENGTH(nd.so_dien_thoai) - 4, 0)) || RIGHT(nd.so_dien_thoai, 4)
  END AS so_dien_thoai_che,
  vt.ten AS vai_tro,
  nd.tao_luc
FROM nguoi_dung nd
JOIN vai_tro vt ON nd.vai_tro_id = vt.id;

COMMENT ON VIEW v_nguoi_dung_an_toan IS
  'View bao mat: loai bo mat_khau_hash va che so_dien_thoai (chi hien 4 so cuoi).';

REVOKE ALL ON v_nguoi_dung_an_toan FROM PUBLIC;
GRANT SELECT ON v_nguoi_dung_an_toan TO role_admin, role_nhan_vien, role_khach_hang;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    EXECUTE 'GRANT SELECT ON v_nguoi_dung_an_toan TO role_app';
  END IF;
END $$;

-- -----------------------------------------------------------------------------
-- 2. v_thong_tin_ca_nhan
--    An mat_khau_hash, ket hop thong tin the thanh vien.
--    Chi hien so_dien_thoai day du khi session set app.current_user_id khop nd.id;
--    nguoc lai tu dong che so dien thoai de tranh lo thong tin nguoi khac.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_thong_tin_ca_nhan AS
SELECT
  nd.id,
  nd.ho_ten,
  nd.email,
  CASE
    WHEN nd.so_dien_thoai IS NULL THEN NULL
    WHEN nd.id::TEXT = current_setting('app.current_user_id', true)
      THEN nd.so_dien_thoai
    ELSE REPEAT('*', GREATEST(LENGTH(nd.so_dien_thoai) - 4, 0)) || RIGHT(nd.so_dien_thoai, 4)
  END AS so_dien_thoai,
  vt.ten AS vai_tro,
  ttv.hang AS hang_the,
  ttv.diem_tich_luy,
  nd.tao_luc AS ngay_dang_ky
FROM nguoi_dung nd
JOIN vai_tro vt ON nd.vai_tro_id = vt.id
LEFT JOIN the_thanh_vien ttv ON nd.id = ttv.nguoi_dung_id;

COMMENT ON VIEW v_thong_tin_ca_nhan IS
  'View ho so ca nhan kem the thanh vien; an mat_khau_hash va che SDT cua nguoi khac.';

REVOKE ALL ON v_thong_tin_ca_nhan FROM PUBLIC, role_nhan_vien;
GRANT SELECT ON v_thong_tin_ca_nhan TO role_admin, role_khach_hang;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    EXECUTE 'GRANT SELECT ON v_thong_tin_ca_nhan TO role_app';
  END IF;
END $$;

-- -----------------------------------------------------------------------------
-- 3. v_nhat_ky_kiem_toan_doc
--    Hien thi nhat ky kiem toan dinh dang gio Viet Nam, chi danh cho role_admin.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_nhat_ky_kiem_toan_doc AS
SELECT
  id,
  bang_ten AS bang,
  ban_ghi_id AS id_ban_ghi,
  hanh_dong,
  du_lieu_cu,
  du_lieu_moi,
  COALESCE(nguoi_thuc_hien, 'SYSTEM') AS thuc_hien_boi,
  thoi_gian,
  TO_CHAR(thoi_gian AT TIME ZONE 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI:SS') AS thoi_gian_vn
FROM nhat_ky_kiem_toan
ORDER BY thoi_gian DESC, id DESC;

COMMENT ON VIEW v_nhat_ky_kiem_toan_doc IS
  'View doc nhat ky kiem toan (gio Viet Nam) chi cap quyen cho role_admin.';

REVOKE ALL ON v_nhat_ky_kiem_toan_doc FROM PUBLIC, role_nhan_vien, role_khach_hang;
GRANT SELECT ON v_nhat_ky_kiem_toan_doc TO role_admin;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    EXECUTE 'GRANT SELECT ON v_nhat_ky_kiem_toan_doc TO role_app';
  END IF;
END $$;
