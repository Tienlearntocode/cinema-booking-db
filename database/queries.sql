-- Hướng dẫn: file tổng hợp truy vấn nghiệp vụ của cả nhóm do E (Hoàng Đình Quang) tổng hợp.

-- Câu hỏi 1: Liệt kê khuyến mãi còn hạn và còn lượt.
SELECT id, ma, gia_tri, so_luong_con_lai
FROM khuyen_mai
WHERE ngay_bat_dau <= CURRENT_DATE
  AND ngay_ket_thuc >= CURRENT_DATE
  AND so_luong_con_lai > 0;

-- Câu hỏi 2: Liệt kê thẻ thành viên cùng khách hàng.
SELECT nd.ho_ten, ttv.hang, ttv.diem_tich_luy
FROM the_thanh_vien ttv
JOIN nguoi_dung nd ON nd.id = ttv.nguoi_dung_id;

-- Câu hỏi 3: Tìm đánh giá của từng khách cho từng phim.
SELECT nd.ho_ten, p.ten_phim, dg.diem_so, dg.noi_dung
FROM danh_gia dg
JOIN nguoi_dung nd ON nd.id = dg.nguoi_dung_id
JOIN phim p ON p.id = dg.phim_id;

-- Câu hỏi 4: Tính điểm trung bình của mỗi phim.
SELECT p.ten_phim, ROUND(AVG(dg.diem_so), 2) AS diem_trung_binh
FROM phim p
LEFT JOIN danh_gia dg ON dg.phim_id = p.id
GROUP BY p.id, p.ten_phim;

-- Câu hỏi 5: Tìm phim có điểm cao hơn trung bình thể loại của nó.
SELECT p.ten_phim,
       ROUND(AVG(dg.diem_so), 2) AS diem_phim
FROM phim p
JOIN danh_gia dg ON dg.phim_id = p.id
WHERE dg.diem_so > (
  SELECT AVG(dg2.diem_so)
  FROM danh_gia dg2
  JOIN phim_the_loai ptl2 ON ptl2.phim_id = dg2.phim_id
  JOIN phim_the_loai ptl ON ptl.the_loai_id = ptl2.the_loai_id
)
GROUP BY p.id, p.ten_phim;

-- Câu hỏi 6: Tìm khách đã xem ít nhất một phim thuộc thể loại Hành động.
SELECT DISTINCT nd.id, nd.ho_ten
FROM nguoi_dung nd
JOIN don_hang dh ON dh.nguoi_dung_id = nd.id
JOIN dat_ve dv ON dv.id = dh.dat_ve_id
JOIN ve v ON v.dat_ve_id = dv.id
JOIN suat_chieu sc ON sc.id = v.suat_chieu_id
JOIN phim_the_loai ptl ON ptl.phim_id = sc.phim_id
JOIN the_loai tl ON tl.id = ptl.the_loai_id
WHERE tl.ten = 'Hành động'
  AND dh.trang_thai = 'DA_THANH_TOAN';

-- Câu hỏi 7: Phép chia - khách đã xem mọi phim thuộc thể loại Hành động.
SELECT nd.id, nd.ho_ten
FROM nguoi_dung nd
WHERE NOT EXISTS (
  SELECT p.id
  FROM phim p
  JOIN phim_the_loai ptl ON ptl.phim_id = p.id
  JOIN the_loai tl ON tl.id = ptl.the_loai_id
  WHERE tl.ten = 'Hành động'
  AND NOT EXISTS (
    SELECT 1
    FROM don_hang dh
    JOIN dat_ve dv ON dv.id = dh.dat_ve_id
    JOIN ve v ON v.dat_ve_id = dv.id
    JOIN suat_chieu sc ON sc.id = v.suat_chieu_id
    WHERE dh.nguoi_dung_id = nd.id
      AND sc.phim_id = p.id
      AND dh.trang_thai = 'DA_THANH_TOAN'
  )
);

-- Câu hỏi 8: Ghế trống của một suất chiếu.
SELECT g.id, g.hang, g.so
FROM ghe g
JOIN phong_chieu pc ON pc.id = g.phong_id
JOIN suat_chieu sc ON sc.phong_id = pc.id
WHERE sc.id = 1
  AND g.bao_tri = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM ve v
    WHERE v.suat_chieu_id = sc.id
      AND v.ghe_id = g.id
      AND v.trang_thai <> 'DA_HUY'
  );

-- Câu hỏi 9: Suất chiếu sắp tới kèm tên phim và rạp.
SELECT sc.id, p.ten_phim, r.ten_rap, sc.gio_bat_dau, sc.gia_ve
FROM suat_chieu sc
JOIN phim p ON p.id = sc.phim_id
JOIN phong_chieu pc ON pc.id = sc.phong_id
JOIN rap r ON r.id = pc.rap_id
WHERE sc.gio_bat_dau > CURRENT_TIMESTAMP
ORDER BY sc.gio_bat_dau;

