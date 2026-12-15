# Hướng dẫn Backup & Restore và Demo xóa nhầm rồi phục hồi

**Phụ trách:** C — Bùi Xuân Sang

## 1. Sao lưu (Backup) bằng `pg_dump`

Sử dụng định dạng nén nhị phân `--format=custom` (`.dump`) để hỗ trợ phục hồi linh hoạt bằng `pg_restore`.

- **Windows (PowerShell):**
  ```powershell
  .\database\backup\C_backup.ps1
  ```
- **Linux / macOS / Git Bash:**
  ```bash
  bash database/backup/C_backup.sh
  ```

File `.dump` được lưu trong `database/backup/` và đã được `.gitignore` loại trừ để không đẩy file nặng lên GitHub.

## 2. Phục hồi (Restore) bằng `pg_restore`

- **Windows (PowerShell):**
  ```powershell
  .\database\backup\C_restore.ps1 -BackupFile cinema_booking_backup_YYYYMMDD_HHMMSS.dump
  ```
- **Linux / macOS / Git Bash:**
  ```bash
  bash database/backup/C_restore.sh cinema_booking_backup_YYYYMMDD_HHMMSS.dump
  ```

Sau khi restore, chạy lại file phân quyền để đồng bộ `GRANT/REVOKE` cho 3 role:
```bash
psql -U cinema_owner -d cinema_booking -f database/security/C_roles_grants.sql
```

## 3. Demo xóa nhầm rồi phục hồi (bảo vệ Mốc M3)

Chạy script tự động:
```powershell
.\database\backup\C_demo_xoa_nham_phuc_hoi.ps1
```

Hoặc thực hiện thủ công từng bước trong buổi demo:

1. **Kiểm tra dữ liệu trước sự cố:**
   ```sql
   SELECT COUNT(*) FROM nguoi_dung;
   SELECT COUNT(*) FROM ve;
   ```
2. **Chụp bản backup (`pg_dump`):**
   ```powershell
   .\database\backup\C_backup.ps1
   ```
3. **Giả lập thao tác xóa nhầm dữ liệu:**
   ```sql
   DELETE FROM ve;
   -- Kiểm tra: COUNT(*) = 0, đồng thời trigger trg_ve_audit_log ghi lại các dòng DELETE vào nhat_ky_kiem_toan!
   ```
4. **Phục hồi dữ liệu (`pg_restore`):**
   ```powershell
   .\database\backup\C_restore.ps1 -BackupFile <tên_file_backup.dump> -Force
   ```
5. **Xác nhận dữ liệu đã quay lại đầy đủ:**
   ```sql
   SELECT COUNT(*) FROM ve;
   ```
