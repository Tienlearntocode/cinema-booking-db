import { ApiProperty } from '@nestjs/swagger';
import { IsInt, Min } from 'class-validator';

export class HuyDatVeDto {
  @ApiProperty({ example: 1, description: 'ID người dùng thực hiện hủy vé' })
  @IsInt()
  @Min(1)
  nguoiDungId: number;
}
