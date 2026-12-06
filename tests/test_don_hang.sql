-- ==========================================
-- TEST CHO PHAN D: don_hang, thanh_toan, combo, don_hang_combo
-- Kiem tra rang buoc CHECK, UNIQUE, FK
-- ==========================================

-- 1. THU CHEN DU LIEU HOP LE (chay tung doan de kiem tra)
-- INSERT INTO combo (...) VALUES (...);
-- INSERT INTO don_hang (...) VALUES (...);
-- INSERT INTO don_hang_combo (...) VALUES (...);
-- INSERT INTO thanh_toan (...) VALUES (...);

-- 2. TEST VI PHAM RANG BUOC CHECK (ky vong bao loi check constraint)
-- Vi du: so luong hoac tong tien <= 0 / am
-- INSERT INTO combo (..., gia) VALUES (..., -10000);
-- INSERT INTO don_hang_combo (..., so_luong) VALUES (..., 0);

-- 3. TEST VI PHAM RANG BUOC UNIQUE (ky vong bao loi unique constraint)
-- Vi du: chen lap lai gia tri duy nhat (ma don, ma giao dich...)
-- INSERT INTO don_hang (..., ma_don) VALUES (..., 'DH001');
-- INSERT INTO don_hang (..., ma_don) VALUES (..., 'DH001');

-- 4. TEST VI PHAM RANG BUOC FK (ky vong bao loi foreign key constraint)
-- Vi du: don_hang_combo tro toi combo_id hoac don_hang_id khong ton tai
-- INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong) VALUES (999999, 999999, 1);
-- INSERT INTO thanh_toan (don_hang_id, so_tien) VALUES (999999, 50000);