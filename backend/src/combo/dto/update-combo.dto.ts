import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsString,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';

export class UpdateComboDto {
  @ApiPropertyOptional({ example: 'Combo Bắp Phô Mai', maxLength: 100 })
  @ValidateIf((_, value: unknown) => value !== undefined)
  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  ten?: string;

  @ApiPropertyOptional({ example: '1 bắp phô mai + 1 nước ngọt' })
  @ValidateIf((_, value: unknown) => value !== undefined && value !== null)
  @IsString()
  mo_ta?: string | null;

  @ApiPropertyOptional({ example: 135000, minimum: 0 })
  @ValidateIf((_, value: unknown) => value !== undefined)
  @Type(() => Number)
  @IsNumber({ maxDecimalPlaces: 0 })
  @Min(0)
  gia?: number;

  @ApiPropertyOptional({ example: 40, minimum: 0 })
  @ValidateIf((_, value: unknown) => value !== undefined)
  @Type(() => Number)
  @IsInt()
  @Min(0)
  ton_kho?: number;

  @ApiPropertyOptional({ example: true })
  @ValidateIf((_, value: unknown) => value !== undefined)
  @IsBoolean()
  dang_ban?: boolean;
}
