// ============================================================
// [M4-C] Auth Service: Dang ky, Dang nhap, Argon2id, JWT, Truy van tham so hoa
// Tac gia: C - Bui Xuan Sang
// ============================================================

import {
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import * as argon2 from 'argon2';
import * as crypto from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import { DangKyDto } from './dto/dang-ky.dto.js';
import { DangNhapDto } from './dto/dang-nhap.dto.js';
import { NhatKyQueryDto } from './dto/nhat-ky-query.dto.js';
import type { AuthenticatedUser, JwtPayload } from './types/auth-user.type.js';

export interface HoSoDbRow {
  id: number;
  ho_ten: string;
  email: string;
  so_dien_thoai_che: string | null;
  vai_tro: string;
  hang_the: string;
  diem_tich_luy: number;
  tao_luc: Date;
}

export interface NguoiDungAnToanRow {
  id: number;
  ho_ten: string;
  email: string;
  so_dien_thoai_che: string | null;
  vai_tro: string;
  tao_luc: Date;
}

export interface NhatKyKiemToanRow {
  id: string;
  bang_ten: string;
  ban_ghi_id: string | null;
  hanh_dong: string;
  du_lieu_cu: unknown;
  du_lieu_moi: unknown;
  nguoi_thuc_hien: string | null;
  thoi_gian: Date;
}

const DEV_FALLBACK_JWT_SECRET =
  'cinema_booking_jwt_secret_dev_change_in_prod_32chars';

function getJwtSecret(): string {
  return process.env.JWT_SECRET || DEV_FALLBACK_JWT_SECRET;
}

function parseExpiresInSeconds(raw: string | undefined): number {
  if (!raw) return 8 * 3600;
  const trimmed = raw.trim();
  if (/^\d+$/.test(trimmed)) {
    return Math.max(60, Number.parseInt(trimmed, 10));
  }
  const match = /^(\d+)([smhd])$/i.exec(trimmed);
  if (!match) return 8 * 3600;

  const amount = Number.parseInt(match[1], 10);
  const unit = match[2].toLowerCase();
  const multipliers: Record<string, number> = {
    s: 1,
    m: 60,
    h: 3600,
    d: 86400,
  };
  return Math.max(60, amount * (multipliers[unit] ?? 3600));
}

function base64url(data: string | Buffer): string {
  const buf = typeof data === 'string' ? Buffer.from(data, 'utf8') : data;
  return buf.toString('base64url');
}

function isUniqueConstraintError(error: unknown): boolean {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    (error as { code?: unknown }).code === 'P2002'
  );
}

@Injectable()
export class AuthService {
  private dummyHashPromise: Promise<string> | null = null;

  constructor(private readonly prisma: PrismaService) {}

  private getDummyHash(): Promise<string> {
    if (!this.dummyHashPromise) {
      this.dummyHashPromise = argon2.hash('cinema-dummy-timing-guard', {
        type: argon2.argon2id,
      });
    }
    return this.dummyHashPromise;
  }

  private signJwt(user: AuthenticatedUser): {
    accessToken: string;
    expiresIn: number;
  } {
    const expiresIn = parseExpiresInSeconds(process.env.JWT_EXPIRES_IN);
    const now = Math.floor(Date.now() / 1000);
    const payload: JwtPayload = {
      sub: user.id,
      email: user.email,
      vaiTro: user.vaiTro,
      iat: now,
      exp: now + expiresIn,
    };

    const header = base64url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
    const body = base64url(JSON.stringify(payload));
    const signature = base64url(
      crypto
        .createHmac('sha256', getJwtSecret())
        .update(`${header}.${body}`)
        .digest(),
    );

    return {
      accessToken: `${header}.${body}.${signature}`,
      expiresIn,
    };
  }

