-- ============================================================================
-- Tác giả: A - Phong Ngọc Tiến
-- Mục đích: Sinh dữ liệu mẫu tiếng Việt đầy đủ cho 20 bảng để kiểm tra trên
--           DBeaver, test API đặt vé và chạy script k6 (100 request đồng thời).
-- Quy ước: Chạy lại nhiều lần không lỗi (idempotent, dùng ON CONFLICT / WHERE NOT EXISTS).
-- ============================================================================

BEGIN;

-- 1. Vai trò
INSERT INTO vai_tro (ten, mo_ta)
VALUES
    ('KHACH_HANG', 'Khách hàng đặt vé xem phim'),
    ('NHAN_VIEN', 'Nhân viên bán vé và soát vé tại rạp'),
    ('ADMIN', 'Quản trị viên hệ thống rạp chiếu phim')
ON CONFLICT (ten) DO NOTHING;

-- 2. Người dùng (mật khẩu mẫu dạng bcrypt hash giả lập)
INSERT INTO nguoi_dung (vai_tro_id, ho_ten, email, so_dien_thoai, mat_khau_hash)
SELECT vt.id, u.ho_ten, u.email, u.sdt, '$2b$10$demoHashValueForSeedDataOnly1234567890123456789012'
FROM (
    VALUES
        ('KHACH_HANG', 'Nguyễn Minh Anh',   'minhanh@example.com',   '0901000001'),
        ('KHACH_HANG', 'Trần Quốc Bảo',     'quocbao@example.com',   '0901000002'),
        ('KHACH_HANG', 'Lê Thu Hà',         'thuha@example.com',     '0901000003'),
        ('KHACH_HANG', 'Phạm Đức Huy',      'duchuy@example.com',    '0901000004'),
        ('KHACH_HANG', 'Hoàng Lan Chi',     'lanchi@example.com',    '0901000005'),
        ('KHACH_HANG', 'Vũ Tuấn Kiệt',      'tuankiet@example.com',  '0901000006'),
        ('KHACH_HANG', 'Đặng Ngọc Mai',     'ngocmai@example.com',   '0901000007'),
        ('KHACH_HANG', 'Bùi Gia Phúc',      'giaphuc@example.com',   '0901000008'),
        ('KHACH_HANG', 'Đỗ Khánh Linh',     'khanhlinh@example.com', '0901000009'),
        ('KHACH_HANG', 'Ngô Hải Nam',       'hainam@example.com',    '0901000010'),
        ('NHAN_VIEN',  'Nguyễn Thị Hương',  'nhanvien1@cinema.vn',   '0912000001'),
        ('ADMIN',      'Phong Ngọc Tiến',   'admin@cinema.vn',       '0988000001')
) AS u(role_name, ho_ten, email, sdt)
JOIN vai_tro vt ON vt.ten = u.role_name
ON CONFLICT (email) DO NOTHING;

-- 3. Thẻ thành viên (1-1 với nguoi_dung)
INSERT INTO the_thanh_vien (nguoi_dung_id, hang, diem_tich_luy)
SELECT nd.id,
       CASE
           WHEN nd.id % 4 = 0 THEN 'KIM_CUONG'::hang_the
           WHEN nd.id % 3 = 0 THEN 'VANG'::hang_the
           WHEN nd.id % 2 = 0 THEN 'BAC'::hang_the
           ELSE 'DONG'::hang_the
       END,
       (nd.id * 120)
FROM nguoi_dung nd
WHERE NOT EXISTS (
    SELECT 1 FROM the_thanh_vien ttv WHERE ttv.nguoi_dung_id = nd.id
);

-- 4. Thể loại phim (có phân cấp cha - con đệ quy)
INSERT INTO the_loai (ten, parent_id)
VALUES
    ('Hành động', NULL),
    ('Tình cảm', NULL),
    ('Hài hước', NULL),
    ('Kinh dị', NULL),
    ('Hoạt hình', NULL),
    ('Khoa học viễn tưởng', NULL)
