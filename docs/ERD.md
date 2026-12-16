# ERD chính thức: DT03 Đặt vé xem phim

> Bản chính thức do B (Trần Đăng Long) chỉnh lại từ bản phác ban đầu và ghép
> thành ERD chính thức, đối chiếu với `backend/prisma/schema.prisma`.
> Gồm **20 bảng** (đề yêu cầu >= 12 bảng, ERD >= 10 thực thể).
> Tên field giữ dạng snake_case trùng tên cột trong DB để cả nhóm viết SQL thuần cho dễ.
> CHECK, partial index, EXCLUDE, trigger: viết bằng SQL migration (mục 3).

## 1. Sơ đồ quan hệ

```mermaid
erDiagram
    vai_tro ||--o{ nguoi_dung : "có"
    nguoi_dung ||--o| the_thanh_vien : "1-1"
    nguoi_dung ||--o{ dat_ve : "đặt"
    nguoi_dung ||--o{ giu_ghe : "giữ"
    nguoi_dung ||--o{ don_hang : "mua"
    nguoi_dung ||--o{ danh_gia : "viết"

    phim ||--o{ phim_the_loai : "thuộc"
    the_loai ||--o{ phim_the_loai : "gồm"
    the_loai ||--o{ the_loai : "cha - con (đệ quy)"
    phim ||--o{ suat_chieu : "chiếu"
    phim ||--o{ danh_gia : "được"

    rap ||--o{ phong_chieu : "có"
    phong_chieu ||--o{ ghe : "gồm (thực thể yếu)"
    phong_chieu ||--o{ suat_chieu : "tổ chức"

    suat_chieu ||--o{ dat_ve : "có"
    suat_chieu ||--o{ ve : "có"
    suat_chieu ||--o{ giu_ghe : "có"
    ghe ||--o{ ve : "được bán"
    ghe ||--o{ giu_ghe : "được giữ"
    dat_ve ||--o{ ve : "gồm"
    dat_ve ||--|| don_hang : "thanh toán bởi (1-1)"

    don_hang ||--o{ thanh_toan : "có"
    don_hang ||--o{ don_hang_combo : "gồm"
    combo ||--o{ don_hang_combo : "bán trong"
    khuyen_mai ||--o{ don_hang : "áp dụng"
```

Bảng `nhat_ky_kiem_toan` đứng độc lập, không có khóa ngoại: nó ghi lại
thay đổi của mọi bảng qua trigger ở M3, nên cố ý không ràng buộc khóa
ngoại để xóa bản ghi gốc vẫn còn vết kiểm toán.

Các loại quan hệ đề yêu cầu:
- **1-1**: `nguoi_dung` - `the_thanh_vien`; `dat_ve` - `don_hang`.
- **1-n**: `rap` - `phong_chieu`, `phim` - `suat_chieu`, `dat_ve` - `ve`, ...
- **n-n**: `phim` - `the_loai` (qua `phim_the_loai`); `don_hang` - `combo` (qua `don_hang_combo`).
- **Thực thể yếu**: `ghe` phụ thuộc `phong_chieu` (khóa tự nhiên `phong_id + hang + so`).
- **Quan hệ đệ quy**: `the_loai.parent_id` trỏ về `the_loai.id`.

Ngoài 20 bảng còn có 7 enum PostgreSQL: `trang_thai_dat_ve`,
`trang_thai_ve`, `trang_thai_don_hang`, `trang_thai_thanh_toan`,
`phuong_thuc_thanh_toan`, `loai_khuyen_mai`, `hang_the`. Enum giúp trạng
thái chỉ nhận giá trị hợp lệ ở tầng database, thay vì chuỗi tự do.

## 2. Danh sách bảng và cột

Ký hiệu: **PK** khóa chính, **FK** khóa ngoại, **UQ** duy nhất, **NN** not null.

### A (Phong Ngọc Tiến): Đặt vé và ghế

**dat_ve** (một lần đặt, gồm nhiều vé)

| Cột | Kiểu | Ghi chú |
|---|---|---|
| id | serial | PK |
| nguoi_dung_id | int | FK `nguoi_dung`, NN |
| suat_chieu_id | int | FK `suat_chieu`, NN |
| trang_thai | enum | `CHO_THANH_TOAN`, `DA_XAC_NHAN`, `DA_HUY`, `HET_HAN` |
| tao_luc | timestamptz | mặc định `now()` |
| het_han_luc | timestamptz | hạn giữ chỗ chờ thanh toán |

