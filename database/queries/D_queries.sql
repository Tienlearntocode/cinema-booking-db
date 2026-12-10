-- =====================================================================
-- Người viết : D (Đoàn Nguyên Đức)
-- Mục đích   : Các truy vấn nghiệp vụ thuộc mảng Đơn hàng, Thanh toán, Doanh thu.
--              Bao gồm Window Function (RANK, doanh thu lũy kế), OUTER JOIN,
--              thống kê thanh toán và đối soát đơn hàng.
-- =====================================================================

-- 1. Câu hỏi nghiệp vụ: Xếp hạng các phim theo tổng doanh thu và tỷ trọng đóng góp (%) trên toàn hệ thống? (Window Function: RANK, SUM OVER)
SELECT
  phim_id,
  ten_phim,
  so_don_hang,
  so_ve_ban,
  tong_doanh_thu,
  RANK() OVER (ORDER BY tong_doanh_thu DESC) AS thu_hang_doanh_thu,
  ROUND(
    tong_doanh_thu * 100.0 / NULLIF(SUM(tong_doanh_thu) OVER (), 0),
    2
  ) AS ty_trong_phan_tram
FROM vw_doanh_thu_theo_phim
ORDER BY thu_hang_doanh_thu ASC, phim_id ASC;

-- 2. Câu hỏi nghiệp vụ: Doanh thu theo từng ngày và doanh thu lũy kế cộng dồn theo thời gian diễn biến như thế nào? (Window Function: Running Total)
WITH doanh_thu_ngay AS (
  SELECT
    (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE AS ngay,
    COUNT(dh.id)::INTEGER AS so_don_hang,
    SUM(dh.tong_tien)::NUMERIC(14, 0) AS doanh_thu_ngay
  FROM don_hang dh
  WHERE dh.trang_thai = 'DA_THANH_TOAN'
  GROUP BY (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE
)
SELECT
  ngay,
  so_don_hang,
  doanh_thu_ngay,
  SUM(doanh_thu_ngay) OVER (
    ORDER BY ngay ASC
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  )::NUMERIC(14, 0) AS doanh_thu_luy_ke
FROM doanh_thu_ngay
ORDER BY ngay ASC;

-- 3. Câu hỏi nghiệp vụ: Những combo nào chưa từng được bán trong bất kỳ đơn hàng đã thanh toán nào? (OUTER JOIN)
SELECT
  c.id AS combo_id,
  c.ten,
  c.gia,
  c.ton_kho,
  c.dang_ban
FROM combo c
LEFT JOIN (
  SELECT DISTINCT dhc.combo_id
  FROM don_hang_combo dhc
  JOIN don_hang dh ON dh.id = dhc.don_hang_id
  WHERE dh.trang_thai = 'DA_THANH_TOAN'
) da_ban ON da_ban.combo_id = c.id
WHERE da_ban.combo_id IS NULL
ORDER BY c.id ASC;

-- 4. Câu hỏi nghiệp vụ: Thống kê số lượt giao dịch, tỷ lệ thành công và tổng số tiền theo từng phương thức thanh toán?
SELECT
  tt.phuong_thuc,
  COUNT(tt.id)::INTEGER AS tong_giao_dich,
  COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'THANH_CONG')::INTEGER AS so_thanh_cong,
  COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'THAT_BAI')::INTEGER AS so_that_bai,
  COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'HOAN_TIEN')::INTEGER AS so_hoan_tien,
  COALESCE(SUM(tt.so_tien) FILTER (WHERE tt.trang_thai = 'THANH_CONG'), 0)::NUMERIC(14, 0) AS tong_tien_thanh_cong,
  ROUND(
    COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'THANH_CONG') * 100.0 / NULLIF(COUNT(tt.id), 0),
    2
  ) AS ty_le_thanh_cong_phan_tram
FROM thanh_toan tt
GROUP BY tt.phuong_thuc
ORDER BY tong_tien_thanh_cong DESC;

-- 5. Câu hỏi nghiệp vụ: Xếp hạng những khách hàng có tổng chi tiêu cao nhất từ các đơn hàng đã thanh toán? (Window Function: DENSE_RANK)
SELECT
  nd.id AS nguoi_dung_id,
  nd.ho_ten,
  nd.email,
  COUNT(dh.id)::INTEGER AS so_don_da_thanh_toan,
  SUM(dh.tong_tien)::NUMERIC(14, 0) AS tong_chi_tieu,
  DENSE_RANK() OVER (ORDER BY SUM(dh.tong_tien) DESC) AS xep_hang
FROM nguoi_dung nd
JOIN don_hang dh ON dh.nguoi_dung_id = nd.id
WHERE dh.trang_thai = 'DA_THANH_TOAN'
GROUP BY nd.id, nd.ho_ten, nd.email
ORDER BY xep_hang ASC, nd.id ASC;

-- 6. Câu hỏi nghiệp vụ: Đối soát chi tiết từng đơn hàng (tiền vé, tiền combo, giảm giá, tổng tiền thực thu và giao dịch thanh toán gần nhất)?
SELECT
  dh.id AS don_hang_id,
  nd.ho_ten AS khach_hang,
  dh.trang_thai AS trang_thai_don,
  COALESCE(v_sum.tien_ve, 0)::NUMERIC(12, 0) AS tien_ve,
  COALESCE(c_sum.tien_combo, 0)::NUMERIC(12, 0) AS tien_combo,
  dh.so_tien_giam,
  fn_tinh_tong_tien_don(dh.id) AS tong_tien_tinh_toan,
  dh.tong_tien AS tong_tien_luu_tru,
  tt_last.phuong_thuc,
  tt_last.trang_thai AS trang_thai_thanh_toan,
  tt_last.thanh_toan_luc
FROM don_hang dh
JOIN nguoi_dung nd ON nd.id = dh.nguoi_dung_id
LEFT JOIN (
  SELECT dat_ve_id, SUM(gia) AS tien_ve
  FROM ve
  WHERE trang_thai <> 'DA_HUY'
  GROUP BY dat_ve_id
) v_sum ON v_sum.dat_ve_id = dh.dat_ve_id
LEFT JOIN (
  SELECT don_hang_id, SUM(so_luong * don_gia) AS tien_combo
  FROM don_hang_combo
  GROUP BY don_hang_id
) c_sum ON c_sum.don_hang_id = dh.id
LEFT JOIN LATERAL (
  SELECT tt.phuong_thuc, tt.trang_thai, tt.thanh_toan_luc
  FROM thanh_toan tt
  WHERE tt.don_hang_id = dh.id
  ORDER BY tt.thanh_toan_luc DESC, tt.id DESC
  LIMIT 1
) tt_last ON TRUE
ORDER BY dh.id DESC;
