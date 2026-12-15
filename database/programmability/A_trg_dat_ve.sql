-- ============================================================================
-- Tác giả: A - Phong Ngọc Tiến
-- Mục đích: Trigger kiểm tra quy tắc nghiệp vụ đặt vé & giữ ghế mà CHECK
--           không diễn đạt được (trạng thái suất chiếu, bảo trì ghế, nhất quán
--           phi chuẩn hóa ve.suat_chieu_id = dat_ve.suat_chieu_id).
-- Quy ước: Chạy lại nhiều lần không lỗi (idempotent).
-- ============================================================================

-- 1. Trigger trên bảng `dat_ve`: Chặn đặt vé khi suất chiếu đã bắt đầu
CREATE OR REPLACE FUNCTION fn_kiem_tra_dat_ve()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_gio_bat_dau TIMESTAMPTZ;
BEGIN
    -- Chỉ kiểm tra khi tạo mới hoặc cập nhật sang trạng thái đang giữ/xác nhận
    IF NEW.trang_thai IN ('CHO_THANH_TOAN', 'DA_XAC_NHAN') THEN
        SELECT gio_bat_dau
        INTO v_gio_bat_dau
        FROM suat_chieu
        WHERE id = NEW.suat_chieu_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Suất chiếu id=% không tồn tại', NEW.suat_chieu_id
                USING ERRCODE = 'P0002';
        END IF;

        IF v_gio_bat_dau <= now() THEN
            RAISE EXCEPTION 'Không thể đặt vé vì suất chiếu id=% đã bắt đầu hoặc kết thúc (gio_bat_dau=%)',
                NEW.suat_chieu_id, v_gio_bat_dau
                USING ERRCODE = 'P0001';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_dat_ve_kiem_tra ON dat_ve;
CREATE TRIGGER trg_dat_ve_kiem_tra
    BEFORE INSERT OR UPDATE OF suat_chieu_id, trang_thai
    ON dat_ve
    FOR EACH ROW
    EXECUTE FUNCTION fn_kiem_tra_dat_ve();


-- 2. Trigger trên bảng `ve`:
--    - Chặn đặt vé nếu suất chiếu đã bắt đầu
--    - Chặn đặt vé nếu ghế đang bảo trì (bao_tri = true)
--    - Chặn đặt ghế không thuộc phòng của suất chiếu
--    - Giữ nhất quán phi chuẩn hóa: ve.suat_chieu_id phải khớp dat_ve.suat_chieu_id
CREATE OR REPLACE FUNCTION fn_kiem_tra_ve_hop_le()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_dat_ve_suat_id INT;
    v_phong_suat     INT;
    v_gio_bat_dau    TIMESTAMPTZ;
    v_phong_ghe      INT;
    v_bao_tri        BOOLEAN;
BEGIN
    -- Bỏ qua kiểm tra thời gian/bảo trì nếu vé đang chuyển sang DA_HUY
    IF NEW.trang_thai = 'DA_HUY' AND TG_OP = 'UPDATE' THEN
        RETURN NEW;
    END IF;

    -- Kiểm tra nhất quán phi chuẩn hóa với dat_ve
    SELECT suat_chieu_id
    INTO v_dat_ve_suat_id
    FROM dat_ve
    WHERE id = NEW.dat_ve_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Đơn đặt vé id=% không tồn tại', NEW.dat_ve_id
            USING ERRCODE = 'P0002';
    END IF;

    IF NEW.suat_chieu_id <> v_dat_ve_suat_id THEN
        RAISE EXCEPTION 'Không nhất quán: ve.suat_chieu_id (%) khác dat_ve.suat_chieu_id (%)',
            NEW.suat_chieu_id, v_dat_ve_suat_id
            USING ERRCODE = 'P0001';
    END IF;

    -- Kiểm tra suất chiếu
    SELECT phong_id, gio_bat_dau
    INTO v_phong_suat, v_gio_bat_dau
    FROM suat_chieu
    WHERE id = NEW.suat_chieu_id;

    IF v_gio_bat_dau <= now() THEN
        RAISE EXCEPTION 'Không thể tạo/sửa vé: suất chiếu id=% đã bắt đầu', NEW.suat_chieu_id
            USING ERRCODE = 'P0001';
    END IF;

    -- Kiểm tra ghế
    SELECT phong_id, bao_tri
    INTO v_phong_ghe, v_bao_tri
    FROM ghe
    WHERE id = NEW.ghe_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ghế id=% không tồn tại', NEW.ghe_id
            USING ERRCODE = 'P0002';
    END IF;

    IF v_bao_tri THEN
        RAISE EXCEPTION 'Ghế id=% đang bảo trì, không thể đặt vé', NEW.ghe_id
            USING ERRCODE = 'P0001';
    END IF;

    IF v_phong_ghe <> v_phong_suat THEN
        RAISE EXCEPTION 'Ghế id=% (phòng %) không thuộc phòng chiếu (%) của suất chiếu id=%',
            NEW.ghe_id, v_phong_ghe, v_phong_suat, NEW.suat_chieu_id
            USING ERRCODE = 'P0001';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_ve_kiem_tra ON ve;
CREATE TRIGGER trg_ve_kiem_tra
    BEFORE INSERT OR UPDATE OF dat_ve_id, suat_chieu_id, ghe_id, trang_thai
    ON ve
    FOR EACH ROW
    EXECUTE FUNCTION fn_kiem_tra_ve_hop_le();


-- 3. Trigger trên bảng `giu_ghe`: Chặn giữ ghế khi suất đã bắt đầu hoặc ghế bảo trì
CREATE OR REPLACE FUNCTION fn_kiem_tra_giu_ghe_hop_le()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_phong_suat  INT;
    v_gio_bat_dau TIMESTAMPTZ;
    v_phong_ghe   INT;
    v_bao_tri     BOOLEAN;
BEGIN
    SELECT phong_id, gio_bat_dau
    INTO v_phong_suat, v_gio_bat_dau
    FROM suat_chieu
    WHERE id = NEW.suat_chieu_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Suất chiếu id=% không tồn tại', NEW.suat_chieu_id
            USING ERRCODE = 'P0002';
    END IF;

    IF v_gio_bat_dau <= now() THEN
        RAISE EXCEPTION 'Không thể giữ ghế: suất chiếu id=% đã bắt đầu', NEW.suat_chieu_id
            USING ERRCODE = 'P0001';
    END IF;

    SELECT phong_id, bao_tri
    INTO v_phong_ghe, v_bao_tri
    FROM ghe
    WHERE id = NEW.ghe_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ghế id=% không tồn tại', NEW.ghe_id
            USING ERRCODE = 'P0002';
    END IF;

    IF v_bao_tri THEN
        RAISE EXCEPTION 'Ghế id=% đang bảo trì, không thể giữ ghế', NEW.ghe_id
            USING ERRCODE = 'P0001';
    END IF;

    IF v_phong_ghe <> v_phong_suat THEN
        RAISE EXCEPTION 'Ghế id=% không thuộc phòng chiếu của suất chiếu id=%', NEW.ghe_id, NEW.suat_chieu_id
            USING ERRCODE = 'P0001';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_giu_ghe_kiem_tra ON giu_ghe;
CREATE TRIGGER trg_giu_ghe_kiem_tra
    BEFORE INSERT OR UPDATE OF suat_chieu_id, ghe_id
    ON giu_ghe
    FOR EACH ROW
    EXECUTE FUNCTION fn_kiem_tra_giu_ghe_hop_le();
