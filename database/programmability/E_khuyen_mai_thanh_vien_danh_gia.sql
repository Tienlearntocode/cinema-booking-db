-- Người viết: Hoàng Đình Quang
-- Mục đích: ràng buộc khuyến mãi, thành viên, đánh giá; tính mã giảm và cộng điểm tích lũy.
-- Ví dụ gọi: SELECT * FROM fn_tinh_giam_khuyen_mai('CINE10', 300000);
-- Ví dụ gọi: CALL sp_cong_diem_tich_luy(1);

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

CREATE OR REPLACE FUNCTION fn_tinh_giam_khuyen_mai(
  p_ma VARCHAR,
  p_tong_tien NUMERIC
)
RETURNS TABLE (
  hop_le BOOLEAN,
  khuyen_mai_id INTEGER,
  so_tien_giam NUMERIC,
  thong_bao TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
  v_khuyen_mai khuyen_mai%ROWTYPE;
  v_giam NUMERIC;
BEGIN
  IF p_tong_tien IS NULL OR p_tong_tien < 0 THEN
    RETURN QUERY SELECT FALSE, NULL::INTEGER, 0::NUMERIC,
      'Tổng tiền không hợp lệ'::TEXT;
    RETURN;
  END IF;

  SELECT km.*
  INTO v_khuyen_mai
  FROM khuyen_mai km
  WHERE km.ma = UPPER(p_ma)
  FOR SHARE;

  IF v_khuyen_mai.id IS NULL THEN
    RETURN QUERY SELECT FALSE, NULL::INTEGER, 0::NUMERIC,
      'Mã khuyến mãi không tồn tại'::TEXT;
    RETURN;
  END IF;

  IF v_khuyen_mai.ngay_bat_dau > CURRENT_DATE
     OR v_khuyen_mai.ngay_ket_thuc < CURRENT_DATE THEN
    RETURN QUERY SELECT FALSE, v_khuyen_mai.id, 0::NUMERIC,
      'Mã khuyến mãi chưa bắt đầu hoặc đã hết hạn'::TEXT;
    RETURN;
  END IF;

  IF v_khuyen_mai.so_luong_con_lai <= 0 THEN
    RETURN QUERY SELECT FALSE, v_khuyen_mai.id, 0::NUMERIC,
      'Mã khuyến mãi đã hết lượt sử dụng'::TEXT;
    RETURN;
  END IF;

  IF v_khuyen_mai.loai = 'PHAN_TRAM' THEN
    v_giam := ROUND(p_tong_tien * v_khuyen_mai.gia_tri / 100);
  ELSE
    v_giam := v_khuyen_mai.gia_tri;
  END IF;

  v_giam := LEAST(v_giam, p_tong_tien);

  RETURN QUERY SELECT TRUE, v_khuyen_mai.id, v_giam,
    'Mã khuyến mãi hợp lệ'::TEXT;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_cong_diem_tich_luy(
  p_don_hang_id INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
  v_don_hang don_hang%ROWTYPE;
  v_diem_cong INTEGER;
  v_diem_moi INTEGER;
  v_hang hang_the;
BEGIN
  SELECT dh.*
  INTO v_don_hang
  FROM don_hang dh
  WHERE dh.id = p_don_hang_id
  FOR UPDATE;

  IF v_don_hang.id IS NULL THEN
    RAISE EXCEPTION 'Không tìm thấy đơn hàng %', p_don_hang_id;
  END IF;

  IF v_don_hang.trang_thai <> 'DA_THANH_TOAN' THEN
    RAISE EXCEPTION 'Đơn hàng % chưa hoàn tất thanh toán', p_don_hang_id;
  END IF;

  v_diem_cong := FLOOR(COALESCE(v_don_hang.tong_tien, 0) / 10000)::INTEGER;
  IF v_diem_cong <= 0 THEN
    RETURN;
  END IF;

  INSERT INTO the_thanh_vien (nguoi_dung_id, hang, diem_tich_luy)
  VALUES (v_don_hang.nguoi_dung_id, 'DONG', v_diem_cong)
  ON CONFLICT (nguoi_dung_id)
  DO UPDATE SET diem_tich_luy = the_thanh_vien.diem_tich_luy + v_diem_cong;

  SELECT ttv.diem_tich_luy
  INTO v_diem_moi
  FROM the_thanh_vien ttv
  WHERE ttv.nguoi_dung_id = v_don_hang.nguoi_dung_id;

  IF v_diem_moi >= 5000 THEN
    v_hang := 'KIM_CUONG';
  ELSIF v_diem_moi >= 2000 THEN
    v_hang := 'VANG';
  ELSIF v_diem_moi >= 500 THEN
    v_hang := 'BAC';
  ELSE
    v_hang := 'DONG';
  END IF;

  UPDATE the_thanh_vien
  SET hang = v_hang
  WHERE nguoi_dung_id = v_don_hang.nguoi_dung_id;
END;
$$;
