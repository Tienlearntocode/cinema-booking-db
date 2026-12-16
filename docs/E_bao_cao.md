# Báo cáo đồ án cơ sở dữ liệu - Mảng khuyến mãi, thành viên, đánh giá

## Phần I - Mục tiêu
Tài liệu này mô tả các thiết kế và hiện thực do Hoàng Đình Quang phụ trách: khuyến mãi, thẻ thành viên và đánh giá phim.

## Phần II - Phân tích nghiệp vụ
1. Mã khuyến mãi phải thuộc loại phần trăm hoặc số tiền cố định.
2. Mã chỉ hợp lệ trong khoảng thời gian quy định và còn lượt sử dụng.
3. Một khách hàng chỉ có một thẻ thành viên.
4. Một khách hàng chỉ đánh giá một phim một lần.
5. Điểm đánh giá nằm trong khoảng 1 đến 5.

## Phần III - Thiết kế dữ liệu
Bảng `khuyen_mai`, `the_thanh_vien` và `danh_gia` được liên kết với bảng đơn hàng, người dùng và phim theo khóa ngoại. Các ràng buộc CHECK được hiện thực trong migration.

## Phần IV - Stored function và procedure
Function `fn_tinh_giam_khuyen_mai` kiểm tra tồn tại, thời hạn, số lượng còn lại và tính số tiền giảm. Procedure `sp_cong_diem_tich_luy` chỉ cộng điểm cho đơn có trạng thái đã thanh toán và tự nâng hạng thẻ.

## Phần V - API
Các endpoint quản lý mã, kiểm tra giảm giá, đánh giá phim, xem thẻ thành viên và cộng điểm đã được triển khai bằng NestJS và Prisma.

## Phần VI - Truy vấn nghiệp vụ
Các truy vấn nghiệp vụ được lưu riêng theo từng mảng trong `database/queries/`; truy vấn của mảng khuyến mãi, thành viên và đánh giá nằm trong `database/queries/E_queries.sql`.

## Phần VII - Kiểm thử
Kiểm thử tập trung vào ràng buộc 1-5, tính hợp lệ mã, mã hết hạn, mã hết lượt, giới hạn đánh giá và nâng hạng thẻ.

## Phần VIII - Kết luận
Mảng E đã kết nối đầy đủ ở tầng cơ sở dữ liệu, stored logic và API. Mọi thao tác SQL đều tham số hóa thông qua Prisma hoặc hàm SQL có tham số.
