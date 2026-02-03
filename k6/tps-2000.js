import http from 'k6/http';
import { check } from 'k6';

// 2000 TPS 테스트: 초당 2000개 요청으로 10000개 쿠폰 소진
// 예상 시간: 약 5초 (10000 / 2000)
export const options = {
  scenarios: {
    constant_request_rate: {
      executor: 'constant-arrival-rate',
      rate: 2000,             // 초당 2000개 요청
      timeUnit: '1s',
      duration: '10s',        // 10초 동안 실행 (여유있게)
      preAllocatedVUs: 300,   // 미리 할당할 VU
      maxVUs: 1000,           // 최대 VU
    },
  },
  thresholds: {
    http_req_duration: ['p(95)<1000', 'p(99)<1000'], // p95, p99 모두 1초 이내
    http_req_failed: ['rate<0.05'],                   // 실패율 5% 이하 (높은 부하)
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';
const COUPON_ID = __ENV.COUPON_ID || 1;

export default function () {
  const userId = Math.floor(Math.random() * 100000) + 1;
  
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
