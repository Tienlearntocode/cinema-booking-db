-- =============================================================================
-- Tac gia   : C - Bui Xuan Sang
-- Muc dich  : Tao ham trigger fn_ghi_nhat_ky_kiem_toan() va cac trigger ghi
--             nhat ky kiem toan (JSONB du_lieu_cu / du_lieu_moi) vao bang
--             nhat_ky_kiem_toan khi co thao tac sua/xoa du lieu quan trong.
-- Vi du goi :
--   psql -U cinema_owner -d cinema_booking -f database/programmability/C_trg_kiem_toan.sql
--   -- Khi ung dung chay giao dich co the gan nguoi thao tac:
--   SET LOCAL app.current_user = 'admin@cinema.vn';
-- Luu y     :
--   - Bang ve va suat_chieu chi gan AFTER UPDATE OR DELETE (khong gan INSERT)
--     de khong lam phinh nhat_ky_kiem_toan khi seed 100.000+ ban ghi du lieu mau.
--   - Khi ghi log tren bang nguoi_dung, loai bo truong mat_khau_hash khoi JSONB
--     de tranh luu vet hash mat khau trong bang kiem toan.
-- =============================================================================

CREATE OR REPLACE FUNCTION fn_ghi_nhat_ky_kiem_toan()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_du_lieu_cu JSONB;
  v_du_lieu_moi JSONB;
  v_ban_ghi_id TEXT;
  v_nguoi_thuc_hien TEXT;
BEGIN
  v_nguoi_thuc_hien := COALESCE(NULLIF(current_setting('app.current_user', true), ''), SESSION_USER);

  IF TG_OP = 'DELETE' THEN
    v_du_lieu_cu := to_jsonb(OLD);
    IF TG_TABLE_NAME = 'nguoi_dung' THEN
      v_du_lieu_cu := v_du_lieu_cu - 'mat_khau_hash';
    END IF;
    v_ban_ghi_id := v_du_lieu_cu ->> 'id';

    INSERT INTO nhat_ky_kiem_toan (
      bang_ten, ban_ghi_id, hanh_dong,
      du_lieu_cu, du_lieu_moi,
      nguoi_thuc_hien, thoi_gian
    ) VALUES (
      TG_TABLE_NAME,
      v_ban_ghi_id,
      'DELETE',
      v_du_lieu_cu,
      NULL,
      v_nguoi_thuc_hien,
      clock_timestamp()
    );
    RETURN OLD;

  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD IS NOT DISTINCT FROM NEW THEN
      RETURN NEW;
    END IF;

    v_du_lieu_cu := to_jsonb(OLD);
    v_du_lieu_moi := to_jsonb(NEW);
    IF TG_TABLE_NAME = 'nguoi_dung' THEN
      v_du_lieu_cu := v_du_lieu_cu - 'mat_khau_hash';
      v_du_lieu_moi := v_du_lieu_moi - 'mat_khau_hash';
    END IF;
    v_ban_ghi_id := COALESCE(v_du_lieu_moi ->> 'id', v_du_lieu_cu ->> 'id');

    INSERT INTO nhat_ky_kiem_toan (
      bang_ten, ban_ghi_id, hanh_dong,
      du_lieu_cu, du_lieu_moi,
      nguoi_thuc_hien, thoi_gian
    ) VALUES (
      TG_TABLE_NAME,
      v_ban_ghi_id,
      'UPDATE',
      v_du_lieu_cu,
      v_du_lieu_moi,
      v_nguoi_thuc_hien,
      clock_timestamp()
    );
    RETURN NEW;

  ELSIF TG_OP = 'INSERT' THEN
    v_du_lieu_moi := to_jsonb(NEW);
    IF TG_TABLE_NAME = 'nguoi_dung' THEN
      v_du_lieu_moi := v_du_lieu_moi - 'mat_khau_hash';
    END IF;
    v_ban_ghi_id := v_du_lieu_moi ->> 'id';

    INSERT INTO nhat_ky_kiem_toan (
      bang_ten, ban_ghi_id, hanh_dong,
      du_lieu_cu, du_lieu_moi,
      nguoi_thuc_hien, thoi_gian
    ) VALUES (
      TG_TABLE_NAME,
      v_ban_ghi_id,
      'INSERT',
      NULL,
      v_du_lieu_moi,
      v_nguoi_thuc_hien,
      clock_timestamp()
    );
    RETURN NEW;
  END IF;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION fn_ghi_nhat_ky_kiem_toan() IS
  'Ham trigger dung chung ghi lich su INSERT/UPDATE/DELETE dang JSONB vao nhat_ky_kiem_toan.';

-- -----------------------------------------------------------------------------
-- 1. Trigger bat buoc theo PHAN_CONG.md: ve, suat_chieu (UPDATE / DELETE)
-- -----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_ve_audit_log ON ve;
CREATE TRIGGER trg_ve_audit_log
  AFTER UPDATE OR DELETE ON ve
  FOR EACH ROW
  EXECUTE FUNCTION fn_ghi_nhat_ky_kiem_toan();

DROP TRIGGER IF EXISTS trg_suat_chieu_audit_log ON suat_chieu;
CREATE TRIGGER trg_suat_chieu_audit_log
  AFTER UPDATE OR DELETE ON suat_chieu
  FOR EACH ROW
  EXECUTE FUNCTION fn_ghi_nhat_ky_kiem_toan();

-- -----------------------------------------------------------------------------
-- 2. Trigger bo sung tren cac bang nghiep vu & bao mat quan trong
-- -----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_dat_ve_audit_log ON dat_ve;
CREATE TRIGGER trg_dat_ve_audit_log
  AFTER UPDATE OR DELETE ON dat_ve
  FOR EACH ROW
  EXECUTE FUNCTION fn_ghi_nhat_ky_kiem_toan();

DROP TRIGGER IF EXISTS trg_don_hang_audit_log ON don_hang;
CREATE TRIGGER trg_don_hang_audit_log
  AFTER UPDATE OR DELETE ON don_hang
  FOR EACH ROW
  EXECUTE FUNCTION fn_ghi_nhat_ky_kiem_toan();

DROP TRIGGER IF EXISTS trg_thanh_toan_audit_log ON thanh_toan;
CREATE TRIGGER trg_thanh_toan_audit_log
  AFTER INSERT OR UPDATE OR DELETE ON thanh_toan
  FOR EACH ROW
  EXECUTE FUNCTION fn_ghi_nhat_ky_kiem_toan();

DROP TRIGGER IF EXISTS trg_nguoi_dung_audit_log ON nguoi_dung;
CREATE TRIGGER trg_nguoi_dung_audit_log
  AFTER INSERT OR UPDATE OR DELETE ON nguoi_dung
  FOR EACH ROW
  EXECUTE FUNCTION fn_ghi_nhat_ky_kiem_toan();

DROP TRIGGER IF EXISTS trg_vai_tro_audit_log ON vai_tro;
CREATE TRIGGER trg_vai_tro_audit_log
  AFTER INSERT OR UPDATE OR DELETE ON vai_tro
  FOR EACH ROW
  EXECUTE FUNCTION fn_ghi_nhat_ky_kiem_toan();
