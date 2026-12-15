-- ============================================================================
-- Tác giả: A - Phong Ngọc Tiến
-- Mục đích: Ràng buộc toàn vẹn và chỉ mục cho mảng đặt vé (dat_ve, ve, giu_ghe)
-- Quy ước: Chạy lại nhiều lần không lỗi (idempotent).
-- Lưu ý: Phần partial unique index trên bảng `ve` xử lý vấn đề bán lại ghế đã
--         hủy (theo ghi chú ở docs/ERD.md mục 3).
-- ============================================================================

-- 1. Thay thế UNIQUE(suat_chieu_id, ghe_id) cứng bằng Partial Unique Index trên `ve`
--    để vẫn lưu lịch sử vé đã hủy (trang_thai = 'DA_HUY') mà vẫn cho phép đặt lại ghế.
DROP INDEX IF EXISTS "ve_suat_chieu_id_ghe_id_key";
ALTER TABLE ve DROP CONSTRAINT IF EXISTS ve_suat_chieu_id_ghe_id_key;

CREATE UNIQUE INDEX IF NOT EXISTS uq_ve_ghe_active
    ON ve (suat_chieu_id, ghe_id)
    WHERE trang_thai <> 'DA_HUY';

-- 2. Đảm bảo ràng buộc duy nhất trên `giu_ghe` (mỗi ghế trong 1 suất chỉ 1 người giữ)
CREATE UNIQUE INDEX IF NOT EXISTS uq_giu_ghe_suat_ghe
    ON giu_ghe (suat_chieu_id, ghe_id);

-- 3. Covering index phục vụ truy vấn sơ đồ ghế / kiểm tra ghế trống nhanh (Index-Only Scan)
CREATE INDEX IF NOT EXISTS idx_ve_suat_chieu_covering
    ON ve (suat_chieu_id)
    INCLUDE (ghe_id, trang_thai)
    WHERE trang_thai <> 'DA_HUY';

-- 4. Các ràng buộc CHECK cho bảng của mảng A
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'ck_ve_gia'
    ) THEN
        ALTER TABLE ve
            ADD CONSTRAINT ck_ve_gia CHECK (gia >= 0);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'ck_dat_ve_het_han'
    ) THEN
        ALTER TABLE dat_ve
            ADD CONSTRAINT ck_dat_ve_het_han CHECK (het_han_luc IS NULL OR het_han_luc > tao_luc);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'ck_giu_ghe_het_han'
    ) THEN
        ALTER TABLE giu_ghe
            ADD CONSTRAINT ck_giu_ghe_het_han CHECK (het_han_luc > tao_luc);
    END IF;
END $$;
