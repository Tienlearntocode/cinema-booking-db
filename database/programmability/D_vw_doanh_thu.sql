-- =====================================================================
-- Người viết : D (Đoàn Nguyên Đức)
-- Mục đích   : Tạo 3 view báo cáo doanh thu theo rạp, theo phim và theo tháng
--              dựa trên các đơn hàng đã thanh toán (trang_thai = 'DA_THANH_TOAN').
-- Lưu ý      : Tiền vé và tiền combo được tổng hợp riêng theo từng đơn hàng
--              trước khi JOIN để tránh nhân bản dòng (Cartesian product).
-- Ví dụ gọi  :
--   SELECT * FROM vw_doanh_thu_theo_rap;
--   SELECT * FROM vw_doanh_thu_theo_phim;
--   SELECT * FROM vw_doanh_thu_theo_thang;
-- =====================================================================

-- 1. View doanh thu theo rạp
CREATE OR REPLACE VIEW vw_doanh_thu_theo_rap AS
WITH ve_theo_don AS (
  SELECT
    v.dat_ve_id,
    COUNT(v.id) FILTER (WHERE v.trang_thai <> 'DA_HUY') AS so_ve_ban,
    COALESCE(SUM(v.gia) FILTER (WHERE v.trang_thai <> 'DA_HUY'), 0) AS tien_ve
  FROM ve v
  GROUP BY v.dat_ve_id
),
combo_theo_don AS (
  SELECT
    dhc.don_hang_id,
    COALESCE(SUM(dhc.so_luong * dhc.don_gia), 0) AS tien_combo
  FROM don_hang_combo dhc
  GROUP BY dhc.don_hang_id
),
don_hang_chi_tiet AS (
  SELECT
    pc.rap_id,
    dh.id AS don_hang_id,
    COALESCE(vtd.so_ve_ban, 0) AS so_ve_ban,
    COALESCE(vtd.tien_ve, 0) AS tien_ve,
    COALESCE(ctd.tien_combo, 0) AS tien_combo,
    COALESCE(dh.so_tien_giam, 0) AS so_tien_giam,
    dh.tong_tien
  FROM don_hang dh
  JOIN dat_ve dv ON dv.id = dh.dat_ve_id
  JOIN suat_chieu sc ON sc.id = dv.suat_chieu_id
  JOIN phong_chieu pc ON pc.id = sc.phong_id
  LEFT JOIN ve_theo_don vtd ON vtd.dat_ve_id = dv.id
  LEFT JOIN combo_theo_don ctd ON ctd.don_hang_id = dh.id
  WHERE dh.trang_thai = 'DA_THANH_TOAN'
)
SELECT
  r.id AS rap_id,
  r.ten_rap,
  r.thanh_pho,
  COUNT(dhct.don_hang_id)::INTEGER AS so_don_hang,
  COALESCE(SUM(dhct.so_ve_ban), 0)::INTEGER AS so_ve_ban,
  COALESCE(SUM(dhct.tien_ve), 0)::NUMERIC(14, 0) AS doanh_thu_ve,
  COALESCE(SUM(dhct.tien_combo), 0)::NUMERIC(14, 0) AS doanh_thu_combo,
  COALESCE(SUM(dhct.so_tien_giam), 0)::NUMERIC(14, 0) AS tong_giam_gia,
  COALESCE(SUM(dhct.tong_tien), 0)::NUMERIC(14, 0) AS tong_doanh_thu
FROM rap r
LEFT JOIN don_hang_chi_tiet dhct ON dhct.rap_id = r.id
GROUP BY r.id, r.ten_rap, r.thanh_pho
ORDER BY tong_doanh_thu DESC, r.id ASC;