-- Câu hỏi 10: Danh sách phim đang có suất chiếu.
SELECT DISTINCT p.id, p.ten_phim
FROM phim p
JOIN suat_chieu sc ON sc.phim_id = p.id
WHERE sc.gio_ket_thuc > CURRENT_TIMESTAMP;

-- Câu hỏi 11: Đếm số suất chiếu theo phim.
SELECT p.ten_phim, COUNT(sc.id) AS so_suat
FROM phim p
LEFT JOIN suat_chieu sc ON sc.phim_id = p.id
GROUP BY p.id, p.ten_phim
ORDER BY so_suat DESC;

-- Câu hỏi 12: Tỷ lệ lấp đầy ghế theo phòng.
SELECT pc.ten_phong,
       COUNT(DISTINCT g.id) AS tong_ghe,
       COUNT(DISTINCT v.ghe_id) AS ghe_da_ban
FROM phong_chieu pc
JOIN ghe g ON g.phong_id = pc.id
LEFT JOIN suat_chieu sc ON sc.phong_id = pc.id
LEFT JOIN ve v ON v.suat_chieu_id = sc.id
  AND v.trang_thai <> 'DA_HUY'
GROUP BY pc.id, pc.ten_phong
HAVING COUNT(DISTINCT g.id) > 0;

-- Câu hỏi 13: Doanh thu theo rạp.
SELECT r.ten_rap, SUM(dh.tong_tien - dh.so_tien_giam) AS doanh_thu
FROM don_hang dh
JOIN dat_ve dv ON dv.id = dh.dat_ve_id
JOIN suat_chieu sc ON sc.id = dv.suat_chieu_id
JOIN phong_chieu pc ON pc.id = sc.phong_id
JOIN rap r ON r.id = pc.rap_id
WHERE dh.trang_thai = 'DA_THANH_TOAN'
GROUP BY r.id, r.ten_rap
ORDER BY doanh_thu DESC;

-- Câu hỏi 14: Doanh thu theo phim.
SELECT p.ten_phim, SUM(dh.tong_tien - dh.so_tien_giam) AS doanh_thu
FROM don_hang dh
JOIN dat_ve dv ON dv.id = dh.dat_ve_id
JOIN suat_chieu sc ON sc.id = dv.suat_chieu_id
JOIN phim p ON p.id = sc.phim_id
WHERE dh.trang_thai = 'DA_THANH_TOAN'
GROUP BY p.id, p.ten_phim
ORDER BY doanh_thu DESC;

-- Câu hỏi 15: Doanh thu theo tháng.
SELECT DATE_TRUNC('month', dh.tao_luc) AS thang,
       SUM(dh.tong_tien - dh.so_tien_giam) AS doanh_thu
FROM don_hang dh
WHERE dh.trang_thai = 'DA_THANH_TOAN'
GROUP BY DATE_TRUNC('month', dh.tao_luc)
ORDER BY thang;

-- Câu hỏi 16: Xếp hạng khách theo tổng chi tiêu.
SELECT nd.ho_ten,
       SUM(dh.tong_tien - dh.so_tien_giam) AS tong_chi,
       RANK() OVER (ORDER BY SUM(dh.tong_tien - dh.so_tien_giam) DESC) AS hang
FROM nguoi_dung nd
JOIN don_hang dh ON dh.nguoi_dung_id = nd.id
WHERE dh.trang_thai = 'DA_THANH_TOAN'
GROUP BY nd.id, nd.ho_ten;

-- Câu hỏi 17: Combo chưa từng được bán.
SELECT c.id, c.ten
FROM combo c
WHERE NOT EXISTS (
  SELECT 1 FROM don_hang_combo dhc
  WHERE dhc.combo_id = c.id
);

-- Câu hỏi 18: Liệt kê đơn hàng và trạng thái thanh toán.
SELECT dh.id, dh.trang_thai AS trang_thai_don,
       COALESCE(tp.trang_thai::TEXT, 'CHUA_CO') AS trang_thai_thanh_toan
FROM don_hang dh
LEFT JOIN thanh_toan tp ON tp.don_hang_id = dh.id;

-- Câu hỏi 19: Đánh giá cao nhất theo từng phim.
SELECT p.ten_phim, dg.diem_so, dg.noi_dung
FROM danh_gia dg
JOIN phim p ON p.id = dg.phim_id
WHERE dg.diem_so = (
  SELECT MAX(dg2.diem_so)
  FROM danh_gia dg2
  WHERE dg2.phim_id = dg.phim_id
);

-- Câu hỏi 20: Kiểm tra khách dùng một mã khuyến mãi nhiều lần.
SELECT nd.ho_ten, km.ma, COUNT(*) AS so_lan_dung
FROM don_hang dh
JOIN nguoi_dung nd ON nd.id = dh.nguoi_dung_id
JOIN khuyen_mai km ON km.id = dh.khuyen_mai_id
GROUP BY nd.id, nd.ho_ten, km.id, km.ma
HAVING COUNT(*) > 1;
