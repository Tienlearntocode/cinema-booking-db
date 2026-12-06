import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import {
  IsEmail,
  IsNotEmpty,
  IsString,
  Matches,
  MaxLength,
  MinLength,
  ValidateIf,
} from 'class-validator';

export class DangKyDto {
  @ApiProperty({ example: 'Nguyen Van A', description: 'Ho ten day du' })
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim() : value,
  )
  @IsString({ message: 'Ho ten phai la chuoi ky tu.' })
  @IsNotEmpty({ message: 'Ho ten khong duoc de trong.' })
  @MinLength(2, { message: 'Ho ten phai co it nhat 2 ky tu.' })
  @MaxLength(100, { message: 'Ho ten toi da 100 ky tu.' })
  ho_ten!: string;

  @ApiProperty({ example: 'nguyenvana@gmail.com', description: 'Email dang ky' })
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  )
  @IsEmail({}, { message: 'Email khong dung dinh dang.' })
  @MaxLength(150, { message: 'Email toi da 150 ky tu.' })
  email!: string;

  @ApiProperty({
    example: 'MatKhau@123',
    description: 'Mat khau (toi thieu 6 ky tu)',
    minLength: 6,
  })
  @IsString({ message: 'Mat khau phai la chuoi ky tu.' })
  @MinLength(6, { message: 'Mat khau phai co it nhat 6 ky tu.' })
  @MaxLength(128, { message: 'Mat khau toi da 128 ky tu.' })
  mat_khau!: string;

  @ApiPropertyOptional({
    example: '0901234567',
    description: 'So dien thoai Viet Nam (khong bat buoc)',
  })
  @ValidateIf((_, value) => value !== undefined && value !== null)
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim() : value,
  )
  @IsString({ message: 'So dien thoai phai la chuoi ky tu.' })
  @Matches(/^(0|\+84)[0-9]{8,11}$/, {
    message: 'So dien thoai khong hop le (VD: 0901234567 hoac +84901234567).',
  })
  so_dien_thoai?: string;
}
