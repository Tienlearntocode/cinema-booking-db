-- ============================================================
-- DT03 M3 - Member B (Tran Dang Long): Phim, Rap, Phong, Suat chieu
-- Noi dung: CTE de quy the_loai, GROUP BY + HAVING thong ke,
--           JOIN lich chieu, Index + EXPLAIN ANALYZE.
-- Chay thu: psql hoac DBeaver ket noi database cinema_booking.
-- Luu y: day la cac cau SELECT/EXPLAIN, khong sua du lieu.
-- ============================================================

-- ------------------------------------------------------------
-- 1. CTE DE QUY: cay the loai (the_loai.parent_id tu tham chieu)
-- Vi du du lieu: Hoat hinh (id 1, parent NULL),
--                Vo thuat (parent la Hanh dong) se hien cap 2.
-- Ket qua mau: id | ten        | cap | duong_dan
--               1 | Hoat hinh  | 1   | Hoat hinh
--               2 | Trinh tham | 1   | Trinh tham
-- ------------------------------------------------------------
WITH RECURSIVE cay_the_loai AS (
    -- Phan neo: the loai goc, khong co cha
    SELECT id, ten, parent_id, 1 AS cap, ten::text AS duong_dan
    FROM the_loai
    WHERE parent_id IS NULL

    UNION ALL

    -- Phan de quy: the loai con noi vao cha cua no
    SELECT con.id, con.ten, con.parent_id, cha.cap + 1,
           cha.duong_dan || ' > ' || con.ten
    FROM the_loai con
    JOIN cay_the_loai cha ON con.parent_id = cha.id
)
SELECT id, ten, cap, duong_dan
FROM cay_the_loai
ORDER BY duong_dan;

-- ------------------------------------------------------------
-- 2. CTE DE QUY: tat ca the loai con chau cua 1 the loai (id = 1)
-- Doi so 1 thanh id the loai muon xem. Dung de loc phim theo
-- the loai cha ma van lay duoc phim thuoc the loai con.
-- ------------------------------------------------------------
WITH RECURSIVE con_chau AS (
    SELECT id, ten, parent_id
    FROM the_loai
    WHERE id = 1

    UNION ALL

    SELECT con.id, con.ten, con.parent_id
    FROM the_loai con
    JOIN con_chau cha ON con.parent_id = cha.id
)
SELECT * FROM con_chau ORDER BY id;

-- ------------------------------------------------------------
-- 3. GROUP BY + HAVING: phim thuoc tu 2 the loai tro len
-- Conan thuoc Hoat hinh + Trinh tham nen so_the_loai = 2,
-- phim chi 1 the loai bi HAVING loc bo.
-- ------------------------------------------------------------
SELECT p.id, p.ten_phim, COUNT(ptl.the_loai_id) AS so_the_loai
FROM phim p
JOIN phim_the_loai ptl ON ptl.phim_id = p.id
GROUP BY p.id, p.ten_phim
HAVING COUNT(ptl.the_loai_id) >= 2
ORDER BY so_the_loai DESC, p.ten_phim;

-- ------------------------------------------------------------
-- 4. GROUP BY + HAVING: rap co tu 2 phong chieu tro len
-- ------------------------------------------------------------
SELECT r.id, r.ten_rap, r.thanh_pho, COUNT(pc.id) AS so_phong
FROM rap r
JOIN phong_chieu pc ON pc.rap_id = r.id
GROUP BY r.id, r.ten_rap, r.thanh_pho
HAVING COUNT(pc.id) >= 2
ORDER BY so_phong DESC;

-- ------------------------------------------------------------
-- 5. GROUP BY + HAVING: so ghe theo phong va loai ghe,
--    chi lay nhom co tu 2 ghe tro len
-- ------------------------------------------------------------
SELECT pc.ten_phong, g.loai_ghe, COUNT(*) AS so_ghe
FROM ghe g
JOIN phong_chieu pc ON pc.id = g.phong_id
WHERE g.bao_tri = false
GROUP BY pc.ten_phong, g.loai_ghe
HAVING COUNT(*) >= 2
ORDER BY pc.ten_phong, g.loai_ghe;