  verifyToken(token: string): JwtPayload | null {
    try {
      const parts = token.split('.');
      if (parts.length !== 3) return null;

      const [header, body, signature] = parts;
      const expectedSig = base64url(
        crypto
          .createHmac('sha256', getJwtSecret())
          .update(`${header}.${body}`)
          .digest(),
      );

      const sigBuf = Buffer.from(signature, 'utf8');
      const expectedBuf = Buffer.from(expectedSig, 'utf8');
      if (
        sigBuf.length !== expectedBuf.length ||
        !crypto.timingSafeEqual(sigBuf, expectedBuf)
      ) {
        return null;
      }

      const decoded = JSON.parse(
        Buffer.from(body, 'base64url').toString('utf8'),
      ) as Partial<JwtPayload>;

      if (
        typeof decoded.sub !== 'number' ||
        typeof decoded.email !== 'string' ||
        typeof decoded.vaiTro !== 'string' ||
        typeof decoded.exp !== 'number'
      ) {
        return null;
      }

      if (decoded.exp <= Math.floor(Date.now() / 1000)) {
        return null;
      }

      return decoded as JwtPayload;
    } catch {
      return null;
    }
  }

  async verifyAndLoadUser(token: string): Promise<AuthenticatedUser | null> {
    const payload = this.verifyToken(token);
    if (!payload) return null;

    const user = await this.prisma.nguoiDung.findUnique({
      where: { id: payload.sub },
      select: {
        id: true,
        email: true,
        vai_tro: { select: { ten: true } },
      },
    });

    if (!user) return null;

    return {
      id: user.id,
      email: user.email,
      vaiTro: user.vai_tro.ten,
    };
  }

  async dangKy(dto: DangKyDto) {
    const existing = await this.prisma.nguoiDung.findUnique({
      where: { email: dto.email },
      select: { id: true },
    });
    if (existing) {
      throw new ConflictException('Email da duoc su dung.');
    }

    const matKhauHash = await argon2.hash(dto.mat_khau, {
      type: argon2.argon2id,
    });

    try {
      const nguoiDung = await this.prisma.$transaction(async (tx) => {
        const vaiTro = await tx.vaiTro.upsert({
          where: { ten: 'khach_hang' },
          update: {},
          create: { ten: 'khach_hang', mo_ta: 'Khach hang dat ve' },
        });

        const createdUser = await tx.nguoiDung.create({
          data: {
            ho_ten: dto.ho_ten,
            email: dto.email,
            so_dien_thoai: dto.so_dien_thoai ?? null,
            mat_khau_hash: matKhauHash,
            vai_tro_id: vaiTro.id,
          },
          select: {
            id: true,
            ho_ten: true,
            email: true,
            tao_luc: true,
          },
        });

        await tx.theThanhVien.create({
          data: {
            nguoi_dung_id: createdUser.id,
            hang: 'DONG',
            diem_tich_luy: 0,
          },
        });

        return createdUser;
      });

      return {
        message: 'Dang ky thanh cong!',
        nguoi_dung: nguoiDung,
      };
    } catch (error: unknown) {
      if (isUniqueConstraintError(error)) {
        throw new ConflictException('Email da duoc su dung.');
      }
      throw error;
    }
  }

  async dangNhap(dto: DangNhapDto) {
    const nguoiDung = await this.prisma.nguoiDung.findUnique({
      where: { email: dto.email },
      select: {
        id: true,
        ho_ten: true,
        email: true,
        mat_khau_hash: true,
        vai_tro: { select: { ten: true } },
      },
    });

    // Luon chay verify de chong do email qua thoi gian phan hoi (timing attack)
    const hashToCheck = nguoiDung?.mat_khau_hash ?? (await this.getDummyHash());
    let isPasswordValid = false;
    try {
      isPasswordValid = await argon2.verify(hashToCheck, dto.mat_khau);
    } catch {
      isPasswordValid = false;
    }

    if (!nguoiDung || !isPasswordValid) {
      throw new UnauthorizedException('Email hoac mat khau khong dung.');
    }

    const { accessToken, expiresIn } = this.signJwt({
      id: nguoiDung.id,
      email: nguoiDung.email,
      vaiTro: nguoiDung.vai_tro.ten,
    });

    return {
      message: 'Dang nhap thanh cong!',
      access_token: accessToken,
      expires_in: expiresIn,
      nguoi_dung: {
        id: nguoiDung.id,
        ho_ten: nguoiDung.ho_ten,
        email: nguoiDung.email,
        vai_tro: nguoiDung.vai_tro.ten,
      },
    };
  }

