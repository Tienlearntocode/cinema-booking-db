-- =============================================================================
-- Tac gia   : C - Bui Xuan Sang
-- Muc dich  : Kiem thu tu dong tang CSDL cho phan Bao mat, View, Phan quyen & Audit Log
--             Chay trong transaction + ROLLBACK cuoi file de khong lam ban du lieu that.
-- Vi du goi :
--   psql -U cinema_owner -d cinema_booking -f tests/C_security_audit_verify.sql
-- =============================================================================

BEGIN;

-- 1. Kiem tra 3 role ton tai va KHONG phai superuser
DO $$
DECLARE
  v_bad_count INT;
  v_role_count INT;
BEGIN
  SELECT COUNT(*) INTO v_role_count
  FROM pg_roles
  WHERE rolname IN ('role_admin', 'role_nhan_vien', 'role_khach_hang');

  IF v_role_count <> 3 THEN
    RAISE EXCEPTION 'TEST FAIL: Chua du 3 role (hien co %)', v_role_count;
  END IF;

  SELECT COUNT(*) INTO v_bad_count
  FROM pg_roles
  WHERE rolname IN ('role_admin', 'role_nhan_vien', 'role_khach_hang')
    AND rolsuper = true;

  IF v_bad_count > 0 THEN
    RAISE EXCEPTION 'TEST FAIL: Co role dang giu quyen superuser!';
  END IF;

  RAISE NOTICE '[PASS] Test 1: Ca 3 role ton tai va deu la non-superuser.';
END $$;

-- 2. Chuan bi du lieu tam de test View va Trigger
INSERT INTO vai_tro (ten, mo_ta)
VALUES ('khach_hang', 'Khach hang')
ON CONFLICT (ten) DO NOTHING;

WITH r AS (SELECT id FROM vai_tro WHERE ten = 'khach_hang' LIMIT 1)
INSERT INTO nguoi_dung (vai_tro_id, ho_ten, email, so_dien_thoai, mat_khau_hash)
SELECT r.id, 'Test Security User', 'test_sec_c@cinema.vn', '0909123456', '$argon2id$secret_hash'
FROM r;

-- 3. Kiem tra View an mat_khau_hash va che so_dien_thoai
DO $$
DECLARE
  v_sdt TEXT;
  v_has_hash_col BOOLEAN;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'v_nguoi_dung_an_toan'
      AND column_name = 'mat_khau_hash'
  ) INTO v_has_hash_col;

  IF v_has_hash_col THEN
    RAISE EXCEPTION 'TEST FAIL: View v_nguoi_dung_an_toan van chua cot mat_khau_hash!';
  END IF;

  SELECT so_dien_thoai_che INTO v_sdt
  FROM v_nguoi_dung_an_toan
  WHERE email = 'test_sec_c@cinema.vn';

  IF v_sdt <> '******3456' THEN
    RAISE EXCEPTION 'TEST FAIL: Che SDT khong dung ky vong (nhan duoc: %)', v_sdt;
  END IF;

  RAISE NOTICE '[PASS] Test 2: View v_nguoi_dung_an_toan an mat_khau_hash va che SDT (%).', v_sdt;
END $$;

-- 4. Kiem tra Trigger audit log tren nguoi_dung (loai bo mat_khau_hash trong JSONB)
DO $$
DECLARE
  v_log RECORD;
BEGIN
  PERFORM set_config('app.current_user', 'sang_tester@cinema.vn', true);

  UPDATE nguoi_dung
  SET ho_ten = 'Test Security User Updated'
  WHERE email = 'test_sec_c@cinema.vn';

  SELECT * INTO v_log
  FROM nhat_ky_kiem_toan
  WHERE bang_ten = 'nguoi_dung' AND hanh_dong = 'UPDATE'
  ORDER BY id DESC LIMIT 1;

  IF v_log.id IS NULL THEN
    RAISE EXCEPTION 'TEST FAIL: Trigger khong ghi UPDATE vao nhat_ky_kiem_toan!';
  END IF;

  IF (v_log.du_lieu_moi ? 'mat_khau_hash') OR (v_log.du_lieu_cu ? 'mat_khau_hash') THEN
    RAISE EXCEPTION 'TEST FAIL: Audit log khong duoc phep luu mat_khau_hash!';
  END IF;

  IF v_log.nguoi_thuc_hien <> 'sang_tester@cinema.vn' THEN
    RAISE EXCEPTION 'TEST FAIL: nguoi_thuc_hien sai (%)', v_log.nguoi_thuc_hien;
  END IF;

  RAISE NOTICE '[PASS] Test 3: Trigger audit log hoat dong dung, da an mat_khau_hash.';