ON CONFLICT (ten) DO NOTHING;

INSERT INTO the_loai (ten, parent_id)
SELECT sub.ten, p.id
FROM (
    VALUES
        ('Võ thuật', 'Hành động'),
        ('Siêu anh hùng', 'Hành động'),
        ('Tâm lý - Lãng mạn', 'Tình cảm'),
        ('Gia đình', 'Hài hước')
) AS sub(ten, parent_ten)
JOIN the_loai p ON p.ten = sub.parent_ten
ON CONFLICT (ten) DO NOTHING;

-- 5. Phim
INSERT INTO phim (ten_phim, mo_ta, thoi_luong, ngay_khoi_chieu, gioi_han_tuoi)
SELECT v.ten_phim, v.mo_ta, v.thoi_luong, v.ngay_khoi_chieu::date, v.gioi_han_tuoi
FROM (
    VALUES
        ('Lật Mặt 7: Một Điều Ước', 'Phim tâm lý gia đình Việt Nam ăn khách', 138, '2026-11-15', 13),
        ('Đào, Phở và Piano', 'Phim lịch sử chiến tranh tại Hà Nội mùa đông 1946', 100, '2026-11-20', 13),
        ('Dune: Hành Tinh Cát 2', 'Sử thi khoa học viễn tưởng trên hành tinh Arrakis', 166, '2026-12-01', 13),
        ('Kung Fu Panda 4', 'Hành trình mới của gấu trúc Po trở thành thủ lĩnh tinh thần', 94, '2026-12-05', 0),
        ('Quật Mộ Trùng Ma', 'Phim kinh dị bí ẩn về phong thủy và tâm linh', 134, '2026-12-10', 16),
        ('Mai', 'Câu chuyện tình yêu và những lát cắt đời thường tại Sài Gòn', 131, '2026-11-10', 18)
) AS v(ten_phim, mo_ta, thoi_luong, ngay_khoi_chieu, gioi_han_tuoi)
WHERE NOT EXISTS (
    SELECT 1 FROM phim p WHERE p.ten_phim = v.ten_phim
);

-- 6. Phim - Thể loại (n-n)
INSERT INTO phim_the_loai (phim_id, the_loai_id)
SELECT p.id, tl.id
FROM (
    VALUES
        ('Lật Mặt 7: Một Điều Ước', 'Gia đình'),
        ('Lật Mặt 7: Một Điều Ước', 'Tâm lý - Lãng mạn'),
        ('Đào, Phở và Piano', 'Tình cảm'),
        ('Dune: Hành Tinh Cát 2', 'Khoa học viễn tưởng'),
        ('Dune: Hành Tinh Cát 2', 'Hành động'),
        ('Kung Fu Panda 4', 'Hoạt hình'),
        ('Kung Fu Panda 4', 'Võ thuật'),
        ('Quật Mộ Trùng Ma', 'Kinh dị'),
        ('Mai', 'Tâm lý - Lãng mạn')
) AS m(ten_phim, ten_the_loai)
JOIN phim p ON p.ten_phim = m.ten_phim
JOIN the_loai tl ON tl.ten = m.ten_the_loai
ON CONFLICT DO NOTHING;

-- 7. Rạp chiếu phim
INSERT INTO rap (ten_rap, dia_chi, thanh_pho, so_dien_thoai)
SELECT v.ten_rap, v.dia_chi, v.thanh_pho, v.sdt
FROM (
    VALUES
        ('CGV Vincom Bà Triệu', '191 Bà Triệu, Hai Bà Trưng', 'Hà Nội', '02439743333'),
        ('Galaxy Nguyễn Du', '116 Nguyễn Du, Quận 1', 'TP. Hồ Chí Minh', '02838235235'),
        ('Lotte Cinema Đà Nẵng', '6 Nại Nam, Hải Châu', 'Đà Nẵng', '02363624624')
) AS v(ten_rap, dia_chi, thanh_pho, sdt)
WHERE NOT EXISTS (
    SELECT 1 FROM rap r WHERE r.ten_rap = v.ten_rap
);

