-- ============================================================================
-- Tác giả: A - Phong Ngọc Tiến
-- Mục đích: Stored procedures xử lý giữ ghế, đặt vé (chống đặt trùng bằng
--           SELECT ... FOR UPDATE + UNIQUE) và hủy đặt vé.
-- Quy ước: Chạy lại nhiều lần không lỗi (idempotent).
-- Ví dụ gọi:
--   CALL sp_giu_ghe(1, 10, 5, 10, NULL);
--   CALL sp_dat_ve(1, 10, ARRAY[5, 6], 10, NULL, NULL);
--   CALL sp_huy_dat_ve(100, 1);
--
-- Lưu ý kỹ thuật giao dịch trong PostgreSQL:
--   Khi PROCEDURE có khối EXCEPTION, PostgreSQL tự động tạo subtransaction;
--   nếu có lỗi xảy ra trong thân PROCEDURE, khối EXCEPTION bắt lỗi và toàn bộ
--   thay đổi trong subtransaction được rollback an toàn trước khi ném lỗi ra ngoài.
--   Nhờ vậy sp_dat_ve chạy đúng cả khi gọi độc lập (auto-commit) lẫn khi gọi bên
--   trong một transaction từ ứng dụng NestJS/Prisma.
-- ============================================================================

-- 1. Thủ tục giữ ghế tạm thời (trước khi xác nhận đặt vé)
CREATE OR REPLACE PROCEDURE sp_giu_ghe(
    IN p_nguoi_dung_id INT,
    IN p_suat_chieu_id INT,
    IN p_ghe_id        INT,
    IN p_phut_giu      INT DEFAULT 10,
    INOUT p_giu_ghe_id INT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_phong_suat  INT;
    v_gio_bat_dau TIMESTAMPTZ;
    v_phong_ghe   INT;
    v_bao_tri     BOOLEAN;
    v_holder_id   INT;
    v_het_han     TIMESTAMPTZ;
BEGIN
    IF p_phut_giu IS NULL OR p_phut_giu <= 0 THEN
        RAISE EXCEPTION 'Số phút giữ ghế phải > 0' USING ERRCODE = '22023';
    END IF;

    -- Khóa suất chiếu theo thứ tự chuẩn để tránh deadlock
    SELECT phong_id, gio_bat_dau
    INTO v_phong_suat, v_gio_bat_dau
    FROM suat_chieu
    WHERE id = p_suat_chieu_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Suất chiếu id=% không tồn tại', p_suat_chieu_id USING ERRCODE = 'P0002';
    END IF;

    IF v_gio_bat_dau <= now() THEN
        RAISE EXCEPTION 'Suất chiếu id=% đã bắt đầu', p_suat_chieu_id USING ERRCODE = 'P0001';
    END IF;

    -- Khóa hàng ghế mục tiêu
    SELECT phong_id, bao_tri
    INTO v_phong_ghe, v_bao_tri
    FROM ghe
    WHERE id = p_ghe_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ghế id=% không tồn tại', p_ghe_id USING ERRCODE = 'P0002';
    END IF;

    IF v_bao_tri THEN
        RAISE EXCEPTION 'Ghế id=% đang bảo trì', p_ghe_id USING ERRCODE = 'P0001';
    END IF;

    IF v_phong_ghe <> v_phong_suat THEN
        RAISE EXCEPTION 'Ghế id=% không thuộc phòng chiếu của suất chiếu id=%', p_ghe_id, p_suat_chieu_id
            USING ERRCODE = 'P0001';
    END IF;

    -- Giải phóng bản ghi giữ ghế đã hết hạn
    DELETE FROM giu_ghe
    WHERE suat_chieu_id = p_suat_chieu_id
      AND ghe_id = p_ghe_id
      AND het_han_luc <= now();

    -- Kiểm tra ghế đã có vé hợp lệ chưa
    IF EXISTS (
        SELECT 1 FROM ve
        WHERE suat_chieu_id = p_suat_chieu_id
          AND ghe_id = p_ghe_id
          AND trang_thai <> 'DA_HUY'
    ) THEN
        RAISE EXCEPTION 'Ghế id=% của suất chiếu id=% đã được đặt', p_ghe_id, p_suat_chieu_id
            USING ERRCODE = '23505';
    END IF;

    -- Kiểm tra xem có ai khác đang giữ ghế còn hạn không
    SELECT nguoi_dung_id, het_han_luc
    INTO v_holder_id, v_het_han
    FROM giu_ghe
    WHERE suat_chieu_id = p_suat_chieu_id
      AND ghe_id = p_ghe_id
    FOR UPDATE;

    IF FOUND AND v_holder_id <> p_nguoi_dung_id THEN
        RAISE EXCEPTION 'Ghế id=% đang được người dùng khác giữ đến %', p_ghe_id, v_het_han
            USING ERRCODE = '23505';
    END IF;

    IF FOUND AND v_holder_id = p_nguoi_dung_id THEN
        UPDATE giu_ghe
        SET het_han_luc = now() + make_interval(mins => p_phut_giu)
        WHERE suat_chieu_id = p_suat_chieu_id
          AND ghe_id = p_ghe_id
        RETURNING id INTO p_giu_ghe_id;
    ELSE
        INSERT INTO giu_ghe (suat_chieu_id, ghe_id, nguoi_dung_id, tao_luc, het_han_luc)
        VALUES (p_suat_chieu_id, p_ghe_id, p_nguoi_dung_id, now(), now() + make_interval(mins => p_phut_giu))
        RETURNING id INTO p_giu_ghe_id;
    END IF;

EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Ghế id=% của suất chiếu id=% đã bị người khác giữ/đặt đồng thời', p_ghe_id, p_suat_chieu_id
            USING ERRCODE = '23505';
    WHEN OTHERS THEN
        RAISE;
END;
$$;


-- 2. Thủ tục đặt vé chính (chống đặt trùng ghế bằng SELECT ... FOR UPDATE + UNIQUE)
CREATE OR REPLACE PROCEDURE sp_dat_ve(
    IN  p_nguoi_dung_id INT,
    IN  p_suat_chieu_id INT,
    IN  p_ghe_ids       INT[],
    IN  p_phut_giu      INT DEFAULT 10,
    INOUT p_dat_ve_id   INT DEFAULT NULL,
    INOUT p_don_hang_id INT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ghe_ids      INT[];
    v_phong_suat   INT;
    v_gio_bat_dau  TIMESTAMPTZ;
    v_gia_ve       NUMERIC(12, 0);
    v_so_ghe_hop_le INT;
    v_ghe_id       INT;
    v_tong_tien    NUMERIC(12, 0) := 0;
BEGIN
    IF p_ghe_ids IS NULL OR array_length(p_ghe_ids, 1) IS NULL THEN
        RAISE EXCEPTION 'Danh sách ghế đặt không được rỗng' USING ERRCODE = '22023';
    END IF;

    IF p_phut_giu IS NULL OR p_phut_giu <= 0 THEN
        RAISE EXCEPTION 'Số phút chờ thanh toán phải > 0' USING ERRCODE = '22023';
    END IF;

    -- Loại trùng và sắp xếp tăng dần id ghế để tránh deadlock khi đặt nhiều ghế
    SELECT ARRAY(SELECT DISTINCT unnest(p_ghe_ids) ORDER BY 1)
    INTO v_ghe_ids;

    -- Kiểm tra người dùng tồn tại
    IF NOT EXISTS (SELECT 1 FROM nguoi_dung WHERE id = p_nguoi_dung_id) THEN
        RAISE EXCEPTION 'Người dùng id=% không tồn tại', p_nguoi_dung_id USING ERRCODE = 'P0002';
    END IF;

    -- Khóa suất chiếu
    SELECT phong_id, gio_bat_dau, gia_ve
    INTO v_phong_suat, v_gio_bat_dau, v_gia_ve
    FROM suat_chieu
    WHERE id = p_suat_chieu_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Suất chiếu id=% không tồn tại', p_suat_chieu_id USING ERRCODE = 'P0002';
    END IF;

    IF v_gio_bat_dau <= now() THEN
        RAISE EXCEPTION 'Suất chiếu id=% đã bắt đầu hoặc kết thúc', p_suat_chieu_id USING ERRCODE = 'P0001';
    END IF;

    -- Khóa toàn bộ các ghế được yêu cầu theo thứ tự id tăng dần
    SELECT COUNT(*)
    INTO v_so_ghe_hop_le
    FROM (
        SELECT id
        FROM ghe
        WHERE id = ANY(v_ghe_ids)
          AND phong_id = v_phong_suat
          AND bao_tri = false
        ORDER BY id
        FOR UPDATE
    ) locked_seats;

    IF v_so_ghe_hop_le <> array_length(v_ghe_ids, 1) THEN
        RAISE EXCEPTION 'Có ghế không tồn tại, không thuộc phòng chiếu, hoặc đang bảo trì'
            USING ERRCODE = 'P0001';
    END IF;

    -- Dọn các lượt giữ ghế đã hết hạn trên các ghế đang đặt
    DELETE FROM giu_ghe
    WHERE suat_chieu_id = p_suat_chieu_id
      AND ghe_id = ANY(v_ghe_ids)
      AND het_han_luc <= now();

    -- Kiểm tra xung đột giữ ghế của người dùng khác
    IF EXISTS (
        SELECT 1
        FROM giu_ghe
        WHERE suat_chieu_id = p_suat_chieu_id
          AND ghe_id = ANY(v_ghe_ids)
          AND nguoi_dung_id <> p_nguoi_dung_id
    ) THEN
        RAISE EXCEPTION 'Một hoặc nhiều ghế đang được người dùng khác giữ chỗ'
            USING ERRCODE = '23505';
    END IF;

    -- Khóa & kiểm tra xem có ghế nào đã có vé hợp lệ chưa
    IF EXISTS (
        SELECT 1
        FROM ve
        WHERE suat_chieu_id = p_suat_chieu_id
          AND ghe_id = ANY(v_ghe_ids)
          AND trang_thai <> 'DA_HUY'
        FOR UPDATE
    ) THEN
        RAISE EXCEPTION 'Một hoặc nhiều ghế đã có người đặt trước'
            USING ERRCODE = '23505';
    END IF;

    -- Tạo bản ghi đặt vé
    INSERT INTO dat_ve (nguoi_dung_id, suat_chieu_id, trang_thai, tao_luc, het_han_luc)
    VALUES (
        p_nguoi_dung_id,
        p_suat_chieu_id,
        'CHO_THANH_TOAN',
        now(),
        now() + make_interval(mins => p_phut_giu)
    )
    RETURNING id INTO p_dat_ve_id;

    -- Tạo từng vé cho mỗi ghế (partial unique index uq_ve_ghe_active là chốt chặn vật lý cuối cùng)
    FOREACH v_ghe_id IN ARRAY v_ghe_ids
    LOOP
        INSERT INTO ve (dat_ve_id, suat_chieu_id, ghe_id, gia, trang_thai)
        VALUES (p_dat_ve_id, p_suat_chieu_id, v_ghe_id, v_gia_ve, 'DA_DAT');

        v_tong_tien := v_tong_tien + v_gia_ve;
    END LOOP;

    -- Tạo đơn hàng tương ứng (quan hệ 1-1 với dat_ve)
    INSERT INTO don_hang (nguoi_dung_id, dat_ve_id, tong_tien, so_tien_giam, trang_thai, tao_luc)
    VALUES (p_nguoi_dung_id, p_dat_ve_id, v_tong_tien, 0, 'CHO_THANH_TOAN', now())
    RETURNING id INTO p_don_hang_id;

    -- Xóa bản ghi giữ ghế tạm thời của chính người dùng này sau khi đã chuyển thành vé
    DELETE FROM giu_ghe
    WHERE suat_chieu_id = p_suat_chieu_id
      AND ghe_id = ANY(v_ghe_ids)
      AND nguoi_dung_id = p_nguoi_dung_id;

EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Đặt vé thất bại: ghế trong suất chiếu id=% đã bị đặt đồng thời bởi người khác', p_suat_chieu_id
            USING ERRCODE = '23505';
    WHEN OTHERS THEN
        RAISE;
END;
$$;


-- 3. Thủ tục hủy đặt vé (chuyển trạng thái DA_HUY để giải phóng ghế)
CREATE OR REPLACE PROCEDURE sp_huy_dat_ve(
    IN p_dat_ve_id     INT,
    IN p_nguoi_dung_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner_id   INT;
    v_trang_thai trang_thai_dat_ve;
BEGIN
    SELECT nguoi_dung_id, trang_thai
    INTO v_owner_id, v_trang_thai
    FROM dat_ve
    WHERE id = p_dat_ve_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Đặt vé id=% không tồn tại', p_dat_ve_id USING ERRCODE = 'P0002';
    END IF;

    IF v_owner_id <> p_nguoi_dung_id THEN
        RAISE EXCEPTION 'Bạn không có quyền hủy đặt vé id=%', p_dat_ve_id USING ERRCODE = '42501';
    END IF;

    IF v_trang_thai = 'DA_HUY' THEN
        RAISE EXCEPTION 'Đặt vé id=% đã ở trạng thái hủy trước đó', p_dat_ve_id USING ERRCODE = 'P0001';
    END IF;

    UPDATE dat_ve
    SET trang_thai = 'DA_HUY'
    WHERE id = p_dat_ve_id;

    UPDATE ve
    SET trang_thai = 'DA_HUY'
    WHERE dat_ve_id = p_dat_ve_id
      AND trang_thai <> 'DA_HUY';

    UPDATE don_hang
    SET trang_thai = 'DA_HUY'
    WHERE dat_ve_id = p_dat_ve_id
      AND trang_thai <> 'DA_HUY';

EXCEPTION
    WHEN OTHERS THEN
        RAISE;
END;
$$;