END $$;

-- 5. Kiem tra quyen toi thieu cua role_khach_hang (khong doc duoc nguoi_dung / nhat_ky_kiem_toan)
DO $$
DECLARE
  v_cnt INT;
BEGIN
  SET LOCAL ROLE role_khach_hang;

  BEGIN
    EXECUTE 'SELECT COUNT(*) FROM nguoi_dung' INTO v_cnt;
    RAISE EXCEPTION 'TEST FAIL: role_khach_hang van doc duoc bang nguoi_dung!';
  EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE '[PASS] Test 4a: role_khach_hang bi chan doc bang nguoi_dung (permission denied).';
  END;

  BEGIN
    EXECUTE 'SELECT COUNT(*) FROM nhat_ky_kiem_toan' INTO v_cnt;
    RAISE EXCEPTION 'TEST FAIL: role_khach_hang van doc duoc bang nhat_ky_kiem_toan!';
  EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE '[PASS] Test 4b: role_khach_hang bi chan doc bang nhat_ky_kiem_toan (permission denied).';
  END;

  EXECUTE 'SELECT COUNT(*) FROM v_nguoi_dung_an_toan' INTO v_cnt;
  RAISE NOTICE '[PASS] Test 4c: role_khach_hang doc duoc v_nguoi_dung_an_toan (% dong).', v_cnt;

  RESET ROLE;
END $$;

-- 6. Kiem tra role_nhan_vien khong duoc DELETE tren ve
DO $$
BEGIN
  SET LOCAL ROLE role_nhan_vien;

  BEGIN
    EXECUTE 'DELETE FROM ve WHERE id = -1';
    RAISE EXCEPTION 'TEST FAIL: role_nhan_vien van xoa duoc bang ve!';
  EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE '[PASS] Test 5: role_nhan_vien bi chan DELETE tren ve (permission denied).';
  END;

  RESET ROLE;
END $$;

-- 7. Kiem tra View v_thong_tin_ca_nhan che SDT nguoi khac va hien SDT chinh chu
DO $$
DECLARE
  v_user_id INT;
  v_sdt_other TEXT;
  v_sdt_self TEXT;
BEGIN
  SELECT id INTO v_user_id FROM nguoi_dung WHERE email = 'test_sec_c@cinema.vn';

  PERFORM set_config('app.current_user_id', '', true);
  SELECT so_dien_thoai INTO v_sdt_other FROM v_thong_tin_ca_nhan WHERE id = v_user_id;
  IF v_sdt_other <> '******3456' THEN
    RAISE EXCEPTION 'TEST FAIL: v_thong_tin_ca_nhan khong che SDT khi chua khop user_id (%)', v_sdt_other;
  END IF;

  PERFORM set_config('app.current_user_id', v_user_id::TEXT, true);
  SELECT so_dien_thoai INTO v_sdt_self FROM v_thong_tin_ca_nhan WHERE id = v_user_id;
  IF v_sdt_self <> '0909123456' THEN
    RAISE EXCEPTION 'TEST FAIL: v_thong_tin_ca_nhan khong hien SDT chinh chu (%)', v_sdt_self;
  END IF;

  RAISE NOTICE '[PASS] Test 6: View v_thong_tin_ca_nhan che/hien SDT dung theo app.current_user_id.';
END $$;

-- 8. Kiem tra Trigger audit log tren suat_chieu va ve (UPDATE + DELETE)
DO $$
DECLARE
  v_user_id INT;
  v_phim_id INT;
  v_rap_id INT;
  v_phong_id INT;
  v_ghe_id INT;
  v_sc_id INT;
  v_dv_id INT;
  v_ve_id INT;
  v_log RECORD;
