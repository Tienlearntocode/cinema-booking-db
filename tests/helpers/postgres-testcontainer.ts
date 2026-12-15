import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { PostgreSqlContainer, type StartedPostgreSqlContainer } from '@testcontainers/postgresql';
import { Pool } from 'pg';

export interface PostgresTestContext {
  container: StartedPostgreSqlContainer;
  pool: Pool;
  connectionUri: string;
  stop: () => Promise<void>;
}

export interface SeedBaseResult {
  vaiTroId: number;
  nguoiDungId: number;
  nguoiDungKhacId: number;
  phim1Id: number;
  phim2Id: number;
  rap1Id: number;
  rap2Id: number;
  phong1Id: number;
  phong2Id: number;
  gheIds: number[];
  suatChieu1Id: number;
  suatChieu2Id: number;
  datVeId: number;
  combo1Id: number;
  combo2Id: number;
  comboNgungBanId: number;
  khuyenMaiId: number;
}

const REPO_ROOT = path.resolve(import.meta.dirname, '..', '..');
const BACKEND_DIR = path.join(REPO_ROOT, 'backend');
const SCHEMA_PATH = path.join(BACKEND_DIR, 'prisma', 'schema.prisma');
const PROGRAMMABILITY_DIR = path.join(REPO_ROOT, 'database', 'programmability');

function generateSchemaDdl(): string {
  const prismaEntry = path.join(BACKEND_DIR, 'node_modules', 'prisma', 'build', 'index.js');
  return execFileSync(
    process.execPath,
    [
      prismaEntry,
      'migrate',
      'diff',
      '--from-empty',
      '--to-schema-datamodel',
      SCHEMA_PATH,
      '--script',
    ],
    {
      cwd: BACKEND_DIR,
      encoding: 'utf8',
    },
  );
}

/**
 * Khởi tạo container PostgreSQL 18 thật qua Testcontainers,
 * nạp toàn bộ schema từ Prisma và các file SQL programmability.
 */
export async function startPostgresTestContext(
  sqlFiles: string[] = [
    'D_constraints.sql',
    'D_fn_tinh_tong_tien.sql',
    'D_sp_thanh_toan.sql',
    'D_vw_doanh_thu.sql',
  ],
): Promise<PostgresTestContext> {
  const container = await new PostgreSqlContainer('postgres:18')
    .withDatabase('cinema_booking_test')
    .withUsername('cinema_owner')
    .withPassword('owner_pass_test')
    .start();

  const connectionUri = container.getConnectionUri();
  const pool = new Pool({ connectionString: connectionUri });

  try {
    const ddl = generateSchemaDdl();
    await pool.query(ddl);

    for (const fileName of sqlFiles) {
      const filePath = path.join(PROGRAMMABILITY_DIR, fileName);
      const sql = fs.readFileSync(filePath, 'utf8');
      await pool.query(sql);
    }
  } catch (error) {
    await pool.end();
    await container.stop();
    throw error;
  }

  return {
    container,
    pool,
    connectionUri,
    stop: async () => {
      await pool.end();
      await container.stop();
    },
  };
}

/**
 * Làm sạch dữ liệu toàn bộ bảng và reset sequence về 1 giữa các test case.
 */
export async function truncateAllTables(pool: Pool): Promise<void> {
  await pool.query(`
    TRUNCATE TABLE
      thanh_toan,
      don_hang_combo,
      don_hang,
      ve,
      giu_ghe,
      dat_ve,
      suat_chieu,
      ghe,
      phong_chieu,
      rap,
      phim_the_loai,
      the_loai,
      danh_gia,
      phim,
      combo,
      khuyen_mai,
      the_thanh_vien,
      nhat_ky_kiem_toan,
      nguoi_dung,
      vai_tro
    RESTART IDENTITY CASCADE
  `);
}

/**
 * Nạp dữ liệu nền tối thiểu phục vụ kiểm thử đặt vé, đơn hàng, thanh toán và doanh thu.
 */
