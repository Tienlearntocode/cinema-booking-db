-- CreateEnum
CREATE TYPE "trang_thai_dat_ve" AS ENUM ('CHO_THANH_TOAN', 'DA_XAC_NHAN', 'DA_HUY', 'HET_HAN');

-- CreateEnum
CREATE TYPE "trang_thai_ve" AS ENUM ('DA_DAT', 'DA_XUAT', 'DA_HUY');

-- CreateEnum
CREATE TYPE "trang_thai_don_hang" AS ENUM ('CHO_THANH_TOAN', 'DA_THANH_TOAN', 'DA_HUY');

-- CreateEnum
CREATE TYPE "trang_thai_thanh_toan" AS ENUM ('THANH_CONG', 'THAT_BAI', 'HOAN_TIEN');

-- CreateEnum
CREATE TYPE "phuong_thuc_thanh_toan" AS ENUM ('TIEN_MAT', 'THE', 'CHUYEN_KHOAN', 'VI_DIEN_TU');

-- CreateEnum
CREATE TYPE "loai_khuyen_mai" AS ENUM ('PHAN_TRAM', 'SO_TIEN');

-- CreateEnum
CREATE TYPE "hang_the" AS ENUM ('DONG', 'BAC', 'VANG', 'KIM_CUONG');

-- CreateTable
CREATE TABLE "vai_tro" (
    "id" SERIAL NOT NULL,
    "ten" VARCHAR(50) NOT NULL,
    "mo_ta" TEXT,

    CONSTRAINT "vai_tro_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "nguoi_dung" (
    "id" SERIAL NOT NULL,
    "vai_tro_id" INTEGER NOT NULL,
    "ho_ten" VARCHAR(100) NOT NULL,
    "email" VARCHAR(150) NOT NULL,
    "so_dien_thoai" VARCHAR(20),
    "mat_khau_hash" VARCHAR(255) NOT NULL,
    "tao_luc" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "nguoi_dung_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "nhat_ky_kiem_toan" (
    "id" BIGSERIAL NOT NULL,
    "bang_ten" VARCHAR(100) NOT NULL,
    "ban_ghi_id" VARCHAR(50),
    "hanh_dong" VARCHAR(10) NOT NULL,
    "du_lieu_cu" JSONB,
    "du_lieu_moi" JSONB,
    "nguoi_thuc_hien" VARCHAR(100),
    "thoi_gian" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "nhat_ky_kiem_toan_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "phim" (
    "id" SERIAL NOT NULL,
    "ten_phim" VARCHAR(200) NOT NULL,
    "mo_ta" TEXT,
    "thoi_luong" INTEGER NOT NULL,
    "ngay_khoi_chieu" DATE,
    "gioi_han_tuoi" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "phim_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "the_loai" (
    "id" SERIAL NOT NULL,
    "ten" VARCHAR(100) NOT NULL,
    "parent_id" INTEGER,

    CONSTRAINT "the_loai_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "phim_the_loai" (
    "phim_id" INTEGER NOT NULL,
    "the_loai_id" INTEGER NOT NULL,

    CONSTRAINT "phim_the_loai_pkey" PRIMARY KEY ("phim_id","the_loai_id")
);

