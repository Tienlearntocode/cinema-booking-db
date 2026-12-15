-- Người viết: Hoàng Đình Quang
-- Mục đích: truy vấn nghiệp vụ của mảng khuyến mãi, thành viên và đánh giá.

-- Câu hỏi 1: Liệt kê mã khuyến mãi đang còn hiệu lực.
SELECT id, ma, loai, gia_tri, so_luong_con_lai, ngay_bat_dau, ngay_ket_thuc
FROM khuyen_mai
WHERE ngay_bat_dau <= CURRENT_DATE
  AND ngay_ket_thuc >= CURRENT_DATE
  AND so_luong_con_lai > 0
ORDER BY ngay_ket_thuc, ma;

-- Câu hỏi 2: Tìm đơn hàng đã dùng từng mã khuyến mãi.
SELECT dh.id AS don_hang_id, nd.ho_ten, km.ma, dh.tong_tien, dh.so_tien_giam
FROM don_hang dh
JOIN nguoi_dung nd ON nd.id = dh.nguoi_dung_id
JOIN khuyen_mai km ON km.id = dh.khuyen_mai_id
ORDER BY dh.tao_luc DESC;

-- Câu hỏi 3: Thống kê số lượt được sử dụng theo từng mã.
SELECT km.ma, COUNT(dh.id) AS so_luot_su_dung,
       COALESCE(SUM(dh.so_tien_giam), 0) AS tong_giam
FROM khuyen_mai km
LEFT JOIN don_hang dh ON dh.khuyen_mai_id = km.id
GROUP BY km.id, km.ma
ORDER BY so_luot_su_dung DESC, km.ma;

-- Câu hỏi 4: Liệt kê thẻ thành viên theo hạng.
SELECT nd.ho_ten, ttv.hang, ttv.diem_tich_luy, ttv.ngay_cap
FROM the_thanh_vien ttv
JOIN nguoi_dung nd ON nd.id = ttv.nguoi_dung_id
ORDER BY ttv.diem_tich_luy DESC;

-- Câu hỏi 5: Tìm khách có điểm cao hơn trung bình các thẻ.
SELECT nd.ho_ten, ttv.diem_tich_luy
FROM the_thanh_vien ttv
JOIN nguoi_dung nd ON nd.id = ttv.nguoi_dung_id
WHERE ttv.diem_tich_luy > (
  SELECT AVG(diem_tich_luy)
  FROM the_thanh_vien
);

-- Câu hỏi 6: Tìm phim có điểm trung bình cao hơn điểm trung bình của thể loại tương ứng.
WITH diem_phim AS (
  SELECT p.id AS phim_id, p.ten_phim, AVG(dg.diem_so) AS diem_trung_binh
  FROM phim p
  JOIN danh_gia dg ON dg.phim_id = p.id
  GROUP BY p.id, p.ten_phim
)
SELECT dp.phim_id, dp.ten_phim,
       ROUND(dp.diem_trung_binh, 2) AS diem_phim
FROM diem_phim dp
WHERE dp.diem_trung_binh > (
  SELECT AVG(dg2.diem_so)
  FROM danh_gia dg2
  JOIN phim_the_loai ptl2 ON ptl2.phim_id = dg2.phim_id
  JOIN phim_the_loai ptl_hien_tai
    ON ptl_hien_tai.the_loai_id = ptl2.the_loai_id
   AND ptl_hien_tai.phim_id = dp.phim_id
)
ORDER BY diem_phim DESC;