-- ------------------------------------------------------------
-- 6. GROUP BY + HAVING: phim co tu 2 suat chieu tro len,
--    kem gia ve trung binh, thap nhat, cao nhat
-- ------------------------------------------------------------
SELECT p.ten_phim,
       COUNT(sc.id) AS so_suat,
       AVG(sc.gia_ve) AS gia_ve_trung_binh,
       MIN(sc.gia_ve) AS gia_ve_thap_nhat,
       MAX(sc.gia_ve) AS gia_ve_cao_nhat
FROM phim p
JOIN suat_chieu sc ON sc.phim_id = p.id
GROUP BY p.id, p.ten_phim
HAVING COUNT(sc.id) >= 2
ORDER BY so_suat DESC;

-- ------------------------------------------------------------
-- 7. JOIN lich chieu day du: phim + rap + phong + suat
-- Day la truy van API lich chieu cua Member B dung o tang ung dung.
-- ------------------------------------------------------------
SELECT p.ten_phim, r.ten_rap, pc.ten_phong, pc.loai_phong,
       sc.gio_bat_dau, sc.gio_ket_thuc, sc.gia_ve
FROM suat_chieu sc
JOIN phim p ON p.id = sc.phim_id
JOIN phong_chieu pc ON pc.id = sc.phong_id
JOIN rap r ON r.id = pc.rap_id
ORDER BY sc.gio_bat_dau;

-- ------------------------------------------------------------
-- 8. LEFT JOIN: phim chua co suat chieu nao
-- Phim moi them qua API nhung chua xep lich se hien o day.
-- ------------------------------------------------------------
SELECT p.id, p.ten_phim
FROM phim p
LEFT JOIN suat_chieu sc ON sc.phim_id = p.id
WHERE sc.id IS NULL
ORDER BY p.id;

-- ------------------------------------------------------------
-- 9. NOT EXISTS: ghe con trong cua suat chieu id = 1
-- Ghe trong = ghe thuoc phong cua suat, khong bao tri,
-- va chua co ve nao trong suat do.
-- ------------------------------------------------------------
SELECT g.id, g.hang, g.so, g.loai_ghe
FROM ghe g
JOIN suat_chieu sc ON sc.phong_id = g.phong_id
WHERE sc.id = 1
  AND g.bao_tri = false
  AND NOT EXISTS (
      SELECT 1 FROM ve v
      WHERE v.suat_chieu_id = sc.id AND v.ghe_id = g.id
  )
ORDER BY g.hang, g.so;

-- ------------------------------------------------------------
-- 10. INDEX + EXPLAIN ANALYZE
-- Schema da co san cac index:
--   suat_chieu(phim_id, gio_bat_dau), suat_chieu(phong_id, gio_bat_dau),
--   dat_ve(nguoi_dung_id), don_hang(nguoi_dung_id),
--   thanh_toan(don_hang_id), giu_ghe(het_han_luc),
--   nhat_ky_kiem_toan(bang_ten, thoi_gian)
-- cong cac UNIQUE nhu the_loai(ten), nguoi_dung(email),
-- phong_chieu(rap_id, ten_phong), ghe(phong_id, hang, so),
-- ve(suat_chieu_id, ghe_id), giu_ghe(suat_chieu_id, ghe_id).
-- Tong so index > 5 theo yeu cau M3. Hai cau duoi chung minh
-- truy van lich chieu dung index thay vi quet toan bang
-- (khi du lieu seed du lon, ke hoach se hien Index Scan;
--  du lieu it thi PostgreSQL co the chon Seq Scan vi re hon,
--  do la hanh vi dung cua bo toi uu, ghi ro khi bao cao).
-- ------------------------------------------------------------
EXPLAIN ANALYZE
SELECT id, phong_id, gio_bat_dau, gio_ket_thuc, gia_ve
FROM suat_chieu
WHERE phim_id = 1
ORDER BY gio_bat_dau;

EXPLAIN ANALYZE
SELECT id, phim_id, gio_bat_dau, gio_ket_thuc, gia_ve
FROM suat_chieu
WHERE phong_id = 1
ORDER BY gio_bat_dau;

-- Xem danh sach index hien co trong database:
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;