-- CreateTable
CREATE TABLE "rap" (
    "id" SERIAL NOT NULL,
    "ten_rap" VARCHAR(150) NOT NULL,
    "dia_chi" VARCHAR(255) NOT NULL,
    "thanh_pho" VARCHAR(100) NOT NULL,
    "so_dien_thoai" VARCHAR(20),

    CONSTRAINT "rap_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "phong_chieu" (
    "id" SERIAL NOT NULL,
    "rap_id" INTEGER NOT NULL,
    "ten_phong" VARCHAR(50) NOT NULL,
    "loai_phong" VARCHAR(20) NOT NULL DEFAULT '2D',

    CONSTRAINT "phong_chieu_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ghe" (
    "id" SERIAL NOT NULL,
    "phong_id" INTEGER NOT NULL,
    "hang" CHAR(1) NOT NULL,
    "so" INTEGER NOT NULL,
    "loai_ghe" VARCHAR(20) NOT NULL DEFAULT 'THUONG',
    "bao_tri" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "ghe_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "suat_chieu" (
    "id" SERIAL NOT NULL,
    "phim_id" INTEGER NOT NULL,
    "phong_id" INTEGER NOT NULL,
    "gio_bat_dau" TIMESTAMPTZ(6) NOT NULL,
    "gio_ket_thuc" TIMESTAMPTZ(6) NOT NULL,
    "gia_ve" DECIMAL(12,0) NOT NULL,

    CONSTRAINT "suat_chieu_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "dat_ve" (
    "id" SERIAL NOT NULL,
    "nguoi_dung_id" INTEGER NOT NULL,
    "suat_chieu_id" INTEGER NOT NULL,
    "trang_thai" "trang_thai_dat_ve" NOT NULL DEFAULT 'CHO_THANH_TOAN',
    "tao_luc" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "het_han_luc" TIMESTAMPTZ(6),

    CONSTRAINT "dat_ve_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ve" (
    "id" SERIAL NOT NULL,
    "dat_ve_id" INTEGER NOT NULL,
    "suat_chieu_id" INTEGER NOT NULL,
    "ghe_id" INTEGER NOT NULL,
    "gia" DECIMAL(12,0) NOT NULL,
    "trang_thai" "trang_thai_ve" NOT NULL DEFAULT 'DA_DAT',

    CONSTRAINT "ve_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "giu_ghe" (
    "id" SERIAL NOT NULL,
    "suat_chieu_id" INTEGER NOT NULL,
    "ghe_id" INTEGER NOT NULL,
    "nguoi_dung_id" INTEGER NOT NULL,
    "tao_luc" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "het_han_luc" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "giu_ghe_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "don_hang" (
    "id" SERIAL NOT NULL,
    "nguoi_dung_id" INTEGER NOT NULL,
    "dat_ve_id" INTEGER NOT NULL,
    "khuyen_mai_id" INTEGER,
    "tong_tien" DECIMAL(12,0) NOT NULL DEFAULT 0,
    "so_tien_giam" DECIMAL(12,0) NOT NULL DEFAULT 0,
    "trang_thai" "trang_thai_don_hang" NOT NULL DEFAULT 'CHO_THANH_TOAN',
    "tao_luc" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "don_hang_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "thanh_toan" (
    "id" SERIAL NOT NULL,
    "don_hang_id" INTEGER NOT NULL,
    "so_tien" DECIMAL(12,0) NOT NULL,
    "phuong_thuc" "phuong_thuc_thanh_toan" NOT NULL,
    "trang_thai" "trang_thai_thanh_toan" NOT NULL,
    "thanh_toan_luc" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "thanh_toan_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "combo" (
    "id" SERIAL NOT NULL,
    "ten" VARCHAR(100) NOT NULL,
    "mo_ta" TEXT,
    "gia" DECIMAL(12,0) NOT NULL,
    "ton_kho" INTEGER NOT NULL DEFAULT 0,
    "dang_ban" BOOLEAN NOT NULL DEFAULT true,

    CONSTRAINT "combo_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "don_hang_combo" (
    "don_hang_id" INTEGER NOT NULL,
    "combo_id" INTEGER NOT NULL,
    "so_luong" INTEGER NOT NULL,
    "don_gia" DECIMAL(12,0) NOT NULL,

    CONSTRAINT "don_hang_combo_pkey" PRIMARY KEY ("don_hang_id","combo_id")
);

-- CreateTable
CREATE TABLE "khuyen_mai" (
    "id" SERIAL NOT NULL,
    "ma" VARCHAR(30) NOT NULL,
    "mo_ta" TEXT,
    "loai" "loai_khuyen_mai" NOT NULL,
    "gia_tri" DECIMAL(12,2) NOT NULL,
    "so_luong_con_lai" INTEGER NOT NULL,
    "ngay_bat_dau" DATE NOT NULL,
    "ngay_ket_thuc" DATE NOT NULL,

    CONSTRAINT "khuyen_mai_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "the_thanh_vien" (
    "id" SERIAL NOT NULL,
    "nguoi_dung_id" INTEGER NOT NULL,
    "hang" "hang_the" NOT NULL DEFAULT 'DONG',
    "diem_tich_luy" INTEGER NOT NULL DEFAULT 0,
    "ngay_cap" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "the_thanh_vien_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "danh_gia" (
    "id" SERIAL NOT NULL,
    "nguoi_dung_id" INTEGER NOT NULL,
    "phim_id" INTEGER NOT NULL,
    "diem_so" INTEGER NOT NULL,
    "noi_dung" TEXT,
    "tao_luc" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "danh_gia_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "vai_tro_ten_key" ON "vai_tro"("ten");

-- CreateIndex
CREATE UNIQUE INDEX "nguoi_dung_email_key" ON "nguoi_dung"("email");

-- CreateIndex
CREATE INDEX "nhat_ky_kiem_toan_bang_ten_thoi_gian_idx" ON "nhat_ky_kiem_toan"("bang_ten", "thoi_gian");

-- CreateIndex
CREATE UNIQUE INDEX "the_loai_ten_key" ON "the_loai"("ten");

-- CreateIndex
CREATE UNIQUE INDEX "phong_chieu_rap_id_ten_phong_key" ON "phong_chieu"("rap_id", "ten_phong");

-- CreateIndex
CREATE UNIQUE INDEX "ghe_phong_id_hang_so_key" ON "ghe"("phong_id", "hang", "so");

-- CreateIndex
CREATE INDEX "suat_chieu_phim_id_gio_bat_dau_idx" ON "suat_chieu"("phim_id", "gio_bat_dau");

-- CreateIndex
CREATE INDEX "suat_chieu_phong_id_gio_bat_dau_idx" ON "suat_chieu"("phong_id", "gio_bat_dau");

-- CreateIndex
CREATE INDEX "dat_ve_nguoi_dung_id_idx" ON "dat_ve"("nguoi_dung_id");

-- CreateIndex
CREATE UNIQUE INDEX "ve_suat_chieu_id_ghe_id_key" ON "ve"("suat_chieu_id", "ghe_id");

-- CreateIndex
CREATE INDEX "giu_ghe_het_han_luc_idx" ON "giu_ghe"("het_han_luc");

-- CreateIndex
CREATE UNIQUE INDEX "giu_ghe_suat_chieu_id_ghe_id_key" ON "giu_ghe"("suat_chieu_id", "ghe_id");

-- CreateIndex
CREATE UNIQUE INDEX "don_hang_dat_ve_id_key" ON "don_hang"("dat_ve_id");

-- CreateIndex
CREATE INDEX "don_hang_nguoi_dung_id_idx" ON "don_hang"("nguoi_dung_id");

-- CreateIndex
CREATE INDEX "thanh_toan_don_hang_id_idx" ON "thanh_toan"("don_hang_id");

-- CreateIndex
CREATE UNIQUE INDEX "khuyen_mai_ma_key" ON "khuyen_mai"("ma");

-- CreateIndex
CREATE UNIQUE INDEX "the_thanh_vien_nguoi_dung_id_key" ON "the_thanh_vien"("nguoi_dung_id");

-- CreateIndex
CREATE UNIQUE INDEX "danh_gia_nguoi_dung_id_phim_id_key" ON "danh_gia"("nguoi_dung_id", "phim_id");

-- AddForeignKey
ALTER TABLE "nguoi_dung" ADD CONSTRAINT "nguoi_dung_vai_tro_id_fkey" FOREIGN KEY ("vai_tro_id") REFERENCES "vai_tro"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "the_loai" ADD CONSTRAINT "the_loai_parent_id_fkey" FOREIGN KEY ("parent_id") REFERENCES "the_loai"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phim_the_loai" ADD CONSTRAINT "phim_the_loai_phim_id_fkey" FOREIGN KEY ("phim_id") REFERENCES "phim"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phim_the_loai" ADD CONSTRAINT "phim_the_loai_the_loai_id_fkey" FOREIGN KEY ("the_loai_id") REFERENCES "the_loai"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "phong_chieu" ADD CONSTRAINT "phong_chieu_rap_id_fkey" FOREIGN KEY ("rap_id") REFERENCES "rap"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ghe" ADD CONSTRAINT "ghe_phong_id_fkey" FOREIGN KEY ("phong_id") REFERENCES "phong_chieu"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "suat_chieu" ADD CONSTRAINT "suat_chieu_phim_id_fkey" FOREIGN KEY ("phim_id") REFERENCES "phim"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "suat_chieu" ADD CONSTRAINT "suat_chieu_phong_id_fkey" FOREIGN KEY ("phong_id") REFERENCES "phong_chieu"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dat_ve" ADD CONSTRAINT "dat_ve_nguoi_dung_id_fkey" FOREIGN KEY ("nguoi_dung_id") REFERENCES "nguoi_dung"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dat_ve" ADD CONSTRAINT "dat_ve_suat_chieu_id_fkey" FOREIGN KEY ("suat_chieu_id") REFERENCES "suat_chieu"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ve" ADD CONSTRAINT "ve_dat_ve_id_fkey" FOREIGN KEY ("dat_ve_id") REFERENCES "dat_ve"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ve" ADD CONSTRAINT "ve_suat_chieu_id_fkey" FOREIGN KEY ("suat_chieu_id") REFERENCES "suat_chieu"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ve" ADD CONSTRAINT "ve_ghe_id_fkey" FOREIGN KEY ("ghe_id") REFERENCES "ghe"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "giu_ghe" ADD CONSTRAINT "giu_ghe_suat_chieu_id_fkey" FOREIGN KEY ("suat_chieu_id") REFERENCES "suat_chieu"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "giu_ghe" ADD CONSTRAINT "giu_ghe_ghe_id_fkey" FOREIGN KEY ("ghe_id") REFERENCES "ghe"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "giu_ghe" ADD CONSTRAINT "giu_ghe_nguoi_dung_id_fkey" FOREIGN KEY ("nguoi_dung_id") REFERENCES "nguoi_dung"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "don_hang" ADD CONSTRAINT "don_hang_nguoi_dung_id_fkey" FOREIGN KEY ("nguoi_dung_id") REFERENCES "nguoi_dung"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "don_hang" ADD CONSTRAINT "don_hang_dat_ve_id_fkey" FOREIGN KEY ("dat_ve_id") REFERENCES "dat_ve"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "don_hang" ADD CONSTRAINT "don_hang_khuyen_mai_id_fkey" FOREIGN KEY ("khuyen_mai_id") REFERENCES "khuyen_mai"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "thanh_toan" ADD CONSTRAINT "thanh_toan_don_hang_id_fkey" FOREIGN KEY ("don_hang_id") REFERENCES "don_hang"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "don_hang_combo" ADD CONSTRAINT "don_hang_combo_don_hang_id_fkey" FOREIGN KEY ("don_hang_id") REFERENCES "don_hang"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "don_hang_combo" ADD CONSTRAINT "don_hang_combo_combo_id_fkey" FOREIGN KEY ("combo_id") REFERENCES "combo"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "the_thanh_vien" ADD CONSTRAINT "the_thanh_vien_nguoi_dung_id_fkey" FOREIGN KEY ("nguoi_dung_id") REFERENCES "nguoi_dung"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "danh_gia" ADD CONSTRAINT "danh_gia_nguoi_dung_id_fkey" FOREIGN KEY ("nguoi_dung_id") REFERENCES "nguoi_dung"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "danh_gia" ADD CONSTRAINT "danh_gia_phim_id_fkey" FOREIGN KEY ("phim_id") REFERENCES "phim"("id") ON DELETE CASCADE ON UPDATE CASCADE;