-- 8. Phòng chiếu
INSERT INTO phong_chieu (rap_id, ten_phong, loai_phong)
SELECT r.id, pc.ten_phong, pc.loai_phong
FROM (
    VALUES
        ('CGV Vincom Bà Triệu', 'Phòng 1', '2D'),
        ('CGV Vincom Bà Triệu', 'Phòng IMAX', 'IMAX'),
        ('Galaxy Nguyễn Du', 'Phòng 1', '2D'),
        ('Galaxy Nguyễn Du', 'Phòng 2', '3D'),
        ('Lotte Cinema Đà Nẵng', 'Phòng 1', '2D')
) AS pc(ten_rap, ten_phong, loai_phong)
JOIN rap r ON r.ten_rap = pc.ten_rap
ON CONFLICT (rap_id, ten_phong) DO NOTHING;

-- 9. Ghế (mỗi phòng mới: 4 hàng A..D x 8 ghế = 32 ghế, đánh dấu 1 ghế bảo trì ở hàng D số 8)
INSERT INTO ghe (phong_id, hang, so, loai_ghe, bao_tri)
SELECT pc.id,
       h.hang,
       s.so,
       CASE
           WHEN h.hang = 'D' THEN 'DOI'
           WHEN h.hang = 'C' THEN 'VIP'
           ELSE 'THUONG'
       END,
       (h.hang = 'D' AND s.so = 8)
FROM phong_chieu pc
CROSS JOIN (VALUES ('A'), ('B'), ('C'), ('D')) AS h(hang)
CROSS JOIN generate_series(1, 8) AS s(so)
ON CONFLICT (phong_id, hang, so) DO NOTHING;

-- 10. Suất chiếu sắp diễn ra (trong 1..5 ngày tới, không trùng giờ trong cùng phòng)
INSERT INTO suat_chieu (phim_id, phong_id, gio_bat_dau, gio_ket_thuc, gia_ve)
SELECT p.id, pc.id,
       date_trunc('hour', now()) + make_interval(days => sc.ngay_offset, hours => sc.gio_offset),
       date_trunc('hour', now()) + make_interval(days => sc.ngay_offset, hours => sc.gio_offset + 3),
       sc.gia_ve
FROM (
    VALUES
        ('Lật Mặt 7: Một Điều Ước', 'CGV Vincom Bà Triệu', 'Phòng 1',    1, 10, 95000),
        ('Dune: Hành Tinh Cát 2',   'CGV Vincom Bà Triệu', 'Phòng IMAX', 1, 14, 150000),
        ('Kung Fu Panda 4',         'CGV Vincom Bà Triệu', 'Phòng 1',    1, 18, 85000),
        ('Quật Mộ Trùng Ma',        'Galaxy Nguyễn Du',    'Phòng 1',    2, 19, 100000),
        ('Mai',                     'Galaxy Nguyễn Du',    'Phòng 2',    2, 20, 110000),
        ('Đào, Phở và Piano',       'Lotte Cinema Đà Nẵng','Phòng 1',    3, 17, 75000)
) AS sc(ten_phim, ten_rap, ten_phong, ngay_offset, gio_offset, gia_ve)
JOIN phim p ON p.ten_phim = sc.ten_phim
JOIN rap r ON r.ten_rap = sc.ten_rap
JOIN phong_chieu pc ON pc.rap_id = r.id AND pc.ten_phong = sc.ten_phong
WHERE NOT EXISTS (
    SELECT 1 FROM suat_chieu existing
    WHERE existing.phim_id = p.id
      AND existing.phong_id = pc.id
      AND existing.gio_bat_dau > now()
);

