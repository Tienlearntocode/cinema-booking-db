import { ApiProperty } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { ArrayMinSize, IsArray, ValidateNested } from 'class-validator';
import { ComboItemDto } from './create-don-hang.dto.js';

export class AddComboDto {
  @ApiProperty({ type: [ComboItemDto] })
  @IsArray()
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => ComboItemDto)
  combos!: ComboItemDto[];
}
