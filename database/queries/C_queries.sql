-- =============================================================================
-- Tac gia   : C - Bui Xuan Sang
-- Muc dich  : Cac truy van nghiep vu & kiem toan thuoc mang Nguoi dung, Vai tro,
--             Bao mat va Kiem toan (de E tong hop vao database/queries.sql).
-- Vi du goi :
--   psql -U role_admin -d cinema_booking -f database/queries/C_queries.sql
-- =============================================================================

-- [C-Q1] Cau hoi nghiep vu: Thong ke so luong tai khoan nguoi dung theo tung vai tro hien co trong he thong?
SELECT
  vt.id AS vai_tro_id,
  vt.ten AS ten_vai_tro,
  vt.mo_ta,
  COUNT(nd.id) AS so_luong_nguoi_dung
FROM vai_tro vt
LEFT JOIN nguoi_dung nd ON nd.vai_tro_id = vt.id
GROUP BY vt.id, vt.ten, vt.mo_ta
ORDER BY so_luong_nguoi_dung DESC, vt.id ASC;

-- [C-Q2] Cau hoi nghiep vu: Tra cuu danh sach khach hang an toan (an mat khau va che SDT) kem hang the thanh vien?
SELECT
  v.id,
  v.ho_ten,
  v.email,
  v.so_dien_thoai_che,
  v.vai_tro,
  COALESCE(ttv.hang::TEXT, 'CHUA_CAP') AS hang_the,
  COALESCE(ttv.diem_tich_luy, 0) AS diem_tich_luy,
  v.tao_luc
FROM v_nguoi_dung_an_toan v
LEFT JOIN the_thanh_vien ttv ON ttv.nguoi_dung_id = v.id
WHERE v.vai_tro = 'khach_hang'
ORDER BY v.tao_luc DESC
LIMIT 50;

-- [C-Q3] Cau hoi nghiep vu: Liet ke lich su thay doi hoac xoa ve va suat chieu trong 7 ngay gan nhat (trich xuat JSONB)?
SELECT
  nk.id,
  nk.bang_ten,
  nk.ban_ghi_id,
  nk.hanh_dong,
  nk.nguoi_thuc_hien,
  nk.du_lieu_cu ->> 'trang_thai' AS trang_thai_cu,
  nk.du_lieu_moi ->> 'trang_thai' AS trang_thai_moi,
  nk.du_lieu_cu ->> 'gia_ve' AS gia_ve_cu,
  nk.du_lieu_moi ->> 'gia_ve' AS gia_ve_moi,
  nk.thoi_gian
FROM nhat_ky_kiem_toan nk
WHERE nk.bang_ten IN ('ve', 'suat_chieu')
  AND nk.thoi_gian >= NOW() - INTERVAL '7 days'
ORDER BY nk.thoi_gian DESC;

-- [C-Q4] Cau hoi nghiep vu: Thong ke tan suat thao tac kiem toan (INSERT/UPDATE/DELETE) theo bang va nguoi thuc hien?
SELECT
  bang_ten,
  hanh_dong,
  COALESCE(nguoi_thuc_hien, 'SYSTEM') AS nguoi_thuc_hien,
  COUNT(*) AS so_lan_thao_tac,
  MAX(thoi_gian) AS lan_gan_nhat
FROM nhat_ky_kiem_toan
GROUP BY bang_ten, hanh_dong, COALESCE(nguoi_thuc_hien, 'SYSTEM')
ORDER BY so_lan_thao_tac DESC, lan_gan_nhat DESC;

-- [C-Q5] Cau hoi nghiep vu: Phat hien cac su kien xoa du lieu (DELETE) tren he thong de phuc vu truy vet su co?
SELECT
  id,
  bang_ten,
  ban_ghi_id,
  nguoi_thuc_hien,
  du_lieu_cu,
  thoi_gian
FROM nhat_ky_kiem_toan
WHERE hanh_dong = 'DELETE'
ORDER BY thoi_gian DESC
LIMIT 100;

-- [C-Q6] Cau hoi nghiep vu: Kiem tra ma tran phan quyen thuc te cua cac role CSDL (role_admin, role_app, role_nhan_vien, role_khach_hang)?
SELECT
  grantee AS role_name,
  table_name,
  STRING_AGG(privilege_type, ', ' ORDER BY privilege_type) AS quyen_duoc_cap
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND grantee IN ('role_admin', 'role_app', 'role_nhan_vien', 'role_khach_hang')
GROUP BY grantee, table_name
ORDER BY grantee, table_name;
