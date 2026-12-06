import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsIn, IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';

export class NhatKyQueryDto {
  @ApiPropertyOptional({
    example: 've',
    description: 'Loc theo ten bang (VD: ve, suat_chieu, nguoi_dung)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  bang_ten?: string;

  @ApiPropertyOptional({
    example: 'UPDATE',
    enum: ['INSERT', 'UPDATE', 'DELETE'],
    description: 'Loc theo loai hanh dong',
  })
  @IsOptional()
  @IsIn(['INSERT', 'UPDATE', 'DELETE'])
  hanh_dong?: 'INSERT' | 'UPDATE' | 'DELETE';

  @ApiPropertyOptional({
    example: 20,
    default: 20,
    minimum: 1,
    maximum: 100,
    description: 'So ban ghi toi da',
  })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit?: number = 20;
}