**ve**

| Cột | Kiểu | Ghi chú |
|---|---|---|
| id | serial | PK |
| dat_ve_id | int | FK `dat_ve` |
| suat_chieu_id | int | FK `suat_chieu` (lặp lại có chủ ý, xem mục 4) |
| ghe_id | int | FK `ghe` |
| gia | numeric(12,0) | giá tại thời điểm mua |
| trang_thai | enum | `DA_DAT`, `DA_XUAT`, `DA_HUY` |
| | | **UQ(suat_chieu_id, ghe_id)** chặn trùng ghế |

**giu_ghe** (giữ ghế tạm thời)

| Cột | Kiểu | Ghi chú |
|---|---|---|
| id | serial | PK |
| suat_chieu_id, ghe_id | int | FK; **UQ(suat_chieu_id, ghe_id)** |
| nguoi_dung_id | int | FK người đang giữ |
| tao_luc, het_han_luc | timestamptz | hết hạn thì giải phóng |

### B (Trần Đăng Long): Phim, rạp, phòng, suất chiếu

| Bảng | Cột chính | Khóa, ràng buộc |
|---|---|---|
| **phim** | id, ten_phim, mo_ta, thoi_luong, ngay_khoi_chieu, gioi_han_tuoi | CHECK `thoi_luong > 0` |
| **the_loai** | id, ten, parent_id | FK tự tham chiếu, UQ(ten) |
| **phim_the_loai** | phim_id, the_loai_id | PK ghép |
| **rap** | id, ten_rap, dia_chi, thanh_pho, so_dien_thoai | |
| **phong_chieu** | id, rap_id, ten_phong, loai_phong | UQ(rap_id, ten_phong) |
| **ghe** | id, phong_id, hang, so, loai_ghe, bao_tri | UQ(phong_id, hang, so) |
| **suat_chieu** | id, phim_id, phong_id, gio_bat_dau, gio_ket_thuc, gia_ve | CHECK `gio_ket_thuc > gio_bat_dau`; index(phim_id, gio_bat_dau), index(phong_id, gio_bat_dau) |

### C (Bùi Xuân Sang): Người dùng, bảo mật, kiểm toán

| Bảng | Cột chính | Khóa, ràng buộc |
|---|---|---|
| **vai_tro** | id, ten, mo_ta | UQ(ten) |
| **nguoi_dung** | id, vai_tro_id, ho_ten, email, so_dien_thoai, mat_khau_hash, tao_luc | UQ(email) |
| **nhat_ky_kiem_toan** | id, bang_ten, ban_ghi_id, hanh_dong, du_lieu_cu (jsonb), du_lieu_moi (jsonb), nguoi_thuc_hien, thoi_gian | ghi bởi trigger; index(bang_ten, thoi_gian) |

### D (Đoàn Nguyên Đức): Đơn hàng, thanh toán, combo

| Bảng | Cột chính | Khóa, ràng buộc |
|---|---|---|
| **don_hang** | id, nguoi_dung_id, dat_ve_id, khuyen_mai_id, tong_tien, so_tien_giam, trang_thai, tao_luc | UQ(dat_ve_id) tạo quan hệ 1-1; khuyen_mai_id có thể null |
| **thanh_toan** | id, don_hang_id, so_tien, phuong_thuc, trang_thai, thanh_toan_luc | CHECK `so_tien > 0` |
| **combo** | id, ten, mo_ta, gia, ton_kho, dang_ban | CHECK `ton_kho >= 0` (dùng demo lost update) |
| **don_hang_combo** | don_hang_id, combo_id, so_luong, don_gia | PK ghép; CHECK `so_luong > 0` |

### E (Hoàng Đình Quang): Khuyến mãi, thành viên, đánh giá

| Bảng | Cột chính | Khóa, ràng buộc |
|---|---|---|
| **khuyen_mai** | id, ma, mo_ta, loai, gia_tri, so_luong_con_lai, ngay_bat_dau, ngay_ket_thuc | UQ(ma); CHECK `so_luong_con_lai >= 0`, `ngay_ket_thuc >= ngay_bat_dau` |
| **the_thanh_vien** | id, nguoi_dung_id, hang, diem_tich_luy, ngay_cap | UQ(nguoi_dung_id); CHECK `diem_tich_luy >= 0` |
| **danh_gia** | id, nguoi_dung_id, phim_id, diem_so, noi_dung, tao_luc | UQ(nguoi_dung_id, phim_id); CHECK `diem_so BETWEEN 1 AND 5` |