-- 11. Combo bắp nước
INSERT INTO combo (ten, mo_ta, gia, ton_kho, dang_ban)
SELECT v.ten, v.mo_ta, v.gia, v.ton_kho, true
FROM (
    VALUES
        ('Combo Solo', '1 Bắp ngọt vừa + 1 Coca lớn', 79000, 150),
        ('Combo Đôi Ngọt Ngào', '1 Bắp lớn vị phô mai + 2 Coca lớn', 119000, 120),
        ('Combo Gia Đình', '2 Bắp lớn + 4 Nước ngọt', 219000, 60),
        ('Bắp Rang Bơ Phô Mai', 'Hộp bắp lớn phủ phô mai', 55000, 200),
        ('Nước Ngọt Lớn', 'Coca-Cola / Sprite / Fanta 32oz', 35000, 300)
) AS v(ten, mo_ta, gia, ton_kho)
WHERE NOT EXISTS (
    SELECT 1 FROM combo c WHERE c.ten = v.ten
);

-- 12. Khuyến mãi
INSERT INTO khuyen_mai (ma, mo_ta, loai, gia_tri, so_luong_con_lai, ngay_bat_dau, ngay_ket_thuc)
VALUES
    ('GIAM20K', 'Giảm 20.000đ cho đơn từ 150.000đ', 'SO_TIEN', 20000, 500, CURRENT_DATE - 5, CURRENT_DATE + 30),
    ('VIP10PT', 'Giảm 10% cho thành viên', 'PHAN_TRAM', 10, 300, CURRENT_DATE - 5, CURRENT_DATE + 30),
    ('CUOITUAN50K', 'Ưu đãi cuối tuần giảm 50.000đ', 'SO_TIEN', 50000, 100, CURRENT_DATE, CURRENT_DATE + 60)
ON CONFLICT (ma) DO NOTHING;

-- 13. Tạo vài lượt đặt vé, vé, đơn hàng, combo, thanh toán, giữ ghế qua sp_dat_ve / sp_giu_ghe
DO $$
DECLARE
    v_user_1    INT;
    v_user_2    INT;
    v_user_3    INT;
    v_suat_1    INT;
    v_suat_2    INT;
    v_ghe_1     INT;
    v_ghe_2     INT;
    v_ghe_3     INT;
    v_ghe_4     INT;
    v_dat_ve_1  INT;
    v_don_1     INT;
    v_dat_ve_2  INT;
    v_don_2     INT;
    v_giu_id    INT;
    v_combo_id  INT;
    v_combo_gia NUMERIC(12, 0);
