# Từ điển dữ liệu - Đồ án đặt vé xem phim

Người tổng hợp: Hoàng Đình Quang

| Bảng | Cột | Kiểu dữ liệu | Bắt buộc | Khóa/Ràng buộc | Ý nghĩa |
|---|---|---|---|---|---|
| vai_tro | id | serial/int | Có | PK | Mã vai trò |
| vai_tro | ten | varchar(50) | Có | UQ | Tên vai trò |
| vai_tro | mo_ta | text | Không |  | Mô tả vai trò |
| nguoi_dung | id | serial/int | Có | PK | Mã người dùng |
| nguoi_dung | vai_tro_id | int | Có | FK vai_tro(id) | Vai trò người dùng |
| nguoi_dung | ho_ten | varchar(100) | Có |  | Họ tên |
| nguoi_dung | email | varchar(150) | Có | UQ | Email đăng nhập |
| nguoi_dung | so_dien_thoai | varchar(20) | Không |  | Số điện thoại |
| nguoi_dung | mat_khau_hash | varchar(255) | Có |  | Mật khẩu đã băm |
| nguoi_dung | tao_luc | timestamptz | Có | Default now() | Thời điểm tạo |
| the_loai | id | serial/int | Có | PK | Mã thể loại |
| the_loai | ten | varchar(100) | Có | UQ | Tên thể loại |
| the_loai | parent_id | int | Không | FK the_loai(id), ON DELETE SET NULL | Thể loại cha |
| phim | id | serial/int | Có | PK | Mã phim |
| phim | ten_phim | varchar(200) | Có |  | Tên phim |
| phim | mo_ta | text | Không |  | Mô tả nội dung |
| phim | thoi_luong | int | Có | CK > 0 | Thời lượng phút |
| phim | ngay_khoi_chieu | date | Không |  | Ngày khởi chiếu |
| phim | gioi_han_tuoi | int | Có | Default 0 | Độ tuổi tối thiểu |
| phim_the_loai | phim_id | int | Có | PK ghép, FK phim(id), CASCADE | Phim |
| phim_the_loai | the_loai_id | int | Có | PK ghép, FK the_loai(id), CASCADE | Thể loại |
| rap | id | serial/int | Có | PK | Mã rạp |
| rap | ten_rap | varchar(150) | Có |  | Tên rạp |
| rap | dia_chi | varchar(255) | Có |  | Địa chỉ |
| rap | thanh_pho | varchar(100) | Có |  | Thành phố |
| rap | so_dien_thoai | varchar(20) | Không |  | Số điện thoại rạp |
| phong_chieu | id | serial/int | Có | PK | Mã phòng chiếu |
| phong_chieu | rap_id | int | Có | FK rap(id) | Rạp sở hữu |
| phong_chieu | ten_phong | varchar(50) | Có | UQ(rap_id, ten_phong) | Tên phòng |
| phong_chieu | loai_phong | varchar(20) | Có | Default 2D | Định dạng chiếu |
| ghe | id | serial/int | Có | PK | Mã ghế |
| ghe | phong_id | int | Có | FK phong_chieu(id), CASCADE | Phòng chứa ghế |
| ghe | hang | char(1) | Có | UQ(phong_id, hang, so) | Hàng ghế |
| ghe | so | int | Có | UQ(phong_id, hang, so) | Số ghế |
| ghe | loai_ghe | varchar(20) | Có | Default THUONG | Loại ghế |
| ghe | bao_tri | boolean | Có | Default false | Ghế đang bảo trì |
| suat_chieu | id | serial/int | Có | PK | Mã suất chiếu |
| suat_chieu | phim_id | int | Có | FK phim(id) | Phim chiếu |
| suat_chieu | phong_id | int | Có | FK phong_chieu(id) | Phòng chiếu |
| suat_chieu | gio_bat_dau | timestamptz | Có | CK ket thuc > bat dau | Giờ bắt đầu |
| suat_chieu | gio_ket_thuc | timestamptz | Có | CK ket thuc > bat dau | Giờ kết thúc |
| suat_chieu | gia_ve | numeric(12,0) | Có |  | Giá vé gốc |
| dat_ve | id | serial/int | Có | PK | Mã lần đặt vé |
| dat_ve | nguoi_dung_id | int | Có | FK nguoi_dung(id) | Khách đặt |
| dat_ve | suat_chieu_id | int | Có | FK suat_chieu(id) | Suất được đặt |
| dat_ve | trang_thai | enum | Có | CHO_THANH_TOAN, DA_XAC_NHAN, DA_HUY, HET_HAN | Trạng thái |
| dat_ve | tao_luc | timestamptz | Có | Default now() | Thời điểm đặt |
| dat_ve | het_han_luc | timestamptz | Không |  | Hạn thanh toán |
| ve | id | serial/int | Có | PK | Mã vé |
| ve | dat_ve_id | int | Có | FK dat_ve(id), CASCADE | Lần đặt vé |
| ve | suat_chieu_id | int | Có | FK suat_chieu(id), UQ(suat_chieu_id,ghe_id) | Suất chiếu của vé |
| ve | ghe_id | int | Có | FK ghe(id), UQ(suat_chieu_id,ghe_id) | Ghế được bán |
| ve | gia | numeric(12,0) | Có |  | Giá vé lưu tại thời điểm mua |
| ve | trang_thai | enum | Có | DA_DAT, DA_XUAT, DA_HUY | Trạng thái vé |
| giu_ghe | id | serial/int | Có | PK | Mã lượt giữ ghế |
| giu_ghe | suat_chieu_id | int | Có | FK, UQ(suat_chieu_id,ghe_id) | Suất chiếu |
| giu_ghe | ghe_id | int | Có | FK, UQ(suat_chieu_id,ghe_id) | Ghế giữ |
| giu_ghe | nguoi_dung_id | int | Có | FK nguoi_dung(id) | Người giữ |
| giu_ghe | tao_luc | timestamptz | Có | Default now() | Thời điểm giữ |
| giu_ghe | het_han_luc | timestamptz | Có |  | Hạn giữ |
| don_hang | id | serial/int | Có | PK | Mã đơn hàng |
| don_hang | nguoi_dung_id | int | Có | FK nguoi_dung(id) | Khách mua |
| don_hang | dat_ve_id | int | Có | FK dat_ve(id), UQ | Lần đặt tương ứng |
| don_hang | khuyen_mai_id | int | Không | FK khuyen_mai(id) | Mã giảm được áp dụng |
| don_hang | tong_tien | numeric(12,0) | Có | Default 0 | Tổng tiền trước giảm |
| don_hang | so_tien_giam | numeric(12,0) | Có | Default 0 | Số tiền giảm |
| don_hang | trang_thai | enum | Có | CHO_THANH_TOAN, DA_THANH_TOAN, DA_HUY | Trạng thái đơn |
| don_hang | tao_luc | timestamptz | Có | Default now() | Thời điểm tạo |
| thanh_toan | id | serial/int | Có | PK | Mã thanh toán |
| thanh_toan | don_hang_id | int | Có | FK don_hang(id) | Đơn thanh toán |
| thanh_toan | so_tien | numeric(12,0) | Có | CK > 0 | Số tiền thanh toán |
| thanh_toan | phuong_thuc | enum | Có | TIEN_MAT, THE, CHUYEN_KHOAN, VI_DIEN_TU | Phương thức |
| thanh_toan | trang_thai | enum | Có | THANH_CONG, THAT_BAI, HOAN_TIEN | Trạng thái |
| thanh_toan | thanh_toan_luc | timestamptz | Có | Default now() | Thời điểm thanh toán |
| combo | id | serial/int | Có | PK | Mã combo |
| combo | ten | varchar(100) | Có |  | Tên combo |
| combo | mo_ta | text | Không |  | Mô tả |
| combo | gia | numeric(12,0) | Có |  | Giá bán |
| combo | ton_kho | int | Có | CK >= 0 | Tồn kho |
| combo | dang_ban | boolean | Có | Default true | Còn bán |
| don_hang_combo | don_hang_id | int | Có | PK ghép, FK don_hang, CASCADE | Đơn hàng |
| don_hang_combo | combo_id | int | Có | PK ghép, FK combo | Combo |
| don_hang_combo | so_luong | int | Có | CK > 0 | Số lượng |
| don_hang_combo | don_gia | numeric(12,0) | Có |  | Giá tại thời điểm mua |
| khuyen_mai | id | serial/int | Có | PK | Mã khuyến mãi |
| khuyen_mai | ma | varchar(30) | Có | UQ | Chuỗi mã |
| khuyen_mai | mo_ta | text | Không |  | Mô tả |
| khuyen_mai | loai | enum | Có | PHAN_TRAM, SO_TIEN | Cách tính giảm |
| khuyen_mai | gia_tri | numeric(12,2) | Có |  | Giá trị giảm |
| khuyen_mai | so_luong_con_lai | int | Có | CK >= 0 | Số lượt còn lại |
| khuyen_mai | ngay_bat_dau | date | Có | CK ket thuc >= bat dau | Ngày bắt đầu |
| khuyen_mai | ngay_ket_thuc | date | Có | CK ket thuc >= bat dau | Ngày kết thúc |
| the_thanh_vien | id | serial/int | Có | PK | Mã thẻ |
| the_thanh_vien | nguoi_dung_id | int | Có | UQ, FK nguoi_dung, CASCADE | Chủ thẻ |
| the_thanh_vien | hang | enum | Có | DONG, BAC, VANG, KIM_CUONG | Hạng thẻ |
| the_thanh_vien | diem_tich_luy | int | Có | CK >= 0 | Điểm tích lũy |
| the_thanh_vien | ngay_cap | timestamptz | Có | Default now() | Ngày cấp thẻ |
| danh_gia | id | serial/int | Có | PK | Mã đánh giá |
| danh_gia | nguoi_dung_id | int | Có | FK nguoi_dung, CASCADE | Người đánh giá |
| danh_gia | phim_id | int | Có | FK phim, CASCADE | Phim được đánh giá |
| danh_gia | diem_so | int | Có | CK 1-5, UQ(nguoi_dung_id,phim_id) | Điểm đánh giá |
| danh_gia | noi_dung | text | Không |  | Nội dung đánh giá |
| danh_gia | tao_luc | timestamptz | Có | Default now() | Thời điểm đánh giá |
| nhat_ky_kiem_toan | id | bigint | Có | PK | Mã nhật ký |
| nhat_ky_kiem_toan | bang_ten | varchar(100) | Có |  | Bảng tác động |
| nhat_ky_kiem_toan | ban_ghi_id | varchar(50) | Không |  | Mã bản ghi |
| nhat_ky_kiem_toan | hanh_dong | varchar(10) | Có | INSERT/UPDATE/DELETE | Hành động |
| nhat_ky_kiem_toan | du_lieu_cu | jsonb | Không |  | Dữ liệu cũ |
| nhat_ky_kiem_toan | du_lieu_moi | jsonb | Không |  | Dữ liệu mới |
| nhat_ky_kiem_toan | nguoi_thuc_hien | varchar(100) | Không |  | Người thực hiện |
| nhat_ky_kiem_toan | thoi_gian | timestamptz | Có | Default now() | Thời điểm ghi |