BEGIN
  SELECT id INTO v_user_id FROM nguoi_dung WHERE email = 'test_sec_c@cinema.vn';

  INSERT INTO phim (ten_phim, thoi_luong) VALUES ('Phim Test Audit', 120) RETURNING id INTO v_phim_id;
  INSERT INTO rap (ten_rap, dia_chi, thanh_pho) VALUES ('Rap Test Audit', '123 Duong A', 'TP.HCM') RETURNING id INTO v_rap_id;
  INSERT INTO phong_chieu (rap_id, ten_phong) VALUES (v_rap_id, 'P-AUDIT') RETURNING id INTO v_phong_id;
  INSERT INTO ghe (phong_id, hang, so) VALUES (v_phong_id, 'A', 1) RETURNING id INTO v_ghe_id;
  INSERT INTO suat_chieu (phim_id, phong_id, gio_bat_dau, gio_ket_thuc, gia_ve)
  VALUES (v_phim_id, v_phong_id, NOW() + INTERVAL '1 day', NOW() + INTERVAL '1 day 2 hours', 90000)
  RETURNING id INTO v_sc_id;

  INSERT INTO dat_ve (nguoi_dung_id, suat_chieu_id) VALUES (v_user_id, v_sc_id) RETURNING id INTO v_dv_id;
  INSERT INTO ve (dat_ve_id, suat_chieu_id, ghe_id, gia) VALUES (v_dv_id, v_sc_id, v_ghe_id, 90000) RETURNING id INTO v_ve_id;

  PERFORM set_config('app.current_user', 'sang_audit_test@cinema.vn', true);

  UPDATE suat_chieu SET gia_ve = 105000 WHERE id = v_sc_id;
  SELECT * INTO v_log FROM nhat_ky_kiem_toan
  WHERE bang_ten = 'suat_chieu' AND ban_ghi_id = v_sc_id::TEXT AND hanh_dong = 'UPDATE'
  ORDER BY id DESC LIMIT 1;

  IF v_log.id IS NULL OR (v_log.du_lieu_cu ->> 'gia_ve') <> '90000' OR (v_log.du_lieu_moi ->> 'gia_ve') <> '105000' THEN
    RAISE EXCEPTION 'TEST FAIL: trg_suat_chieu_audit_log ghi UPDATE khong dung!';
  END IF;

  DELETE FROM ve WHERE id = v_ve_id;
  SELECT * INTO v_log FROM nhat_ky_kiem_toan
  WHERE bang_ten = 've' AND ban_ghi_id = v_ve_id::TEXT AND hanh_dong = 'DELETE'
  ORDER BY id DESC LIMIT 1;

  IF v_log.id IS NULL OR v_log.du_lieu_moi IS NOT NULL OR (v_log.du_lieu_cu ->> 'id') <> v_ve_id::TEXT THEN
    RAISE EXCEPTION 'TEST FAIL: trg_ve_audit_log ghi DELETE khong dung!';
  END IF;

  RAISE NOTICE '[PASS] Test 7: Trigger trg_suat_chieu_audit_log (UPDATE) va trg_ve_audit_log (DELETE) hoat dong dung.';
END $$;

-- 9. Kiem tra role_app (neu ton tai) la non-superuser va khong duoc INSERT truc tiep vao nhat_ky_kiem_toan
DO $$
DECLARE
  v_is_super BOOLEAN;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_app') THEN
    SELECT rolsuper INTO v_is_super FROM pg_roles WHERE rolname = 'role_app';
    IF v_is_super THEN
      RAISE EXCEPTION 'TEST FAIL: role_app khong duoc phep la superuser!';
    END IF;

    SET LOCAL ROLE role_app;
    BEGIN
      EXECUTE 'INSERT INTO nhat_ky_kiem_toan (bang_ten, hanh_dong) VALUES (''fake'', ''INSERT'')';
      RAISE EXCEPTION 'TEST FAIL: role_app van INSERT truc tiep duoc vao nhat_ky_kiem_toan!';
    EXCEPTION WHEN insufficient_privilege THEN
      RAISE NOTICE '[PASS] Test 8: role_app bi chan INSERT truc tiep vao nhat_ky_kiem_toan (chi trigger SECURITY DEFINER duoc ghi).';
    END;
    RESET ROLE;
  END IF;
END $$;

ROLLBACK;
