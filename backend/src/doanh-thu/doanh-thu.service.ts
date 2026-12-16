import { Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';

export interface DoanhThuTheoRapRow {
  rap_id: number;
  ten_rap: string;
  thanh_pho: string;
  so_don_hang: number;
  so_ve_ban: number;
  doanh_thu_ve: number;
  doanh_thu_combo: number;
  tong_giam_gia: number;
  tong_doanh_thu: number;
}

export interface DoanhThuTheoPhimRow {
  phim_id: number;
  ten_phim: string;
  ngay_khoi_chieu: Date | null;
  so_suat_chieu: number;
  so_don_hang: number;
  so_ve_ban: number;
  doanh_thu_ve: number;
  doanh_thu_combo: number;
  tong_giam_gia: number;
  tong_doanh_thu: number;
  thu_hang_doanh_thu: number;
  ty_trong_phan_tram: number;
}

export interface DoanhThuTheoThangRow {
  nam: number;
  thang: number;
  ky_bao_cao: string;
  so_don_hang: number;
  so_ve_ban: number;
  doanh_thu_ve: number;
  doanh_thu_combo: number;
  tong_giam_gia: number;
  tong_doanh_thu: number;
}

export interface DoanhThuLuyKeRow {
  ngay: Date;
  so_don_hang: number;
  doanh_thu_ngay: number;
  doanh_thu_luy_ke: number;
}

@Injectable()
export class DoanhThuService {
  constructor(private readonly prisma: PrismaService) {}

  async getByCinema(): Promise<DoanhThuTheoRapRow[]> {
    const rows = await this.prisma.$queryRaw<
      Array<{
        rap_id: number;
        ten_rap: string;
        thanh_pho: string;
        so_don_hang: number;
        so_ve_ban: number;
        doanh_thu_ve: unknown;
        doanh_thu_combo: unknown;
        tong_giam_gia: unknown;
        tong_doanh_thu: unknown;
      }>
    >`SELECT * FROM vw_doanh_thu_theo_rap`;

    return rows.map((row) => ({
      rap_id: Number(row.rap_id),
      ten_rap: row.ten_rap,
      thanh_pho: row.thanh_pho,
      so_don_hang: Number(row.so_don_hang),
      so_ve_ban: Number(row.so_ve_ban),
      doanh_thu_ve: Number(row.doanh_thu_ve),
      doanh_thu_combo: Number(row.doanh_thu_combo),
      tong_giam_gia: Number(row.tong_giam_gia),
      tong_doanh_thu: Number(row.tong_doanh_thu),
    }));
  }

  async getByMovie(): Promise<DoanhThuTheoPhimRow[]> {
    const rows = await this.prisma.$queryRaw<
      Array<{
        phim_id: number;
        ten_phim: string;
        ngay_khoi_chieu: Date | null;
        so_suat_chieu: number;
        so_don_hang: number;
        so_ve_ban: number;
        doanh_thu_ve: unknown;
        doanh_thu_combo: unknown;
        tong_giam_gia: unknown;
        tong_doanh_thu: unknown;
        thu_hang_doanh_thu: number;
        ty_trong_phan_tram: unknown;
      }>
    >`
      SELECT
        phim_id,
        ten_phim,
        ngay_khoi_chieu,
        so_suat_chieu,
        so_don_hang,
        so_ve_ban,
        doanh_thu_ve,
        doanh_thu_combo,
        tong_giam_gia,
        tong_doanh_thu,
        RANK() OVER (ORDER BY tong_doanh_thu DESC)::INTEGER AS thu_hang_doanh_thu,
        COALESCE(
          ROUND(tong_doanh_thu * 100.0 / NULLIF(SUM(tong_doanh_thu) OVER (), 0), 2),
          0
        )::FLOAT AS ty_trong_phan_tram
      FROM vw_doanh_thu_theo_phim
      ORDER BY thu_hang_doanh_thu ASC, phim_id ASC
    `;

    return rows.map((row) => ({
      phim_id: Number(row.phim_id),
      ten_phim: row.ten_phim,
      ngay_khoi_chieu: row.ngay_khoi_chieu,
      so_suat_chieu: Number(row.so_suat_chieu),
      so_don_hang: Number(row.so_don_hang),
      so_ve_ban: Number(row.so_ve_ban),
      doanh_thu_ve: Number(row.doanh_thu_ve),
      doanh_thu_combo: Number(row.doanh_thu_combo),
      tong_giam_gia: Number(row.tong_giam_gia),
      tong_doanh_thu: Number(row.tong_doanh_thu),
      thu_hang_doanh_thu: Number(row.thu_hang_doanh_thu),
      ty_trong_phan_tram: Number(row.ty_trong_phan_tram),
    }));
  }

  async getByMonth(): Promise<DoanhThuTheoThangRow[]> {
    const rows = await this.prisma.$queryRaw<
      Array<{
        nam: number;
        thang: number;
        ky_bao_cao: string;
        so_don_hang: number;
        so_ve_ban: number;
        doanh_thu_ve: unknown;
        doanh_thu_combo: unknown;
        tong_giam_gia: unknown;
        tong_doanh_thu: unknown;
      }>
    >`SELECT * FROM vw_doanh_thu_theo_thang`;

    return rows.map((row) => ({
      nam: Number(row.nam),
      thang: Number(row.thang),
      ky_bao_cao: row.ky_bao_cao,
      so_don_hang: Number(row.so_don_hang),
      so_ve_ban: Number(row.so_ve_ban),
      doanh_thu_ve: Number(row.doanh_thu_ve),
      doanh_thu_combo: Number(row.doanh_thu_combo),
      tong_giam_gia: Number(row.tong_giam_gia),
      tong_doanh_thu: Number(row.tong_doanh_thu),
    }));
  }

  async getCumulativeDaily(
    tuNgay?: string,
    denNgay?: string,
  ): Promise<DoanhThuLuyKeRow[]> {
    const conditions: Prisma.Sql[] = [
      Prisma.sql`dh.trang_thai = 'DA_THANH_TOAN'`,
    ];

    if (tuNgay) {
      conditions.push(
        Prisma.sql`(dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE >= ${tuNgay}::DATE`,
      );
    }
    if (denNgay) {
      conditions.push(
        Prisma.sql`(dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE <= ${denNgay}::DATE`,
      );
    }

    const whereClause = Prisma.join(conditions, ' AND ');

    const rows = await this.prisma.$queryRaw<
      Array<{
        ngay: Date;
        so_don_hang: number;
        doanh_thu_ngay: unknown;
        doanh_thu_luy_ke: unknown;
      }>
    >`
      WITH doanh_thu_ngay AS (
        SELECT
          (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE AS ngay,
          COUNT(dh.id)::INTEGER AS so_don_hang,
          SUM(dh.tong_tien)::NUMERIC(14, 0) AS doanh_thu_ngay
        FROM don_hang dh
        WHERE ${whereClause}
        GROUP BY (dh.tao_luc AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE
      )
      SELECT
        ngay,
        so_don_hang,
        doanh_thu_ngay,
        SUM(doanh_thu_ngay) OVER (
          ORDER BY ngay ASC
          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )::NUMERIC(14, 0) AS doanh_thu_luy_ke
      FROM doanh_thu_ngay
      ORDER BY ngay ASC
    `;

    return rows.map((row) => ({
      ngay: row.ngay,
      so_don_hang: Number(row.so_don_hang),
      doanh_thu_ngay: Number(row.doanh_thu_ngay),
      doanh_thu_luy_ke: Number(row.doanh_thu_luy_ke),
    }));
  }

  async getPaymentMethodStats() {
    const rows = await this.prisma.$queryRaw<
      Array<{
        phuong_thuc: string;
        tong_giao_dich: number;
        so_thanh_cong: number;
        so_that_bai: number;
        so_hoan_tien: number;
        tong_tien_thanh_cong: unknown;
        ty_le_thanh_cong_phan_tram: unknown;
      }>
    >`
      SELECT
        tt.phuong_thuc::TEXT AS phuong_thuc,
        COUNT(tt.id)::INTEGER AS tong_giao_dich,
        COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'THANH_CONG')::INTEGER AS so_thanh_cong,
        COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'THAT_BAI')::INTEGER AS so_that_bai,
        COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'HOAN_TIEN')::INTEGER AS so_hoan_tien,
        COALESCE(SUM(tt.so_tien) FILTER (WHERE tt.trang_thai = 'THANH_CONG'), 0)::NUMERIC(14, 0) AS tong_tien_thanh_cong,
        COALESCE(
          ROUND(COUNT(tt.id) FILTER (WHERE tt.trang_thai = 'THANH_CONG') * 100.0 / NULLIF(COUNT(tt.id), 0), 2),
          0
        )::FLOAT AS ty_le_thanh_cong_phan_tram
      FROM thanh_toan tt
      GROUP BY tt.phuong_thuc
      ORDER BY tong_tien_thanh_cong DESC
    `;

    return rows.map((row) => ({
      phuong_thuc: row.phuong_thuc,
      tong_giao_dich: Number(row.tong_giao_dich),
      so_thanh_cong: Number(row.so_thanh_cong),
      so_that_bai: Number(row.so_that_bai),
      so_hoan_tien: Number(row.so_hoan_tien),
      tong_tien_thanh_cong: Number(row.tong_tien_thanh_cong),
      ty_le_thanh_cong_phan_tram: Number(row.ty_le_thanh_cong_phan_tram),
    }));
  }
}
