import { PrismaClient } from '@prisma/client';
import { Pool } from 'pg';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { ComboService } from '../backend/src/combo/combo.service.js';
import { DoanhThuService } from '../backend/src/doanh-thu/doanh-thu.service.js';
import { DonHangService } from '../backend/src/don-hang/don-hang.service.js';
import type { PrismaService } from '../backend/src/prisma/prisma.service.js';
import { ThanhToanService } from '../backend/src/thanh-toan/thanh-toan.service.js';
import {
  type PostgresTestContext,
  type SeedBaseResult,
  seedBaseCinemaData,
  startPostgresTestContext,
  truncateAllTables,
} from './helpers/postgres-testcontainer.js';

interface PgErrorShape {
  code?: string;
  constraint?: string;
  message?: string;
}

function asPgError(error: unknown): PgErrorShape {
  return error as PgErrorShape;
}

describe('Mảng D - Đơn hàng, Thanh toán, Doanh thu (PostgreSQL thật qua Testcontainers)', () => {
  let ctx: PostgresTestContext;
  let seed: SeedBaseResult;
  let prisma: PrismaClient;

  beforeAll(async () => {
    ctx = await startPostgresTestContext();
    prisma = new PrismaClient({
      datasources: { db: { url: ctx.connectionUri } },
    });
    await prisma.$connect();
  });

  afterAll(async () => {
    if (prisma) {
      await prisma.$disconnect();
    }
    if (ctx) {
      await ctx.stop();
    }
  });

  beforeEach(async () => {
    await truncateAllTables(ctx.pool);
    seed = await seedBaseCinemaData(ctx.pool);
  });

  // -----------------------------------------------------------------
  // NHÓM 1: CỐ TÌNH VI PHẠM RÀNG BUỘC CHECK (Cases 1 - 5)
  // -----------------------------------------------------------------

  it('01. [CHECK] Từ chối combo có giá âm (ck_combo_gia)', async () => {
    await expect(
      ctx.pool.query(
        `INSERT INTO combo (ten, gia, ton_kho) VALUES ('Combo Giá Âm', -10000, 5)`,
      ),
    ).rejects.toMatchObject({ code: '23514', constraint: 'ck_combo_gia' });
  });

  it('02. [CHECK] Từ chối combo có tồn kho âm (ck_combo_ton_kho)', async () => {
    await expect(
      ctx.pool.query(
        `INSERT INTO combo (ten, gia, ton_kho) VALUES ('Combo Âm Kho', 50000, -1)`,
      ),
    ).rejects.toMatchObject({ code: '23514', constraint: 'ck_combo_ton_kho' });
  });

  it('03. [CHECK] Từ chối don_hang_combo có so_luong <= 0 (ck_dhc_so_luong)', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );

    await expect(
      ctx.pool.query(
        `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
         VALUES ($1, $2, 0, 65000)`,
        [dh.rows[0].id, seed.combo1Id],
      ),
    ).rejects.toMatchObject({ code: '23514', constraint: 'ck_dhc_so_luong' });
  });

  it('04. [CHECK] Từ chối thanh_toan có so_tien <= 0 (ck_thanh_toan_so_tien)', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );

    await expect(
      ctx.pool.query(
        `INSERT INTO thanh_toan (don_hang_id, so_tien, phuong_thuc, trang_thai)
         VALUES ($1, 0, 'TIEN_MAT', 'THANH_CONG')`,
        [dh.rows[0].id],
      ),
    ).rejects.toMatchObject({ code: '23514', constraint: 'ck_thanh_toan_so_tien' });
  });

  it('05. [CHECK] Từ chối don_hang có so_tien_giam hoặc tong_tien âm', async () => {
    await expect(
      ctx.pool.query(
        `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id, so_tien_giam)
         VALUES ($1, $2, -5000)`,
        [seed.nguoiDungId, seed.datVeId],
      ),
    ).rejects.toMatchObject({ code: '23514', constraint: 'ck_don_hang_so_tien_giam' });
  });

  // -----------------------------------------------------------------
  // NHÓM 2: CỐ TÌNH VI PHẠM RÀNG BUỘC UNIQUE (Cases 6 - 7)
  // -----------------------------------------------------------------

  it('06. [UNIQUE] Một dat_ve_id không thể tạo 2 don_hang (quan hệ 1-1)', async () => {
    await ctx.pool.query(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2)`,
      [seed.nguoiDungId, seed.datVeId],
    );

    await expect(
      ctx.pool.query(
        `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2)`,
        [seed.nguoiDungId, seed.datVeId],
      ),
    ).rejects.toMatchObject({ code: '23505' });
  });

  it('07. [UNIQUE] Một don_hang không thể chứa 2 dòng trùng combo_id (PK ghép)', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );

    await ctx.pool.query(
      `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
       VALUES ($1, $2, 1, 65000)`,
      [dh.rows[0].id, seed.combo1Id],
    );

    await expect(
      ctx.pool.query(
        `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
         VALUES ($1, $2, 2, 65000)`,
        [dh.rows[0].id, seed.combo1Id],
      ),
    ).rejects.toMatchObject({ code: '23505' });
  });

  // -----------------------------------------------------------------
  // NHÓM 3: CỐ TÌNH VI PHẠM RÀNG BUỘC FOREIGN KEY (Cases 8 - 10)
  // -----------------------------------------------------------------

  it('08. [FK] Từ chối don_hang trỏ tới dat_ve_id không tồn tại', async () => {
    await expect(
      ctx.pool.query(
        `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, 999999)`,
        [seed.nguoiDungId],
      ),
    ).rejects.toMatchObject({ code: '23503' });
  });

  it('09. [FK] Từ chối don_hang_combo trỏ tới combo_id không tồn tại', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );

    await expect(
      ctx.pool.query(
        `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
         VALUES ($1, 999999, 1, 50000)`,
        [dh.rows[0].id],
      ),
    ).rejects.toMatchObject({ code: '23503' });
  });

  it('10. [FK] Từ chối thanh_toan trỏ tới don_hang_id không tồn tại', async () => {
    await expect(
      ctx.pool.query(
        `INSERT INTO thanh_toan (don_hang_id, so_tien, phuong_thuc, trang_thai)
         VALUES (999999, 100000, 'THE', 'THANH_CONG')`,
      ),
    ).rejects.toMatchObject({ code: '23503' });
  });

  // -----------------------------------------------------------------
  // NHÓM 4: FUNCTION TÍNH TỔNG TIỀN ĐƠN (Cases 11 - 13)
  // -----------------------------------------------------------------

  it('11. [FUNCTION] fn_tinh_tong_tien_don tính đúng vé + combo - giảm giá và bỏ qua vé DA_HUY', async () => {
    // 2 vé x 90.000 = 180.000; thêm 1 vé DA_HUY = 90.000 (không được cộng)
    await ctx.pool.query(
      `INSERT INTO ve (dat_ve_id, suat_chieu_id, ghe_id, gia, trang_thai)
       VALUES ($1, $2, $3, 90000, 'DA_HUY')`,
      [seed.datVeId, seed.suatChieu1Id, seed.gheIds[2]],
    );

    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id, khuyen_mai_id, so_tien_giam)
       VALUES ($1, $2, $3, 20000) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId, seed.khuyenMaiId],
    );
    const donHangId = dh.rows[0].id;

    // 2 x 65.000 + 1 x 110.000 = 240.000
    await ctx.pool.query(
      `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
       VALUES ($1, $2, 2, 65000), ($1, $3, 1, 110000)`,
      [donHangId, seed.combo1Id, seed.combo2Id],
    );

    // 180.000 + 240.000 - 20.000 = 400.000
    const res = await ctx.pool.query<{ tong: string }>(
      `SELECT fn_tinh_tong_tien_don($1) AS tong`,
      [donHangId],
    );
    expect(Number(res.rows[0].tong)).toBe(400000);

    const detailRes = await ctx.pool.query<{
      tien_ve: string;
      tien_combo: string;
      so_tien_giam: string;
      tong_thanh_toan: string;
    }>(`SELECT * FROM fn_chi_tiet_tien_don($1)`, [donHangId]);

    expect(Number(detailRes.rows[0].tien_ve)).toBe(180000);
    expect(Number(detailRes.rows[0].tien_combo)).toBe(240000);
    expect(Number(detailRes.rows[0].so_tien_giam)).toBe(20000);
    expect(Number(detailRes.rows[0].tong_thanh_toan)).toBe(400000);
  });

  it('12. [FUNCTION] fn_tinh_tong_tien_don không trả về số âm khi giảm giá vượt tổng tiền', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id, so_tien_giam)
       VALUES ($1, $2, 999999) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );

    const res = await ctx.pool.query<{ tong: string }>(
      `SELECT fn_tinh_tong_tien_don($1) AS tong`,
      [dh.rows[0].id],
    );
    expect(Number(res.rows[0].tong)).toBe(0);
  });

  it('13. [FUNCTION] fn_tinh_tong_tien_don báo lỗi P0002 khi don_hang không tồn tại', async () => {
    await expect(
      ctx.pool.query(`SELECT fn_tinh_tong_tien_don(999999)`),
    ).rejects.toMatchObject({ code: 'P0002' });
  });

  // -----------------------------------------------------------------
  // NHÓM 5: STORED PROCEDURE THANH TOÁN & TRANSACTION (Cases 14 - 18)
  // -----------------------------------------------------------------

  it('14. [PROCEDURE] sp_thanh_toan cập nhật don_hang, sinh thanh_toan, xuất vé, trừ tồn kho và dọn giu_ghe', async () => {
    await ctx.pool.query(
      `INSERT INTO giu_ghe (suat_chieu_id, ghe_id, nguoi_dung_id, het_han_luc)
       VALUES ($1, $2, $3, NOW() + INTERVAL '10 minutes')`,
      [seed.suatChieu1Id, seed.gheIds[0], seed.nguoiDungId],
    );

    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id, so_tien_giam)
       VALUES ($1, $2, 10000) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );
    const donHangId = dh.rows[0].id;

    await ctx.pool.query(
      `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
       VALUES ($1, $2, 2, 65000)`,
      [donHangId, seed.combo1Id],
    );

    // 180.000 + 130.000 - 10.000 = 300.000
    const callRes = await ctx.pool.query<{ p_thanh_toan_id: number }>(
      `CALL sp_thanh_toan($1, 'THE', NULL, NULL)`,
      [donHangId],
    );
    expect(callRes.rows[0].p_thanh_toan_id).toBeGreaterThan(0);

    const orderCheck = await ctx.pool.query<{ trang_thai: string; tong_tien: string }>(
      `SELECT trang_thai::TEXT, tong_tien FROM don_hang WHERE id = $1`,
      [donHangId],
    );
    expect(orderCheck.rows[0].trang_thai).toBe('DA_THANH_TOAN');
    expect(Number(orderCheck.rows[0].tong_tien)).toBe(300000);

    const paymentCheck = await ctx.pool.query<{
      so_tien: string;
      phuong_thuc: string;
      trang_thai: string;
    }>(
      `SELECT so_tien, phuong_thuc::TEXT, trang_thai::TEXT FROM thanh_toan WHERE don_hang_id = $1`,
      [donHangId],
    );
    expect(paymentCheck.rows).toHaveLength(1);
    expect(Number(paymentCheck.rows[0].so_tien)).toBe(300000);
    expect(paymentCheck.rows[0].phuong_thuc).toBe('THE');
    expect(paymentCheck.rows[0].trang_thai).toBe('THANH_CONG');

    const datVeCheck = await ctx.pool.query<{ trang_thai: string }>(
      `SELECT trang_thai::TEXT FROM dat_ve WHERE id = $1`,
      [seed.datVeId],
    );
    expect(datVeCheck.rows[0].trang_thai).toBe('DA_XAC_NHAN');

    const veCheck = await ctx.pool.query<{ trang_thai: string }>(
      `SELECT trang_thai::TEXT FROM ve WHERE dat_ve_id = $1`,
      [seed.datVeId],
    );
    expect(veCheck.rows.every((r) => r.trang_thai === 'DA_XUAT')).toBe(true);

    const comboCheck = await ctx.pool.query<{ ton_kho: number }>(
      `SELECT ton_kho FROM combo WHERE id = $1`,
      [seed.combo1Id],
    );
    expect(comboCheck.rows[0].ton_kho).toBe(8);

    const giuGheCheck = await ctx.pool.query<{ cnt: string }>(
      `SELECT COUNT(*) AS cnt FROM giu_ghe WHERE suat_chieu_id = $1 AND ghe_id = $2`,
      [seed.suatChieu1Id, seed.gheIds[0]],
    );
    expect(Number(giuGheCheck.rows[0].cnt)).toBe(0);
  });

  it('15. [PROCEDURE] Không cho phép thanh toán lại đơn hàng đã DA_THANH_TOAN hoặc DA_HUY', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );
    const donHangId = dh.rows[0].id;

    await ctx.pool.query(`CALL sp_thanh_toan($1, 'VI_DIEN_TU', NULL, NULL)`, [donHangId]);

    await expect(
      ctx.pool.query(`CALL sp_thanh_toan($1, 'THE', NULL, NULL)`, [donHangId]),
    ).rejects.toMatchObject({ code: 'P0001' });

    const countRes = await ctx.pool.query<{ cnt: string }>(
      `SELECT COUNT(*) AS cnt FROM thanh_toan WHERE don_hang_id = $1`,
      [donHangId],
    );
    expect(Number(countRes.rows[0].cnt)).toBe(1);
  });

  it('16. [PROCEDURE] Rollback toàn bộ khi tồn kho combo không đủ lúc thanh toán', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );
    const donHangId = dh.rows[0].id;

    // combo2 chỉ còn 5 trong kho, đặt 6 để gây lỗi
    await ctx.pool.query(
      `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
       VALUES ($1, $2, 6, 110000)`,
      [donHangId, seed.combo2Id],
    );

    await expect(
      ctx.pool.query(`CALL sp_thanh_toan($1, 'CHUYEN_KHOAN', NULL, NULL)`, [donHangId]),
    ).rejects.toMatchObject({ code: 'P0001' });

    const orderCheck = await ctx.pool.query<{ trang_thai: string; tong_tien: string }>(
      `SELECT trang_thai::TEXT, tong_tien FROM don_hang WHERE id = $1`,
      [donHangId],
    );
    expect(orderCheck.rows[0].trang_thai).toBe('CHO_THANH_TOAN');
    expect(Number(orderCheck.rows[0].tong_tien)).toBe(0);

    const paymentCheck = await ctx.pool.query<{ cnt: string }>(
      `SELECT COUNT(*) AS cnt FROM thanh_toan WHERE don_hang_id = $1`,
      [donHangId],
    );
    expect(Number(paymentCheck.rows[0].cnt)).toBe(0);

    const veCheck = await ctx.pool.query<{ trang_thai: string }>(
      `SELECT trang_thai::TEXT FROM ve WHERE dat_ve_id = $1`,
      [seed.datVeId],
    );
    expect(veCheck.rows.every((r) => r.trang_thai === 'DA_DAT')).toBe(true);
  });

  it('17. [PROCEDURE] Từ chối thanh toán khi p_so_tien không khớp hoặc dat_ve đã quá hạn', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );
    const donHangId = dh.rows[0].id;

    // Sai số tiền (đơn 180.000 nhưng truyền 100.000)
    await expect(
      ctx.pool.query(`CALL sp_thanh_toan($1, 'THE', 100000, NULL)`, [donHangId]),
    ).rejects.toMatchObject({ code: 'P0001' });

    // Đặt vé hết hạn
    await ctx.pool.query(
      `UPDATE dat_ve SET het_han_luc = NOW() - INTERVAL '1 minute' WHERE id = $1`,
      [seed.datVeId],
    );

    await expect(
      ctx.pool.query(`CALL sp_thanh_toan($1, 'THE', NULL, NULL)`, [donHangId]),
    ).rejects.toMatchObject({ code: 'P0001' });
  });

  it('18. [CONCURRENCY] Hai giao dịch sp_thanh_toan đồng thời vào cùng 1 đơn hàng chỉ có đúng 1 thành công', async () => {
    const dh = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id) VALUES ($1, $2) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );
    const donHangId = dh.rows[0].id;

    const poolA = new Pool({ connectionString: ctx.connectionUri });
    const poolB = new Pool({ connectionString: ctx.connectionUri });
    try {
      const results = await Promise.allSettled([
        poolA.query(`CALL sp_thanh_toan($1, 'THE', NULL, NULL)`, [donHangId]),
        poolB.query(`CALL sp_thanh_toan($1, 'VI_DIEN_TU', NULL, NULL)`, [donHangId]),
      ]);

      const succeeded = results.filter((r) => r.status === 'fulfilled');
      const failed = results.filter((r) => r.status === 'rejected');

      expect(succeeded).toHaveLength(1);
      expect(failed).toHaveLength(1);
      expect(asPgError((failed[0] as PromiseRejectedResult).reason).code).toBe('P0001');
    } finally {
      await Promise.all([poolA.end(), poolB.end()]);
    }
  });

  // -----------------------------------------------------------------
  // NHÓM 6: VIEW DOANH THU, WINDOW FUNCTION & OUTER JOIN (Cases 19 - 20)
  // -----------------------------------------------------------------

  it('19. [VIEWS] vw_doanh_thu_theo_rap / theo_phim / theo_thang không nhân bản dòng khi có nhiều vé và nhiều combo', async () => {
    // Đơn 1 ở Rạp 1, Phim 1: 2 vé (180k) + 2 combo (2*65k + 1*110k = 240k) - giảm 20k = 400k
    const dh1 = await ctx.pool.query<{ id: number }>(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id, so_tien_giam)
       VALUES ($1, $2, 20000) RETURNING id`,
      [seed.nguoiDungId, seed.datVeId],
    );
    await ctx.pool.query(
      `INSERT INTO don_hang_combo (don_hang_id, combo_id, so_luong, don_gia)
       VALUES ($1, $2, 2, 65000), ($1, $3, 1, 110000)`,
      [dh1.rows[0].id, seed.combo1Id, seed.combo2Id],
    );
    await ctx.pool.query(`CALL sp_thanh_toan($1, 'THE', NULL, NULL)`, [dh1.rows[0].id]);

    // Đơn 2 ở Rạp 2, Phim 2: 1 vé (150k), chưa thanh toán -> không được tính vào doanh thu
    const dv2 = await ctx.pool.query<{ id: number }>(
      `INSERT INTO dat_ve (nguoi_dung_id, suat_chieu_id, trang_thai)
       VALUES ($1, $2, 'CHO_THANH_TOAN') RETURNING id`,
      [seed.nguoiDungKhacId, seed.suatChieu2Id],
    );
    await ctx.pool.query(
      `INSERT INTO ve (dat_ve_id, suat_chieu_id, ghe_id, gia, trang_thai)
       VALUES ($1, $2, $3, 150000, 'DA_DAT')`,
      [dv2.rows[0].id, seed.suatChieu2Id, seed.gheIds[3]],
    );
    await ctx.pool.query(
      `INSERT INTO don_hang (nguoi_dung_id, dat_ve_id, tong_tien, trang_thai)
       VALUES ($1, $2, 150000, 'CHO_THANH_TOAN')`,
      [seed.nguoiDungKhacId, dv2.rows[0].id],
    );

    const rapView = await ctx.pool.query<{
      rap_id: number;
      so_don_hang: number;
      so_ve_ban: number;
      doanh_thu_ve: string;
      doanh_thu_combo: string;
      tong_giam_gia: string;
      tong_doanh_thu: string;
    }>(`SELECT * FROM vw_doanh_thu_theo_rap ORDER BY rap_id`);

    expect(rapView.rows[0].so_don_hang).toBe(1);
    expect(rapView.rows[0].so_ve_ban).toBe(2);
    expect(Number(rapView.rows[0].doanh_thu_ve)).toBe(180000);
    expect(Number(rapView.rows[0].doanh_thu_combo)).toBe(240000);
    expect(Number(rapView.rows[0].tong_giam_gia)).toBe(20000);
    expect(Number(rapView.rows[0].tong_doanh_thu)).toBe(400000);
    expect(Number(rapView.rows[1].tong_doanh_thu)).toBe(0);

    const phimView = await ctx.pool.query<{
      phim_id: number;
      tong_doanh_thu: string;
    }>(`SELECT phim_id, tong_doanh_thu FROM vw_doanh_thu_theo_phim ORDER BY phim_id`);
    expect(Number(phimView.rows[0].tong_doanh_thu)).toBe(400000);
    expect(Number(phimView.rows[1].tong_doanh_thu)).toBe(0);

    const thangView = await ctx.pool.query<{
      so_don_hang: number;
      tong_doanh_thu: string;
    }>(`SELECT so_don_hang, tong_doanh_thu FROM vw_doanh_thu_theo_thang`);
    expect(thangView.rows).toHaveLength(1);
    expect(thangView.rows[0].so_don_hang).toBe(1);
    expect(Number(thangView.rows[0].tong_doanh_thu)).toBe(400000);
  });

  it('20. [WINDOW + OUTER JOIN + NESTJS] Kiểm tra RANK(), doanh thu lũy kế, OUTER JOIN combo chưa bán và NestJS services', async () => {
    const comboService = new ComboService(prisma as unknown as PrismaService);
    const donHangService = new DonHangService(prisma as unknown as PrismaService);
    const thanhToanService = new ThanhToanService(prisma as unknown as PrismaService);
    const doanhThuService = new DoanhThuService(prisma as unknown as PrismaService);

    // Tạo đơn 1 qua DonHangService (mua combo1), thanh toán qua ThanhToanService
    const order1 = await donHangService.create({
      nguoi_dung_id: seed.nguoiDungId,
      dat_ve_id: seed.datVeId,
      combos: [{ combo_id: seed.combo1Id, so_luong: 1 }],
    });
    expect(order1.chi_tiet_tien.tong_thanh_toan).toBe(245000); // 180k + 65k

    await thanhToanService.pay({
      don_hang_id: order1.id,
      phuong_thuc: 'THE',
    });

    // Tạo đơn 2 ngày khác (lùi 1 ngày) cho phim 2 để kiểm tra doanh thu lũy kế & RANK()
    const dv2 = await ctx.pool.query<{ id: number }>(
      `INSERT INTO dat_ve (nguoi_dung_id, suat_chieu_id, trang_thai)
       VALUES ($1, $2, 'CHO_THANH_TOAN') RETURNING id`,
      [seed.nguoiDungKhacId, seed.suatChieu2Id],
    );
    await ctx.pool.query(
      `INSERT INTO ve (dat_ve_id, suat_chieu_id, ghe_id, gia, trang_thai)
       VALUES ($1, $2, $3, 150000, 'DA_DAT')`,
      [dv2.rows[0].id, seed.suatChieu2Id, seed.gheIds[3]],
    );
    const order2 = await donHangService.create({
      nguoi_dung_id: seed.nguoiDungKhacId,
      dat_ve_id: dv2.rows[0].id,
    });
    await thanhToanService.pay({
      don_hang_id: order2.id,
      phuong_thuc: 'VI_DIEN_TU',
    });
    await ctx.pool.query(
      `UPDATE don_hang SET tao_luc = NOW() - INTERVAL '1 day' WHERE id = $1`,
      [order2.id],
    );

    // 1) RANK() theo phim qua DoanhThuService
    const movieRevenue = await doanhThuService.getByMovie();
    expect(movieRevenue[0].phim_id).toBe(seed.phim1Id);
    expect(movieRevenue[0].thu_hang_doanh_thu).toBe(1);
    expect(movieRevenue[0].tong_doanh_thu).toBe(245000);
    expect(movieRevenue[1].phim_id).toBe(seed.phim2Id);
    expect(movieRevenue[1].thu_hang_doanh_thu).toBe(2);
    expect(movieRevenue[1].tong_doanh_thu).toBe(150000);

    // 2) Doanh thu lũy kế theo ngày (Window Function)
    const cumulative = await doanhThuService.getCumulativeDaily();
    expect(cumulative).toHaveLength(2);
    expect(cumulative[0].doanh_thu_ngay).toBe(150000);
    expect(cumulative[0].doanh_thu_luy_ke).toBe(150000);
    expect(cumulative[1].doanh_thu_ngay).toBe(245000);
    expect(cumulative[1].doanh_thu_luy_ke).toBe(395000);

    // 3) OUTER JOIN: combo2 và comboNgungBan chưa từng bán; combo1 đã bán nên không có mặt
    const neverSold = await comboService.findNeverSold();
    const neverSoldIds = neverSold.map((c) => c.combo_id);
    expect(neverSoldIds).toContain(seed.combo2Id);
    expect(neverSoldIds).toContain(seed.comboNgungBanId);
    expect(neverSoldIds).not.toContain(seed.combo1Id);
  });
});
