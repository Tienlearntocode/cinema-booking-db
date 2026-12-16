import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMinSize,
  IsArray,
  IsInt,
  IsOptional,
  Max,
  Min,
} from 'class-validator';

export class DatVeDto {
  @ApiProperty({ example: 1, description: 'ID người dùng đặt vé' })
  @IsInt()
  @Min(1)
  nguoiDungId: number;

  @ApiProperty({ example: 1, description: 'ID suất chiếu' })
  @IsInt()
  @Min(1)
  suatChieuId: number;

  @ApiProperty({
    example: [1, 2],
    description: 'Danh sách ID ghế cần đặt',
    type: [Number],
  })
  @IsArray()
  @ArrayMinSize(1)
  @IsInt({ each: true })
  @Min(1, { each: true })
  gheIds: number[];

  @ApiPropertyOptional({
    example: 10,
    description: 'Số phút giữ chỗ chờ thanh toán (mặc định 10)',
    default: 10,
  })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(60)
  phutGiu?: number;
}