export async function seedBaseCinemaData(pool: Pool): Promise<SeedBaseResult> {
  const roleRes = await pool.query<{ id: number }>(
    `INSERT INTO vai_tro (ten, mo_ta) VALUES ('KHACH_HANG', 'Khách hàng đặt vé') RETURNING id`,
  );
  const vaiTroId = roleRes.rows[0].id;

  const userRes = await pool.query<{ id: number }>(
    `INSERT INTO nguoi_dung (vai_tro_id, ho_ten, email, so_dien_thoai, mat_khau_hash)
     VALUES
       ($1, 'Đoàn Nguyên Đức', 'duc@example.com', '0901000001', '$2b$10$hash1'),
       ($1, 'Nguyễn Văn An', 'an@example.com', '0901000002', '$2b$10$hash2')
     RETURNING id`,
    [vaiTroId],
  );
  const nguoiDungId = userRes.rows[0].id;
  const nguoiDungKhacId = userRes.rows[1].id;

  const phimRes = await pool.query<{ id: number }>(
    `INSERT INTO phim (ten_phim, mo_ta, thoi_luong, ngay_khoi_chieu, gioi_han_tuoi)
     VALUES
       ('Mưa Đỏ', 'Phim lịch sử chiến tranh', 124, '2026-12-01', 16),
       ('Địa Đạo', 'Phim hành động - tâm lý', 118, '2026-12-05', 13)
     RETURNING id`,
  );
  const phim1Id = phimRes.rows[0].id;
  const phim2Id = phimRes.rows[1].id;

  const rapRes = await pool.query<{ id: number }>(
    `INSERT INTO rap (ten_rap, dia_chi, thanh_pho, so_dien_thoai)
     VALUES
       ('CGV Vincom Bà Triệu', '191 Bà Triệu', 'Hà Nội', '19006017'),
       ('Lotte Cinema Landmark', '720A Điện Biên Phủ', 'TP.HCM', '19005455')
     RETURNING id`,
  );
  const rap1Id = rapRes.rows[0].id;
  const rap2Id = rapRes.rows[1].id;

  const phongRes = await pool.query<{ id: number }>(
    `INSERT INTO phong_chieu (rap_id, ten_phong, loai_phong)
     VALUES
       ($1, 'Phòng 01', '2D'),
       ($2, 'Phòng IMAX', 'IMAX')
     RETURNING id`,
    [rap1Id, rap2Id],
  );
  const phong1Id = phongRes.rows[0].id;
  const phong2Id = phongRes.rows[1].id;

  const gheRes = await pool.query<{ id: number }>(
    `INSERT INTO ghe (phong_id, hang, so, loai_ghe, bao_tri)
     VALUES
       ($1, 'A', 1, 'THUONG', FALSE),
       ($1, 'A', 2, 'THUONG', FALSE),
       ($1, 'B', 1, 'VIP', FALSE),
       ($2, 'A', 1, 'VIP', FALSE)
     RETURNING id`,
    [phong1Id, phong2Id],
  );
  const gheIds = gheRes.rows.map((r) => r.id);

  const scRes = await pool.query<{ id: number }>(
    `INSERT INTO suat_chieu (phim_id, phong_id, gio_bat_dau, gio_ket_thuc, gia_ve)
     VALUES
       ($1, $3, NOW() + INTERVAL '2 hours', NOW() + INTERVAL '4 hours', 90000),
       ($2, $4, NOW() + INTERVAL '3 hours', NOW() + INTERVAL '5 hours', 150000)
     RETURNING id`,
    [phim1Id, phim2Id, phong1Id, phong2Id],
  );
  const suatChieu1Id = scRes.rows[0].id;
  const suatChieu2Id = scRes.rows[1].id;

  const dvRes = await pool.query<{ id: number }>(
    `INSERT INTO dat_ve (nguoi_dung_id, suat_chieu_id, trang_thai, het_han_luc)
     VALUES ($1, $2, 'CHO_THANH_TOAN', NOW() + INTERVAL '15 minutes')
     RETURNING id`,
    [nguoiDungId, suatChieu1Id],
  );
  const datVeId = dvRes.rows[0].id;

  await pool.query(
    `INSERT INTO ve (dat_ve_id, suat_chieu_id, ghe_id, gia, trang_thai)
     VALUES
       ($1, $2, $3, 90000, 'DA_DAT'),
       ($1, $2, $4, 90000, 'DA_DAT')`,
    [datVeId, suatChieu1Id, gheIds[0], gheIds[1]],
  );

  const comboRes = await pool.query<{ id: number }>(
    `INSERT INTO combo (ten, mo_ta, gia, ton_kho, dang_ban)
     VALUES
       ('Combo Solo', '1 bắp vừa + 1 nước ngọt', 65000, 10, TRUE),
       ('Combo Đôi', '1 bắp lớn + 2 nước ngọt', 110000, 5, TRUE),
       ('Combo Ngừng Bán', 'Combo cũ đã ngừng kinh doanh', 80000, 10, FALSE)
     RETURNING id`,
  );
  const combo1Id = comboRes.rows[0].id;
  const combo2Id = comboRes.rows[1].id;
  const comboNgungBanId = comboRes.rows[2].id;

  const kmRes = await pool.query<{ id: number }>(
    `INSERT INTO khuyen_mai (ma, mo_ta, loai, gia_tri, so_luong_con_lai, ngay_bat_dau, ngay_ket_thuc)
     VALUES ('GIAM20K', 'Giảm 20.000đ', 'SO_TIEN', 20000, 100, CURRENT_DATE - 1, CURRENT_DATE + 30)
     RETURNING id`,
  );
  const khuyenMaiId = kmRes.rows[0].id;

  return {
    vaiTroId,
    nguoiDungId,
    nguoiDungKhacId,
    phim1Id,
    phim2Id,
    rap1Id,
    rap2Id,
    phong1Id,
    phong2Id,
    gheIds,
    suatChieu1Id,
    suatChieu2Id,
    datVeId,
    combo1Id,
    combo2Id,
    comboNgungBanId,
    khuyenMaiId,
  };
}
