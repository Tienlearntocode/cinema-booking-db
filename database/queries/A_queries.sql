-- ============================================================================
-- Tác giả: A - Phong Ngọc Tiến
-- Mục đích: 5 truy vấn nghiệp vụ mảng Đặt vé & Ghế (JOIN >= 3 bảng, NOT EXISTS,
--           LEFT JOIN, GROUP BY + HAVING, truy vấn con tương quan).
-- Quy ước: Mỗi truy vấn có comment nêu rõ câu hỏi nghiệp vụ nó trả lời.
-- ============================================================================

-- Q1: Tìm tất cả ghế còn trống (không bảo trì, chưa có vé hợp lệ, chưa bị giữ
--     còn hạn) của một suất chiếu cụ thể (ví dụ suat_chieu_id = 1).
-- Kỹ thuật: JOIN >= 3 bảng (suat_chieu, phong_chieu, ghe, phim) + NOT EXISTS.
SELECT
    sc.id AS suat_chieu_id,
    p.ten_phim,
    pc.ten_phong,
    g.id AS ghe_id,
    g.hang,
    g.so,
    g.loai_ghe,
    sc.gia_ve
FROM suat_chieu sc
JOIN phim p ON p.id = sc.phim_id
JOIN phong_chieu pc ON pc.id = sc.phong_id
JOIN ghe g ON g.phong_id = pc.id
WHERE sc.id = 1
  AND g.bao_tri = false
  AND NOT EXISTS (
      SELECT 1
      FROM ve v
      WHERE v.suat_chieu_id = sc.id
        AND v.ghe_id = g.id
        AND v.trang_thai <> 'DA_HUY'
  )
  AND NOT EXISTS (
      SELECT 1
      FROM giu_ghe gg
      WHERE gg.suat_chieu_id = sc.id
        AND gg.ghe_id = g.id
        AND gg.het_han_luc > now()
  )
ORDER BY g.hang, g.so;


-- Q2: Lấy lịch sử đặt vé chi tiết của từng khách hàng (tên phim, rạp, phòng,
--     ghế, giá vé, trạng thái đơn đặt).
-- Kỹ thuật: JOIN 7 bảng (nguoi_dung, dat_ve, ve, ghe, suat_chieu, phim, phong_chieu, rap).
SELECT
    nd.id AS nguoi_dung_id,
    nd.ho_ten,
    dv.id AS dat_ve_id,
    dv.trang_thai AS trang_thai_dat_ve,
    dv.tao_luc,
    r.ten_rap,
    pc.ten_phong,
    p.ten_phim,
    sc.gio_bat_dau,
    g.hang || g.so::TEXT AS vi_tri_ghe,
    v.gia,
    v.trang_thai AS trang_thai_ve
FROM nguoi_dung nd
JOIN dat_ve dv ON dv.nguoi_dung_id = nd.id
JOIN ve v ON v.dat_ve_id = dv.id
JOIN ghe g ON g.id = v.ghe_id
JOIN suat_chieu sc ON sc.id = dv.suat_chieu_id
JOIN phim p ON p.id = sc.phim_id
JOIN phong_chieu pc ON pc.id = sc.phong_id
JOIN rap r ON r.id = pc.rap_id
WHERE nd.id = 1
ORDER BY dv.tao_luc DESC, g.hang, g.so;


-- Q3: Thống kê số vé hợp lệ, số vé hủy và tỷ lệ hủy theo từng suất chiếu
--     (chỉ lấy các suất chiếu có ít nhất 1 lượt đặt vé).
-- Kỹ thuật: JOIN >= 3 bảng + LEFT JOIN + GROUP BY + HAVING.
SELECT
    sc.id AS suat_chieu_id,
    p.ten_phim,
    r.ten_rap,
    sc.gio_bat_dau,
    COUNT(v.id) AS tong_luot_ve,
    COUNT(v.id) FILTER (WHERE v.trang_thai <> 'DA_HUY') AS so_ve_hop_le,
    COUNT(v.id) FILTER (WHERE v.trang_thai = 'DA_HUY') AS so_ve_huy,
    ROUND(
        100.0 * COUNT(v.id) FILTER (WHERE v.trang_thai = 'DA_HUY') / NULLIF(COUNT(v.id), 0),
        2
    ) AS ty_le_huy_phan_tram
FROM suat_chieu sc
JOIN phim p ON p.id = sc.phim_id
JOIN phong_chieu pc ON pc.id = sc.phong_id
JOIN rap r ON r.id = pc.rap_id
LEFT JOIN ve v ON v.suat_chieu_id = sc.id
GROUP BY sc.id, p.ten_phim, r.ten_rap, sc.gio_bat_dau
HAVING COUNT(v.id) >= 1
ORDER BY ty_le_huy_phan_tram DESC, tong_luot_ve DESC;


-- Q4: Liệt kê các ghế đang được giữ tạm thời còn hiệu lực và số giây còn lại
--     trước khi hết hạn giữ chỗ.
-- Kỹ thuật: JOIN 5 bảng (giu_ghe, nguoi_dung, ghe, suat_chieu, phim).
SELECT
    gg.id AS giu_ghe_id,
    nd.ho_ten AS nguoi_giu,
    nd.email,
    p.ten_phim,
    sc.gio_bat_dau,
    g.hang || g.so::TEXT AS ma_ghe,
    gg.tao_luc,
    gg.het_han_luc,
    GREATEST(0, EXTRACT(EPOCH FROM (gg.het_han_luc - now()))::INT) AS giay_con_lai
FROM giu_ghe gg
JOIN nguoi_dung nd ON nd.id = gg.nguoi_dung_id
JOIN ghe g ON g.id = gg.ghe_id
JOIN suat_chieu sc ON sc.id = gg.suat_chieu_id
JOIN phim p ON p.id = sc.phim_id
WHERE gg.het_han_luc > now()
ORDER BY gg.het_han_luc ASC;


-- Q5: Tìm các suất chiếu sắp diễn ra có số ghế trống lớn hơn trung bình số
--     ghế trống của các suất chiếu sắp diễn ra khác.
-- Kỹ thuật: CTE + NOT EXISTS + truy vấn con tương quan / tổng hợp.
WITH ghe_trong_theo_suat AS (
    SELECT
        sc.id AS suat_chieu_id,
        sc.phim_id,
        p.ten_phim,
        sc.gio_bat_dau,
        COUNT(g.id) AS so_ghe_trong
    FROM suat_chieu sc
    JOIN phim p ON p.id = sc.phim_id
    JOIN ghe g ON g.phong_id = sc.phong_id AND g.bao_tri = false
    WHERE sc.gio_bat_dau > now()
      AND NOT EXISTS (
          SELECT 1
          FROM ve v
          WHERE v.suat_chieu_id = sc.id
            AND v.ghe_id = g.id
            AND v.trang_thai <> 'DA_HUY'
      )
      AND NOT EXISTS (
          SELECT 1
          FROM giu_ghe gg
          WHERE gg.suat_chieu_id = sc.id
            AND gg.ghe_id = g.id
            AND gg.het_han_luc > now()
      )
    GROUP BY sc.id, sc.phim_id, p.ten_phim, sc.gio_bat_dau
)
SELECT
    gts.suat_chieu_id,
    gts.ten_phim,
    gts.gio_bat_dau,
    gts.so_ghe_trong
FROM ghe_trong_theo_suat gts
WHERE gts.so_ghe_trong > (
    SELECT AVG(gts2.so_ghe_trong)
    FROM ghe_trong_theo_suat gts2
)
ORDER BY gts.gio_bat_dau ASC;