  /** Truy van ho so ca nhan bang SQL tham so hoa, an mat_khau_hash va che SDT. */
  async layHoSo(userId: number): Promise<HoSoDbRow> {
    const rows = await this.prisma.$queryRaw<HoSoDbRow[]>`
      SELECT
        nd.id,
        nd.ho_ten,
        nd.email,
        CASE
          WHEN nd.so_dien_thoai IS NULL THEN NULL
          ELSE REPEAT('*', GREATEST(LENGTH(nd.so_dien_thoai) - 4, 0)) || RIGHT(nd.so_dien_thoai, 4)
        END AS so_dien_thoai_che,
        vt.ten AS vai_tro,
        COALESCE(ttv.hang::TEXT, 'CHUA_CAP') AS hang_the,
        COALESCE(ttv.diem_tich_luy, 0) AS diem_tich_luy,
        nd.tao_luc
      FROM nguoi_dung nd
      JOIN vai_tro vt ON nd.vai_tro_id = vt.id
      LEFT JOIN the_thanh_vien ttv ON nd.id = ttv.nguoi_dung_id
      WHERE nd.id = ${userId}
      LIMIT 1
    `;

    const profile = rows[0];
    if (!profile) {
      throw new NotFoundException('Khong tim thay tai khoan.');
    }
    return profile;
  }

  /** Danh sach nguoi dung an toan cho nhan vien/admin (khong lo mat_khau_hash). */
  async layDanhSachNguoiDungAnToan(limit = 50): Promise<NguoiDungAnToanRow[]> {
    const safeLimit = Math.min(Math.max(limit, 1), 100);
    return this.prisma.$queryRaw<NguoiDungAnToanRow[]>`
      SELECT
        nd.id,
        nd.ho_ten,
        nd.email,
        CASE
          WHEN nd.so_dien_thoai IS NULL THEN NULL
          ELSE REPEAT('*', GREATEST(LENGTH(nd.so_dien_thoai) - 4, 0)) || RIGHT(nd.so_dien_thoai, 4)
        END AS so_dien_thoai_che,
        vt.ten AS vai_tro,
        nd.tao_luc
      FROM nguoi_dung nd
      JOIN vai_tro vt ON nd.vai_tro_id = vt.id
      ORDER BY nd.id DESC
      LIMIT ${safeLimit}
    `;
  }

  /** Tra cuu nhat ky kiem toan (chi admin), truy van tham so hoa hoan toan. */
  async layNhatKyKiemToan(query: NhatKyQueryDto): Promise<NhatKyKiemToanRow[]> {
    const conditions: Prisma.Sql[] = [];
    if (query.bang_ten) {
      conditions.push(Prisma.sql`bang_ten = ${query.bang_ten}`);
    }
    if (query.hanh_dong) {
      conditions.push(Prisma.sql`hanh_dong = ${query.hanh_dong}`);
    }

    const whereClause =
      conditions.length > 0
        ? Prisma.sql`WHERE ${Prisma.join(conditions, ' AND ')}`
        : Prisma.empty;
    const safeLimit = Math.min(Math.max(query.limit ?? 20, 1), 100);

    return this.prisma.$queryRaw<NhatKyKiemToanRow[]>`
      SELECT
        id::TEXT AS id,
        bang_ten,
        ban_ghi_id,
        hanh_dong,
        du_lieu_cu,
        du_lieu_moi,
        nguoi_thuc_hien,
        thoi_gian
      FROM nhat_ky_kiem_toan
      ${whereClause}
      ORDER BY thoi_gian DESC, id DESC
      LIMIT ${safeLimit}
    `;
  }
}
