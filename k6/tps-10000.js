import http from 'k6/http';
import { check, sleep } from 'k6';

// 10000 TPS 테스트
export const options = {
  scenarios: {
    constant_request_rate: {
      executor: 'constant-arrival-rate',
      rate: 10000,            // 초당 10000개 요청
      timeUnit: '1s',
      duration: '30s',        // 30초 동안 실행
      preAllocatedVUs: 5000,   // 미리 할당할 VU
      maxVUs: 10000,           // 최대 VU
    },
  },
  thresholds: {
    http_req_duration: ['p(95)<1000', 'p(99)<2000'], // p95 < 1초, p99 < 2초
    http_req_failed: ['rate<0.1'],                    // 실패율 10% 이하
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';
const COUPON_ID = __ENV.COUPON_ID || 1;

export default function () {
  const userId = __VU * 100000 + __ITER; // 고유 사용자 ID
  
  const url = `${BASE_URL}/api/coupons/issue`;
  const payload = JSON.stringify({
    couponId: COUPON_ID,
    userId: userId,
  });

  const params = {
    headers: {
      'Content-Type': 'application/json',
    },
  };

  // Redis Atomic Counter 방식 - 재시도 불필요
  const res = http.post(url, payload, params);

  check(res, {
    '상태 코드 200 또는 400': (r) => r.status === 200 || r.status === 400,
    '응답 시간 < 1초': (r) => r.timings.duration < 1000,
  });
}

export function handleSummary(data) {
  const p95 = data.metrics.http_req_duration?.values?.['p(95)'] || 0;
  const p99 = data.metrics.http_req_duration?.values?.['p(99)'] || 0;
  
  return {
    'stdout': `P95: ${p95.toFixed(2)}ms\nP99: ${p99.toFixed(2)}ms\n`,
  };
}
