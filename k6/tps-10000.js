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

  // 클라이언트 재시도 로직: 429 응답 시 최대 5번까지 재시도
  const MAX_RETRIES = 5;
  const RETRY_DELAY = 0.5; // 0.5초
  let retryCount = 0;
  let res;

  while (retryCount <= MAX_RETRIES) {
    res = http.post(url, payload, params);
    
    // 성공(200) → 종료
    if (res.status === 200) {
      break;
    }
    
    // 429 Too Many Requests (락 획득 실패) → 재시도
    if (res.status === 429 && retryCount < MAX_RETRIES) {
      retryCount++;
      sleep(RETRY_DELAY);
      continue;
    }
    
    // 400 Bad Request (중복 발행 등) → 재시도 불필요
    if (res.status === 400) {
      break;
    }
    
    // 그 외 에러 → 재시도
    if (retryCount < MAX_RETRIES) {
      retryCount++;
      sleep(RETRY_DELAY);
      continue;
    }
    
    break;
  }

  check(res, {
    '상태 코드 200, 400 또는 429': (r) => r.status === 200 || r.status === 400 || r.status === 429,
    '응답 시간 < 3초': (r) => r.timings.duration < 3000, // 재시도 포함
  });
}

export function handleSummary(data) {
  const p95 = data.metrics.http_req_duration?.values?.['p(95)'] || 0;
  const p99 = data.metrics.http_req_duration?.values?.['p(99)'] || 0;
  
  return {
    'stdout': `P95: ${p95.toFixed(2)}ms\nP99: ${p99.toFixed(2)}ms\n`,
  };
}
