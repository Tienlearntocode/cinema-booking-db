import { ApiProperty } from '@nestjs/swagger';
import { Transform } from 'class-transformer';
import { IsEmail, IsNotEmpty, IsString, MaxLength } from 'class-validator';

export class DangNhapDto {
  @ApiProperty({ example: 'nguyenvana@gmail.com', description: 'Email da dang ky' })
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.trim().toLowerCase() : value,
  )
  @IsEmail({}, { message: 'Email khong dung dinh dang.' })
  @MaxLength(150, { message: 'Email toi da 150 ky tu.' })
  email!: string;

  @ApiProperty({ example: 'MatKhau@123', description: 'Mat khau' })
  @IsString({ message: 'Mat khau phai la chuoi ky tu.' })
  @IsNotEmpty({ message: 'Mat khau khong duoc de trong.' })
  @MaxLength(128, { message: 'Mat khau toi da 128 ky tu.' })
  mat_khau!: string;
}
