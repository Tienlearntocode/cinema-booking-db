-- =====================================================================
-- Người viết : D (Đoàn Nguyên Đức)
-- Mục đích   : Function tính tổng tiền đơn hàng (tiền vé + tiền combo - giảm giá)
--              và function trả về chi tiết từng khoản tiền của đơn hàng.
-- Ví dụ gọi  :
--   SELECT fn_tinh_tong_tien_don(1);
--   SELECT * FROM fn_chi_tiet_tien_don(1);
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_tinh_tong_tien_don(p_don_hang_id INTEGER)
RETURNS NUMERIC(12, 0)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  v_dat_ve_id    INTEGER;
  v_so_tien_giam NUMERIC(12, 0);
  v_tien_ve      NUMERIC(12, 0);
  v_tien_combo   NUMERIC(12, 0);
  v_tong_tien    NUMERIC(12, 0);
BEGIN
  SELECT dh.dat_ve_id, COALESCE(dh.so_tien_giam, 0)
    INTO v_dat_ve_id, v_so_tien_giam
    FROM don_hang dh
   WHERE dh.id = p_don_hang_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Đơn hàng ID % không tồn tại', p_don_hang_id
      USING ERRCODE = 'P0002';
  END IF;

  -- Tổng tiền vé hợp lệ (không tính vé đã hủy)
  SELECT COALESCE(SUM(v.gia), 0)
    INTO v_tien_ve
    FROM ve v
   WHERE v.dat_ve_id = v_dat_ve_id
     AND v.trang_thai <> 'DA_HUY';

  -- Tổng tiền combo theo đơn giá tại thời điểm mua
  SELECT COALESCE(SUM(dhc.so_luong * dhc.don_gia), 0)
    INTO v_tien_combo
    FROM don_hang_combo dhc
   WHERE dhc.don_hang_id = p_don_hang_id;

  v_tong_tien := GREATEST(v_tien_ve + v_tien_combo - v_so_tien_giam, 0);

  RETURN v_tong_tien;
END;
$$;

CREATE OR REPLACE FUNCTION fn_chi_tiet_tien_don(p_don_hang_id INTEGER)
RETURNS TABLE (
  don_hang_id     INTEGER,
  tien_ve         NUMERIC(12, 0),
  tien_combo      NUMERIC(12, 0),
  so_tien_giam    NUMERIC(12, 0),
  tong_thanh_toan NUMERIC(12, 0)
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  v_dat_ve_id    INTEGER;
  v_so_tien_giam NUMERIC(12, 0);
  v_tien_ve      NUMERIC(12, 0);
  v_tien_combo   NUMERIC(12, 0);
BEGIN
  SELECT dh.dat_ve_id, COALESCE(dh.so_tien_giam, 0)
    INTO v_dat_ve_id, v_so_tien_giam
    FROM don_hang dh
   WHERE dh.id = p_don_hang_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Đơn hàng ID % không tồn tại', p_don_hang_id
      USING ERRCODE = 'P0002';
  END IF;

  SELECT COALESCE(SUM(v.gia), 0)
    INTO v_tien_ve
    FROM ve v
   WHERE v.dat_ve_id = v_dat_ve_id
     AND v.trang_thai <> 'DA_HUY';

  SELECT COALESCE(SUM(dhc.so_luong * dhc.don_gia), 0)
    INTO v_tien_combo
    FROM don_hang_combo dhc
   WHERE dhc.don_hang_id = p_don_hang_id;

  RETURN QUERY
  SELECT
    p_don_hang_id,
    v_tien_ve,
    v_tien_combo,
    v_so_tien_giam,
    GREATEST(v_tien_ve + v_tien_combo - v_so_tien_giam, 0);
END;
$$;
