import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { PhuongThucThanhToan } from '@prisma/client';
import { Type } from 'class-transformer';
import { IsEnum, IsInt, IsNumber, IsOptional, Min } from 'class-validator';

export class ThanhToanDto {
  @ApiProperty({ example: 1, minimum: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  don_hang_id!: number;

  @ApiProperty({ enum: PhuongThucThanhToan, example: PhuongThucThanhToan.THE })
  @IsEnum(PhuongThucThanhToan)
  phuong_thuc!: PhuongThucThanhToan;

  @ApiPropertyOptional({
    example: 250000,
    minimum: 1,
    description: 'Nếu truyền vào, sp_thanh_toan sẽ đối chiếu khớp với tổng tiền đơn hàng',
  })
  @IsOptional()
  @Type(() => Number)
  @IsNumber({ maxDecimalPlaces: 0 })
  @Min(1)
  so_tien?: number;
}
