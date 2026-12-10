import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateComboDto {
  @ApiProperty({ example: 'Combo Bắp Nước Đôi', maxLength: 100 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  ten!: string;

  @ApiPropertyOptional({ example: '1 bắp lớn + 2 nước ngọt cỡ lớn' })
  @IsOptional()
  @IsString()
  mo_ta?: string;

  @ApiProperty({ example: 120000, minimum: 0 })
  @Type(() => Number)
  @IsNumber({ maxDecimalPlaces: 0 })
  @Min(0)
  gia!: number;

  @ApiPropertyOptional({ example: 50, minimum: 0, default: 0 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  ton_kho?: number;

  @ApiPropertyOptional({ example: true, default: true })
  @IsOptional()
  @IsBoolean()
  dang_ban?: boolean;
}
