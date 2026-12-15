import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsInt, IsOptional, Max, Min } from 'class-validator';

export class GiuGheDto {
  @ApiProperty({ example: 1, description: 'ID người dùng giữ ghế' })
  @IsInt()
  @Min(1)
  nguoiDungId: number;

  @ApiProperty({ example: 1, description: 'ID suất chiếu' })
  @IsInt()
  @Min(1)
  suatChieuId: number;

  @ApiProperty({ example: 5, description: 'ID ghế cần giữ tạm thời' })
  @IsInt()
  @Min(1)
  gheId: number;

  @ApiPropertyOptional({
    example: 10,
    description: 'Số phút giữ ghế (mặc định 10)',
    default: 10,
  })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(30)
  phutGiu?: number;
}