## 3. Ràng buộc Prisma không tạo được (viết bằng SQL migration)

Dùng `npx prisma migrate dev --create-only` rồi thêm vào file SQL được sinh ra:

```sql
ALTER TABLE phim ADD CONSTRAINT ck_phim_thoi_luong CHECK (thoi_luong > 0);
ALTER TABLE suat_chieu ADD CONSTRAINT ck_suat_chieu_gio CHECK (gio_ket_thuc > gio_bat_dau);
ALTER TABLE thanh_toan ADD CONSTRAINT ck_thanh_toan_so_tien CHECK (so_tien > 0);
ALTER TABLE combo ADD CONSTRAINT ck_combo_ton_kho CHECK (ton_kho >= 0);
ALTER TABLE don_hang_combo ADD CONSTRAINT ck_dhc_so_luong CHECK (so_luong > 0);
ALTER TABLE khuyen_mai ADD CONSTRAINT ck_km_so_luong CHECK (so_luong_con_lai >= 0);
ALTER TABLE khuyen_mai ADD CONSTRAINT ck_km_ngay CHECK (ngay_ket_thuc >= ngay_bat_dau);
ALTER TABLE the_thanh_vien ADD CONSTRAINT ck_ttv_diem CHECK (diem_tich_luy >= 0);
ALTER TABLE danh_gia ADD CONSTRAINT ck_dg_diem CHECK (diem_so BETWEEN 1 AND 5);

-- Chống trùng lịch chiếu trong cùng phòng (tùy chọn, nâng cao)
CREATE EXTENSION IF NOT EXISTS btree_gist;
ALTER TABLE suat_chieu ADD CONSTRAINT ex_suat_chieu_khong_trung
  EXCLUDE USING gist (phong_id WITH =, tstzrange(gio_bat_dau, gio_ket_thuc) WITH &&);
```

Việc **A (Phong Ngọc Tiến)** cần quyết: khi vé bị hủy thì `UNIQUE(suat_chieu_id, ghe_id)` chặn bán lại ghế đó. Hai cách xử lý:
1. Khi hủy vé thì xóa bản ghi `ve` (và ghi lịch sử vào `nhat_ky_kiem_toan`).
2. Thay UNIQUE bằng **partial unique index**: `CREATE UNIQUE INDEX uq_ve_ghe ON ve (suat_chieu_id, ghe_id) WHERE trang_thai <> 'DA_HUY';` (viết bằng SQL, không khai báo được trong Prisma).

## 4. Điểm cần ghi vào báo cáo

- **Phi chuẩn hóa có chủ ý**: `ve.suat_chieu_id` lặp lại `dat_ve.suat_chieu_id` để đặt được `UNIQUE(suat_chieu_id, ghe_id)` trên chính bảng `ve`. Giữ nhất quán bằng trigger hoặc ràng buộc kiểm tra trong `sp_dat_ve`.
- `ve.gia` và `don_hang_combo.don_gia` lưu giá tại thời điểm mua, vì giá gốc có thể đổi về sau.
- `ghe` là thực thể yếu: khóa tự nhiên gồm `phong_id`, `hang`, `so`.
- Chứng minh phụ thuộc hàm 3NF cho >= 3 bảng: xem mục 5 (`phim`, `phong_chieu`, `ghe`, bổ sung `suat_chieu`, `don_hang_combo`).
- Quy tắc nghiệp vụ gợi ý để đánh mã BR: BR01 không đặt ghế đã có vé; BR02 không đặt khi suất đã bắt đầu; BR03 không đặt ghế đang bảo trì; BR04 giữ ghế hết hạn thì tự giải phóng; BR05 mỗi khách đánh giá một phim một lần; BR06 mã khuyến mãi còn hạn và còn số lượng; BR07 không trùng lịch chiếu trong cùng phòng; BR08 tồn kho combo không âm; BR09 mỗi khách chỉ có một thẻ thành viên; BR10 mỗi đặt vé có tối đa một đơn hàng.

## 5. Chứng minh chuẩn 3NF

Nhắc lại: 1NF = mỗi ô một giá trị, không chứa danh sách; 2NF = cột không
khóa phụ thuộc toàn bộ khóa chính, không phụ thuộc một phần khóa;
3NF = cột không khóa chỉ phụ thuộc khóa chính, không phụ thuộc bắc cầu
qua cột không khóa khác.

