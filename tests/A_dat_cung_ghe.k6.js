// ============================================================================
// Tác giả: A - Phong Ngọc Tiến
// Mục đích: Script k6 gửi 100 yêu cầu đặt CÙNG MỘT GHẾ trong cùng 1 suất chiếu
//           để chứng minh:
//           - Chế độ an toàn (POST /dat-ve): đúng 1 request 201, 99 request 409, 0 lỗi 500.
//           - Chế độ không khóa (POST /dat-ve/unsafe): tái hiện lỗi race condition trước khi sửa.
//
// Cách chạy:
//   # 1. Chế độ an toàn (mặc định):
//   k6 run -e BASE_URL=http://localhost:3000 -e SUAT_CHIEU_ID=1 -e GHE_ID=1 tests/A_dat_cung_ghe.k6.js
//
//   # 2. Chế độ tái hiện lỗi trước khi khóa:
//   k6 run -e MODE=unsafe -e BASE_URL=http://localhost:3000 -e SUAT_CHIEU_ID=1 -e GHE_ID=2 tests/A_dat_cung_ghe.k6.js
//
//   # Chạy bằng Docker nếu máy chưa cài k6:
//   docker run --rm -i --network host grafana/k6 run -e BASE_URL=http://localhost:3000 - < tests/A_dat_cung_ghe.k6.js
// ============================================================================

import http from 'k6/http';
import { check } from 'k6';
import { Counter } from 'k6/metrics';

const successCount = new Counter('booking_success_201');
const conflictCount = new Counter('booking_conflict_409');
const serverErrorCount = new Counter('booking_server_error_5xx');

export const options = {
  scenarios: {
    dat_cung_mot_ghe: {
      executor: 'shared-iterations',
      vus: 100,
      iterations: 100,
      maxDuration: '30s',
    },
  },
  thresholds: {
    // Ở chế độ safe: đúng 1 thành công, 99 bị từ chối hợp lệ (409), 0 lỗi 5xx
    booking_success_201: ['count==1'],
    booking_conflict_409: ['count==99'],
    booking_server_error_5xx: ['count==0'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:3000';
const MODE = __ENV.MODE || 'safe'; // 'safe' | 'unsafe'
const SUAT_CHIEU_ID = Number(__ENV.SUAT_CHIEU_ID || 1);
const GHE_ID = Number(__ENV.GHE_ID || 1);
const BASE_USER_ID = Number(__ENV.BASE_USER_ID || 1);
const USER_POOL_SIZE = Number(__ENV.USER_POOL_SIZE || 1);

export default function () {
  // Hỗ trợ xoay vòng nhiều nguoiDungId nếu seed có nhiều user, mặc định dùng BASE_USER_ID
  const nguoiDungId = BASE_USER_ID + ((__VU - 1) % USER_POOL_SIZE);
  const endpoint = MODE === 'unsafe' ? `${BASE_URL}/dat-ve/unsafe` : `${BASE_URL}/dat-ve`;

  const payload = JSON.stringify({
    nguoiDungId,
    suatChieuId: SUAT_CHIEU_ID,
    gheIds: [GHE_ID],
    phutGiu: 10,
  });

  const params = {
    headers: { 'Content-Type': 'application/json' },
  };

  const res = http.post(endpoint, payload, params);

  if (res.status === 201) {
    successCount.add(1);
  } else if (res.status === 409) {
    conflictCount.add(1);
  } else if (res.status >= 500) {
    serverErrorCount.add(1);
  }

  check(res, {
    'status là 201 hoặc 409 (không lỗi 5xx)': (r) => r.status === 201 || r.status === 409,
  });
}
