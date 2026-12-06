import {
  ConflictException,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { vi } from 'vitest';
import * as argon2 from 'argon2';
import { AuthService } from './auth.service.js';
import type { PrismaService } from '../prisma/prisma.service.js';

vi.mock('argon2', () => ({
  argon2id: 2,
  hash: vi.fn(async (plain: string) => `$argon2id$mock$${plain}`),
  verify: vi.fn(async (hash: string, plain: string) => hash === `$argon2id$mock$${plain}`),
}));

interface MockPrisma {
  nguoiDung: {
    findUnique: ReturnType<typeof vi.fn>;
    create: ReturnType<typeof vi.fn>;
  };
  vaiTro: {
    upsert: ReturnType<typeof vi.fn>;
  };
  theThanhVien: {
    create: ReturnType<typeof vi.fn>;
  };
  $transaction: ReturnType<typeof vi.fn>;
  $queryRaw: ReturnType<typeof vi.fn>;
}

describe('AuthService', () => {
  let service: AuthService;
  let prismaMock: MockPrisma;

  beforeEach(() => {
    vi.clearAllMocks();

    prismaMock = {
      nguoiDung: {
        findUnique: vi.fn(),
        create: vi.fn(),
      },
      vaiTro: {
        upsert: vi.fn(),
      },
      theThanhVien: {
        create: vi.fn(),
      },
      $transaction: vi.fn(),
      $queryRaw: vi.fn(),
    };

    prismaMock.$transaction.mockImplementation(
      async (callback: (tx: MockPrisma) => Promise<unknown>) => callback(prismaMock),
    );

    service = new AuthService(prismaMock as unknown as PrismaService);
  });

  describe('dangKy', () => {
    it('hash mat khau bang argon2id va tao nguoi dung cung the thanh vien trong transaction', async () => {
      prismaMock.nguoiDung.findUnique.mockResolvedValue(null);
      prismaMock.vaiTro.upsert.mockResolvedValue({ id: 3, ten: 'khach_hang' });
      const createdUser = {
        id: 1,
        ho_ten: 'Bui Xuan Sang',
        email: 'sang@cinema.vn',
        tao_luc: new Date('2026-11-27T10:00:00Z'),
      };
      prismaMock.nguoiDung.create.mockResolvedValue(createdUser);
      prismaMock.theThanhVien.create.mockResolvedValue({ id: 1 });

      const result = await service.dangKy({
        ho_ten: 'Bui Xuan Sang',
        email: 'sang@cinema.vn',
        mat_khau: 'MatKhau@123',
        so_dien_thoai: '0901234567',
      });

      expect(argon2.hash).toHaveBeenCalledWith('MatKhau@123', {
        type: argon2.argon2id,
      });
      expect(prismaMock.nguoiDung.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            email: 'sang@cinema.vn',
            mat_khau_hash: '$argon2id$mock$MatKhau@123',
            vai_tro_id: 3,
          }),
        }),
      );
      expect(prismaMock.theThanhVien.create).toHaveBeenCalledWith({
        data: {
          nguoi_dung_id: 1,
          hang: 'DONG',
          diem_tich_luy: 0,
        },
      });
      expect(result.nguoi_dung).toEqual(createdUser);
    });

    it('nem 409 ConflictException khi email da ton tai', async () => {
      prismaMock.nguoiDung.findUnique.mockResolvedValue({ id: 99 });

      await expect(
        service.dangKy({
          ho_ten: 'Trung Email',
          email: 'sang@cinema.vn',
          mat_khau: 'MatKhau@123',
        }),
      ).rejects.toBeInstanceOf(ConflictException);
    });

    it('chuyen loi P2002 khi dang ky dong thoi trung email thanh 409 ConflictException', async () => {
      prismaMock.nguoiDung.findUnique.mockResolvedValue(null);
      prismaMock.$transaction.mockRejectedValue({ code: 'P2002' });

      await expect(
        service.dangKy({
          ho_ten: 'Race Condition',
          email: 'race@cinema.vn',
          mat_khau: 'MatKhau@123',
        }),
      ).rejects.toBeInstanceOf(ConflictException);
    });
  });

  describe('dangNhap', () => {
    it('tra ve access_token va thong tin nguoi dung khi dung email va mat khau', async () => {
      prismaMock.nguoiDung.findUnique.mockResolvedValue({
        id: 10,
        ho_ten: 'Nguyen Van A',
        email: 'a@cinema.vn',
        mat_khau_hash: '$argon2id$mock$Secret123',
        vai_tro: { ten: 'khach_hang' },
      });

      const res = await service.dangNhap({
        email: 'a@cinema.vn',
        mat_khau: 'Secret123',
      });

      expect(res.access_token).toBeTruthy();
      expect(res.nguoi_dung).toEqual({
        id: 10,
        ho_ten: 'Nguyen Van A',
        email: 'a@cinema.vn',
        vai_tro: 'khach_hang',
      });

      const payload = service.verifyToken(res.access_token);
      expect(payload?.sub).toBe(10);
      expect(payload?.vaiTro).toBe('khach_hang');
    });

    it('nem 401 khi sai mat khau', async () => {
      prismaMock.nguoiDung.findUnique.mockResolvedValue({
        id: 10,
        ho_ten: 'Nguyen Van A',
        email: 'a@cinema.vn',
        mat_khau_hash: '$argon2id$mock$Secret123',
        vai_tro: { ten: 'khach_hang' },
      });

      await expect(
        service.dangNhap({
          email: 'a@cinema.vn',
          mat_khau: 'SaiMatKhau',
        }),
      ).rejects.toBeInstanceOf(UnauthorizedException);
    });

    it('nem 401 va van goi argon2.verify dummy khi email khong ton tai', async () => {
      prismaMock.nguoiDung.findUnique.mockResolvedValue(null);

      await expect(
        service.dangNhap({
          email: 'khongtontai@cinema.vn',
          mat_khau: 'BatKy123',
        }),
      ).rejects.toBeInstanceOf(UnauthorizedException);

      expect(argon2.verify).toHaveBeenCalledTimes(1);
    });
  });

  describe('verifyToken & verifyAndLoadUser', () => {
    it('tu choi token bi sua chu ky', async () => {
      prismaMock.nguoiDung.findUnique.mockResolvedValue({
        id: 1,
        ho_ten: 'Admin',
        email: 'admin@cinema.vn',
        mat_khau_hash: '$argon2id$mock$Admin123',
        vai_tro: { ten: 'admin' },
      });

      const login = await service.dangNhap({
        email: 'admin@cinema.vn',
        mat_khau: 'Admin123',
      });
      const tampered = login.access_token.slice(0, -4) + 'XXXX';

      expect(service.verifyToken(tampered)).toBeNull();
      expect(await service.verifyAndLoadUser(tampered)).toBeNull();
    });

    it('tai lai vai tro moi nhat tu DB khi token hop le', async () => {
      prismaMock.nguoiDung.findUnique
        .mockResolvedValueOnce({
          id: 5,
          ho_ten: 'Staff',
          email: 'staff@cinema.vn',
          mat_khau_hash: '$argon2id$mock$Staff123',
          vai_tro: { ten: 'khach_hang' },
        })
        .mockResolvedValueOnce({
          id: 5,
          email: 'staff@cinema.vn',
          vai_tro: { ten: 'nhan_vien' },
        });

      const login = await service.dangNhap({
        email: 'staff@cinema.vn',
        mat_khau: 'Staff123',
      });

      const loaded = await service.verifyAndLoadUser(login.access_token);
      expect(loaded).toEqual({
        id: 5,
        email: 'staff@cinema.vn',
        vaiTro: 'nhan_vien',
      });
    });
  });

  describe('layHoSo', () => {
    it('nem 404 khi khong tim thay nguoi dung', async () => {
      prismaMock.$queryRaw.mockResolvedValue([]);

      await expect(service.layHoSo(999)).rejects.toBeInstanceOf(NotFoundException);
    });
  });
});