### 5.1 Bảng `phim` — khóa chính `id`
- 1NF: thể loại không lưu thành chuỗi "Hoạt hình, Trinh thám" trong `phim`
  mà tách sang `phim_the_loai`.
- 2NF: khóa chính một cột nên không có phụ thuộc một phần khóa.
- 3NF: `ten_phim, mo_ta, thoi_luong, ngay_khoi_chieu, gioi_han_tuoi` đều
  mô tả chính bộ phim, phụ thuộc trực tiếp `id`, không cột nào suy ra từ
  cột khác. Ví dụ đổi `ten_phim` không làm sai `thoi_luong`.

### 5.2 Bảng `phong_chieu` — khóa chính `id`, khóa ứng viên `(rap_id, ten_phong)`
- 1NF: danh sách ghế không lưu trong phòng mà tách sang `ghe`.
- 2NF: `loai_phong` phụ thuộc cả phòng cụ thể, không phụ thuộc riêng
  `rap_id` (cùng rạp có phòng 2D và 3D) cũng không phụ thuộc riêng
  `ten_phong` (rạp nào cũng có "Phong 1" nhưng loại phòng khác nhau).
- 3NF: tên/địa chỉ rạp không lặp trong `phong_chieu`, chỉ giữ `rap_id`.
  Nếu lưu `ten_rap` tại đây, nó phụ thuộc `rap_id` chứ không phụ thuộc
  `id` phòng — phụ thuộc bắc cầu, đổi tên rạp phải sửa nhiều dòng.

### 5.3 Bảng `ghe` — khóa chính `id`, khóa ứng viên `(phong_id, hang, so)`
- 1NF: vị trí tách thành `hang` Char(1) và `so` Int thay vì chuỗi "A1",
  lọc/sắp xếp theo hàng hoặc số đều làm được.
- 2NF: `loai_ghe`, `bao_tri` phụ thuộc đúng chiếc ghế cụ thể: cùng phòng,
  cùng hàng A vẫn có ghế thường/VIP, ghế tốt/ghế bảo trì, nên chúng phụ
  thuộc toàn bộ định danh ghế, không phụ thuộc một phần.
- 3NF: tên phòng, loại phòng không lặp trong `ghe`, chỉ giữ `phong_id`;
  thông tin phòng tra qua khóa ngoại, không có phụ thuộc bắc cầu.

### 5.4 Bổ sung: `suat_chieu` và `don_hang_combo`
- `suat_chieu` (khóa `id`): `gio_bat_dau, gio_ket_thuc, gia_ve` mô tả chính
  suất chiếu đó. Tên phim, tên phòng không lặp trong bảng, chỉ giữ
  `phim_id`, `phong_id`, nên không phụ thuộc bắc cầu. Hai index
  `(phim_id, gio_bat_dau)` và `(phong_id, gio_bat_dau)` phục vụ tra lịch
  chiếu, phần đo EXPLAIN ANALYZE thuộc M3.
- `don_hang_combo` (khóa ghép `don_hang_id + combo_id`): `so_luong` và
  `don_gia` phụ thuộc toàn bộ cặp khóa — cùng một combo trong hai đơn khác
  nhau có số lượng và đơn giá khác nhau, cùng một đơn với hai combo cũng
  khác nhau — nên đạt 2NF; không cột nào phụ thuộc bắc cầu, đạt 3NF.
  Bảng nối `phim_the_loai` chỉ gồm hai cột khóa nên đạt 3NF hiển nhiên,
  khóa ghép đồng thời chống nối trùng cặp phim — thể loại.

## 6. Trạng thái M2 và phần còn lại

Đã có: schema 20 bảng, migration `init` tạo bảng thật trong PostgreSQL,
API GET/POST cho 7 bảng cụm B (phim, rap, phong_chieu, ghe, suat_chieu,
the_loai, phim_the_loai) đã chạy và push nhánh `db/B-schema-phim-rap`.

Còn lại của M2: script seed dữ liệu tiếng Việt hướng tới ≥10.000 vé /
≥100.000 dòng để đo hiệu năng, tạo theo thứ tự khóa ngoại
vai_tro → nguoi_dung, rap → phong_chieu → ghe, phim/the_loai →
phim_the_loai → suat_chieu → dat_ve → ve → don_hang. Seed chỉ chạy khi
nhóm thống nhất.

Phần M3 (không thuộc M2): ≥20 query, ≥3 view, ≥3 procedure, ≥2 function,
≥2 trigger, Index + EXPLAIN ANALYZE, CTE đệ quy the_loai,
GROUP BY + HAVING thống kê.