BEGIN
    SELECT id INTO v_user_1 FROM nguoi_dung WHERE email = 'minhanh@example.com';
    SELECT id INTO v_user_2 FROM nguoi_dung WHERE email = 'quocbao@example.com';
    SELECT id INTO v_user_3 FROM nguoi_dung WHERE email = 'thuha@example.com';

    SELECT sc.id INTO v_suat_1
    FROM suat_chieu sc
    JOIN phim p ON p.id = sc.phim_id
    WHERE p.ten_phim = 'Lật Mặt 7: Một Điều Ước' AND sc.gio_bat_dau > now()
    ORDER BY sc.id LIMIT 1;

    SELECT sc.id INTO v_suat_2
    FROM suat_chieu sc
    JOIN phim p ON p.id = sc.phim_id
    WHERE p.ten_phim = 'Dune: Hành Tinh Cát 2' AND sc.gio_bat_dau > now()
    ORDER BY sc.id LIMIT 1;

    IF v_suat_1 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dat_ve WHERE suat_chieu_id = v_suat_1) THEN
        SELECT g.id INTO v_ghe_1 FROM ghe g JOIN suat_chieu sc ON sc.phong_id = g.phong_id WHERE sc.id = v_suat_1 AND g.hang = 'A' AND g.so = 1;
        SELECT g.id INTO v_ghe_2 FROM ghe g JOIN suat_chieu sc ON sc.phong_id = g.phong_id WHERE sc.id = v_suat_1 AND g.hang = 'A' AND g.so = 2;
        SELECT g.id INTO v_ghe_3 FROM ghe g JOIN suat_chieu sc ON sc.phong_id = g.phong_id WHERE sc.id = v_suat_1 AND g.hang = 'B' AND g.so = 3;

        CALL sp_dat_ve(v_user_1, v_suat_1, ARRAY[v_ghe_1, v_ghe_2], 15, v_dat_ve_1, v_don_1);

        -- Thêm combo + thanh toán thành công cho đơn 1
        SELECT id, gia INTO v_combo_id, v_combo_gia FROM combo WHERE ten = 'Combo Đôi Ngọt Ngào' LIMIT 1;
        IF v_combo_id IS NOT NULL THEN
            INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
            VALUES (v_don_1, v_combo_id, 1, v_combo_gia)
            ON CONFLICT DO NOTHING;

            UPDATE don_hang SET tong_tien = tong_tien + v_combo_gia, trang_thai = 'DA_THANH_TOAN' WHERE id = v_don_1;
            UPDATE dat_ve SET trang_thai = 'DA_XAC_NHAN' WHERE id = v_dat_ve_1;
            UPDATE ve SET trang_thai = 'DA_XUAT' WHERE dat_ve_id = v_dat_ve_1;

            INSERT INTO thanh_toan (don_hang_id, so_tien, phuong_thuc, trang_thai)
            SELECT id, tong_tien, 'VI_DIEN_TU', 'THANH_CONG' FROM don_hang WHERE id = v_don_1;
        END IF;

        -- Giữ tạm 1 ghế ở suất 1
        CALL sp_giu_ghe(v_user_2, v_suat_1, v_ghe_3, 15, v_giu_id);
    END IF;

    IF v_suat_2 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dat_ve WHERE suat_chieu_id = v_suat_2) THEN
        SELECT g.id INTO v_ghe_4 FROM ghe g JOIN suat_chieu sc ON sc.phong_id = g.phong_id WHERE sc.id = v_suat_2 AND g.hang = 'C' AND g.so = 4;
        CALL sp_dat_ve(v_user_3, v_suat_2, ARRAY[v_ghe_4], 15, v_dat_ve_2, v_don_2);
    END IF;
END $$;

-- 14. Đánh giá phim (1 người / 1 phim)
INSERT INTO danh_gia (nguoi_dung_id, phim_id, diem_so, noi_dung)
SELECT nd.id, p.id, dg.diem, dg.noi_dung
FROM (
    VALUES
        ('minhanh@example.com', 'Lật Mặt 7: Một Điều Ước', 5, 'Phim cảm động, diễn xuất tự nhiên'),
        ('quocbao@example.com', 'Dune: Hành Tinh Cát 2', 5, 'Hình ảnh IMAX và âm thanh quá đỉnh'),
        ('thuha@example.com',   'Mai', 4, 'Kịch bản sâu sắc, nhạc phim hay')
) AS dg(email, ten_phim, diem, noi_dung)
JOIN nguoi_dung nd ON nd.email = dg.email
JOIN phim p ON p.ten_phim = dg.ten_phim
ON CONFLICT (nguoi_dung_id, phim_id) DO NOTHING;

-- 15. Nhật ký kiểm toán mẫu
INSERT INTO nhat_ky_kiem_toan (bang_ten, ban_ghi_id, hanh_dong, du_lieu_cu, du_lieu_moi, nguoi_thuc_hien)
SELECT 'suat_chieu', sc.id::TEXT, 'INSERT', NULL, jsonb_build_object('gia_ve', sc.gia_ve), 'cinema_owner'
FROM suat_chieu sc
WHERE NOT EXISTS (SELECT 1 FROM nhat_ky_kiem_toan)
LIMIT 3;

COMMIT;
