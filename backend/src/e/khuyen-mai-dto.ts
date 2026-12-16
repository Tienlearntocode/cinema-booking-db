import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEnum,
  IsInt,
  IsNumber,
  IsNotEmpty,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';

export enum LoaiKhuyenMaiDto {
  PHAN_TRAM = 'PHAN_TRAM',
  SO_TIEN = 'SO_TIEN',
}

export class TaoKhuyenMaiDto {
  @ApiProperty({ example: 'CINE10' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(30)
  ma!: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  mo_ta?: string;

  @ApiProperty({ enum: LoaiKhuyenMaiDto })
  @IsEnum(LoaiKhuyenMaiDto)
  loai!: LoaiKhuyenMaiDto;

  @ApiProperty({ example: 10 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  gia_tri!: number;

  @ApiProperty({ example: 100 })
  @IsInt()
  @Min(0)
  so_luong_con_lai!: number;

  @ApiProperty({ example: '2026-12-10' })
  @IsString()
  ngay_bat_dau!: string;

  @ApiProperty({ example: '2026-12-31' })
  @IsString()
  ngay_ket_thuc!: string;
}

export class KiemTraKhuyenMaiDto {
  @ApiProperty({ example: 300000 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  tong_tien!: number;
}

export class TaoDanhGiaDto {
  @ApiProperty({ example: 1 })
  @IsInt()
  @Min(1)
  nguoi_dung_id!: number;

  @ApiProperty({ example: 1 })
  @IsInt()
  @Min(1)
  phim_id!: number;

  @ApiProperty({ example: 5, minimum: 1, maximum: 5 })
  @IsInt()
  @Min(1)
  @Max(5)
  diem_so!: number;

  @ApiPropertyOptional({ example: 'Phim hay và giữ nhịp tốt.' })
  @IsOptional()
  @IsString()
  noi_dung?: string;
}
