-- =====================================================================
-- Người viết : D (Đoàn Nguyên Đức)
-- Mục đích   : Stored procedure thanh toán đơn hàng một cách nguyên tử:
--              1. Khóa bản ghi don_hang, dat_ve, combo (FOR UPDATE) chống race condition
--              2. Kiểm tra trạng thái đơn, hạn giữ vé và tồn kho combo
--              3. Trừ tồn kho combo, tính tổng tiền qua fn_tinh_tong_tien_don()
--              4. Cập nhật don_hang -> DA_THANH_TOAN, sinh bản ghi thanh_toan
--              5. Chuyển dat_ve -> DA_XAC_NHAN, ve -> DA_XUAT và dọn giu_ghe
-- Ví dụ gọi  :
--   CALL sp_thanh_toan(1, 'THE', NULL, NULL);
--   CALL sp_thanh_toan(1, 'VI_DIEN_TU', 250000, NULL);
-- =====================================================================

CREATE OR REPLACE PROCEDURE sp_thanh_toan(
  IN  p_don_hang_id   INTEGER,
  IN  p_phuong_thuc   phuong_thuc_thanh_toan,
  IN  p_so_tien       NUMERIC(12, 0) DEFAULT NULL,
  OUT p_thanh_toan_id INTEGER        DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
  v_don_hang     RECORD;
  v_dat_ve       RECORD;
  v_combo_item   RECORD;
  v_so_ve_hop_le INTEGER;
  v_tong_tien    NUMERIC(12, 0);
BEGIN
  -- 1. Khóa đơn hàng để tránh thanh toán trùng đồng thời
  SELECT dh.id, dh.dat_ve_id, dh.trang_thai, dh.so_tien_giam
    INTO v_don_hang
    FROM don_hang dh
   WHERE dh.id = p_don_hang_id
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Đơn hàng ID % không tồn tại', p_don_hang_id
      USING ERRCODE = 'P0002';
  END IF;

  IF v_don_hang.trang_thai = 'DA_THANH_TOAN' THEN
    RAISE EXCEPTION 'Đơn hàng ID % đã được thanh toán trước đó', p_don_hang_id
      USING ERRCODE = 'P0001';
  END IF;

  IF v_don_hang.trang_thai = 'DA_HUY' THEN
    RAISE EXCEPTION 'Không thể thanh toán đơn hàng ID % đã bị hủy', p_don_hang_id
      USING ERRCODE = 'P0001';
  END IF;

  -- 2. Khóa đặt vé liên kết và kiểm tra trạng thái / hạn thanh toán
  SELECT dv.id, dv.suat_chieu_id, dv.trang_thai, dv.het_han_luc
    INTO v_dat_ve
    FROM dat_ve dv
   WHERE dv.id = v_don_hang.dat_ve_id
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Đặt vé ID % của đơn hàng không tồn tại', v_don_hang.dat_ve_id
      USING ERRCODE = 'P0002';
  END IF;

  IF v_dat_ve.trang_thai IN ('DA_HUY', 'HET_HAN') THEN
    RAISE EXCEPTION 'Đặt vé ID % đã ở trạng thái % nên không thể thanh toán',
      v_dat_ve.id, v_dat_ve.trang_thai
      USING ERRCODE = 'P0001';
  END IF;

  IF v_dat_ve.het_han_luc IS NOT NULL AND v_dat_ve.het_han_luc < NOW() THEN
    RAISE EXCEPTION 'Đặt vé ID % đã quá hạn thanh toán lúc %',
      v_dat_ve.id, v_dat_ve.het_han_luc
      USING ERRCODE = 'P0001';
  END IF;

  -- Kiểm tra phải có ít nhất 1 vé đang chờ xuất (DA_DAT)
  SELECT COUNT(*)
    INTO v_so_ve_hop_le
    FROM ve v
   WHERE v.dat_ve_id = v_dat_ve.id
     AND v.trang_thai = 'DA_DAT';

  IF v_so_ve_hop_le = 0 THEN
    RAISE EXCEPTION 'Đơn hàng ID % không có vé hợp lệ để thanh toán', p_don_hang_id
      USING ERRCODE = 'P0001';
  END IF;

  -- 3. Khóa và trừ tồn kho combo (sắp xếp theo combo_id để tránh deadlock)
  FOR v_combo_item IN
    SELECT dhc.combo_id, dhc.so_luong, c.ten, c.ton_kho, c.dang_ban
      FROM don_hang_combo dhc
      JOIN combo c ON c.id = dhc.combo_id
     WHERE dhc.don_hang_id = p_don_hang_id
     ORDER BY dhc.combo_id
     FOR UPDATE OF c
  LOOP
    IF NOT v_combo_item.dang_ban THEN
      RAISE EXCEPTION 'Combo "%" (ID %) hiện đã ngừng bán',
        v_combo_item.ten, v_combo_item.combo_id
        USING ERRCODE = 'P0001';
    END IF;

    IF v_combo_item.ton_kho < v_combo_item.so_luong THEN
      RAISE EXCEPTION 'Combo "%" không đủ tồn kho (còn %, cần %)',
        v_combo_item.ten, v_combo_item.ton_kho, v_combo_item.so_luong
        USING ERRCODE = 'P0001';
    END IF;

    UPDATE combo
       SET ton_kho = ton_kho - v_combo_item.so_luong
     WHERE id = v_combo_item.combo_id;
  END LOOP;

  -- 4. Tính tổng tiền và kiểm tra số tiền thanh toán
  v_tong_tien := fn_tinh_tong_tien_don(p_don_hang_id);

  IF v_tong_tien <= 0 THEN
    RAISE EXCEPTION 'Tổng tiền thanh toán của đơn hàng ID % phải lớn hơn 0 (hiện tại: %)',
      p_don_hang_id, v_tong_tien
      USING ERRCODE = 'P0001';
  END IF;

  IF p_so_tien IS NOT NULL AND p_so_tien <> v_tong_tien THEN
    RAISE EXCEPTION 'Số tiền thanh toán (%) không khớp với tổng tiền đơn hàng (%)',
      p_so_tien, v_tong_tien
      USING ERRCODE = 'P0001';
  END IF;

  -- 5. Cập nhật đơn hàng, tạo bản ghi thanh toán và xuất vé
  UPDATE don_hang
     SET tong_tien = v_tong_tien,
         trang_thai = 'DA_THANH_TOAN'
   WHERE id = p_don_hang_id;

  INSERT INTO thanh_toan (don_hang_id, so_tien, phuong_thuc, trang_thai)
  VALUES (p_don_hang_id, v_tong_tien, p_phuong_thuc, 'THANH_CONG')
  RETURNING id INTO p_thanh_toan_id;

  UPDATE dat_ve
     SET trang_thai = 'DA_XAC_NHAN'
   WHERE id = v_dat_ve.id;

  UPDATE ve
     SET trang_thai = 'DA_XUAT'
   WHERE dat_ve_id = v_dat_ve.id
     AND trang_thai = 'DA_DAT';

  -- Dọn giữ ghế tạm thời sau khi đã xuất vé
  DELETE FROM giu_ghe gg
   USING ve v
   WHERE v.dat_ve_id = v_dat_ve.id
     AND gg.suat_chieu_id = v.suat_chieu_id
     AND gg.ghe_id = v.ghe_id;
END;
$$;