-- 2. View doanh thu theo phim
CREATE OR REPLACE VIEW vw_doanh_thu_theo_phim AS
WITH ve_theo_don AS (
  SELECT
    v.dat_ve_id,
    COUNT(v.id) FILTER (WHERE v.trang_thai <> 'DA_HUY') AS so_ve_ban,
    COALESCE(SUM(v.gia) FILTER (WHERE v.trang_thai <> 'DA_HUY'), 0) AS tien_ve
  FROM ve v
  GROUP BY v.dat_ve_id
),
combo_theo_don AS (
  SELECT
    dhc.don_hang_id,
    COALESCE(SUM(dhc.so_luong * dhc.don_gia), 0) AS tien_combo
  FROM don_hang_combo dhc
  GROUP BY dhc.don_hang_id
),
suat_chieu_phim AS (
  SELECT
    sc.phim_id,
    COUNT(sc.id)::INTEGER AS so_suat_chieu
  FROM suat_chieu sc
  GROUP BY sc.phim_id
),
don_hang_chi_tiet AS (
  SELECT
    sc.phim_id,
    dh.id AS don_hang_id,
    COALESCE(vtd.so_ve_ban, 0) AS so_ve_ban,
    COALESCE(vtd.tien_ve, 0) AS tien_ve,
    COALESCE(ctd.tien_combo, 0) AS tien_combo,
    COALESCE(dh.so_tien_giam, 0) AS so_tien_giam,
    dh.tong_tien
  FROM don_hang dh
  JOIN dat_ve dv ON dv.id = dh.dat_ve_id
  JOIN suat_chieu sc ON sc.id = dv.suat_chieu_id
  LEFT JOIN ve_theo_don vtd ON vtd.dat_ve_id = dv.id
  LEFT JOIN combo_theo_don ctd ON ctd.don_hang_id = dh.id
  WHERE dh.trang_thai = 'DA_THANH_TOAN'
)
SELECT
  p.id AS phim_id,
  p.ten_phim,
  p.ngay_khoi_chieu,
  COALESCE(scp.so_suat_chieu, 0)::INTEGER AS so_suat_chieu,
  COUNT(dhct.don_hang_id)::INTEGER AS so_don_hang,
  COALESCE(SUM(dhct.so_ve_ban), 0)::INTEGER AS so_ve_ban,
  COALESCE(SUM(dhct.tien_ve), 0)::NUMERIC(14, 0) AS doanh_thu_ve,
  COALESCE(SUM(dhct.tien_combo), 0)::NUMERIC(14, 0) AS doanh_thu_combo,
  COALESCE(SUM(dhct.so_tien_giam), 0)::NUMERIC(14, 0) AS tong_giam_gia,
  COALESCE(SUM(dhct.tong_tien), 0)::NUMERIC(14, 0) AS tong_doanh_thu
FROM phim p
LEFT JOIN suat_chieu_phim scp ON scp.phim_id = p.id
LEFT JOIN don_hang_chi_tiet dhct ON dhct.phim_id = p.id
GROUP BY p.id, p.ten_phim, p.ngay_khoi_chieu, scp.so_suat_chieu
ORDER BY tong_doanh_thu DESC, p.id ASC;

-- 3. View doanh thu theo tháng
CREATE OR REPLACE VIEW vw_doanh_thu_theo_thang AS
WITH ve_theo_don AS (
  SELECT
    v.dat_ve_id,
    COUNT(v.id) FILTER (WHERE v.trang_thai <> 'DA_HUY') AS so_ve_ban,
    COALESCE(SUM(v.gia) FILTER (WHERE v.trang_thai <> 'DA_HUY'), 0) AS tien_ve
  FROM ve v
  GROUP BY v.dat_ve_id
),
combo_theo_don AS (
  SELECT
    dhc.don_hang_id,
    COALESCE(SUM(dhc.so_luong * dhc.don_gia), 0) AS tien_combo
  FROM don_hang_combo dhc
  GROUP BY dhc.don_hang_id
)
SELECT
  EXTRACT(YEAR FROM (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh'))::INTEGER AS nam,
  EXTRACT(MONTH FROM (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh'))::INTEGER AS thang,
  TO_CHAR(dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM') AS ky_bao_cao,
  COUNT(dh.id)::INTEGER AS so_don_hang,
  COALESCE(SUM(vtd.so_ve_ban), 0)::INTEGER AS so_ve_ban,
  COALESCE(SUM(vtd.tien_ve), 0)::NUMERIC(14, 0) AS doanh_thu_ve,
  COALESCE(SUM(ctd.tien_combo), 0)::NUMERIC(14, 0) AS doanh_thu_combo,
  COALESCE(SUM(dh.so_tien_giam), 0)::NUMERIC(14, 0) AS tong_giam_gia,
  COALESCE(SUM(dh.tong_tien), 0)::NUMERIC(14, 0) AS tong_doanh_thu
FROM don_hang dh
LEFT JOIN ve_theo_don vtd ON vtd.dat_ve_id = dh.dat_ve_id
LEFT JOIN combo_theo_don ctd ON ctd.don_hang_id = dh.id
WHERE dh.trang_thai = 'DA_THANH_TOAN'
GROUP BY
  EXTRACT(YEAR FROM (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')),
  EXTRACT(MONTH FROM (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')),
  TO_CHAR(dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM')
ORDER BY nam DESC, thang DESC;
