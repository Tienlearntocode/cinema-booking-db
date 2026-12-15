# Hướng dẫn cài đặt và chạy test tải k6 (Thành viên A - DT03)

## 1. Cài đặt k6 trên Windows

Chọn **1 trong 2 cách**:

- **Cách 1 (khuyên dùng — Winget):**
  ```powershell
  winget install GrafanaLabs.k6
  k6 version
  ```
- **Cách 2 (không cần cài lên Windows — dùng Docker):**
  ```powershell
  docker run --rm -i grafana/k6 version
  ```

---

## 2. Chuẩn bị CSDL trước khi test

1. Khởi động Docker Desktop, bật PostgreSQL và backend:
   ```powershell
   docker compose up -d --build
   ```
2. Đảm bảo các file SQL của thành viên A đã được nạp vào database `cinema_booking`:
   - `database/programmability/A_constraints_indexes.sql`
   - `database/programmability/A_trg_dat_ve.sql`
   - `database/programmability/A_sp_dat_ve.sql`
3. Đảm bảo đã có dữ liệu mẫu hợp lệ (`nguoi_dung`, `suat_chieu` sắp chiếu, `ghe` không bảo trì).

---

## 3. Chạy kịch bản chứng minh lỗi & khắc phục (100 request đồng thời)

### Bước A — Tái hiện lỗi trước khi khóa (`POST /dat-ve/unsafe`)
```powershell
k6 run -e MODE=unsafe -e BASE_URL=http://localhost:3000 -e SUAT_CHIEU_ID=1 -e GHE_ID=1 tests/A_dat_cung_ghe.k6.js
```
**Quan sát:** Nhiều request cùng vượt qua bước kiểm tra `findFirst` ở ứng dụng dẫn đến `booking_server_error_5xx > 0` (lỗi `P2002` + để lại bản ghi `dat_ve` mồ côi) hoặc đặt trùng nếu chưa có `UNIQUE` ở DB.

### Bước B — Kiểm chứng sau khi khóa (`POST /dat-ve` gọi `sp_dat_ve`)
Chọn một `GHE_ID` còn trống (ví dụ `GHE_ID=2`):
```powershell
k6 run -e MODE=safe -e BASE_URL=http://localhost:3000 -e SUAT_CHIEU_ID=1 -e GHE_ID=2 tests/A_dat_cung_ghe.k6.js
```
**Kết quả kỳ vọng (tất cả threshold PASS):**
- `booking_success_201`: `count = 1`
- `booking_conflict_409`: `count = 99`
- `booking_server_error_5xx`: `count = 0`

Kiểm tra lại trực tiếp trong PostgreSQL:
```sql
SELECT COUNT(*) FROM ve WHERE suat_chieu_id = 1 AND ghe_id = 2 AND trang_thai <> 'DA_HUY';
-- Kết quả bắt buộc = 1
```
