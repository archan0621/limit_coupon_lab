import http from 'k6/http';
import { check, sleep } from 'k6';

// 100 TPS 테스트: 초당 100개 요청으로 10000개 쿠폰 소진
// 예상 시간: 약 100초 (10000 / 100)
export const options = {
  scenarios: {
    constant_request_rate: {
      executor: 'constant-arrival-rate',
      rate: 100,              // 초당 100개 요청
      timeUnit: '1s',
      duration: '110s',       // 110초 동안 실행 (여유있게)
      preAllocatedVUs: 50,    // 미리 할당할 VU
      maxVUs: 100,            // 최대 VU
    },
  },
  thresholds: {
    http_req_duration: ['p(95)<1000', 'p(99)<1000'], // p95, p99 모두 1초 이내
    http_req_failed: ['rate<0.01'],                   // 실패율 1% 이하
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

  // 재시도 로직: 경합 실패 시 0.5초 후 최대 5번까지 재시도
  let res;
  let retryCount = 0;
  const maxRetries = 5;
  const retryDelay = 0.5; // 0.5초

  while (retryCount <= maxRetries) {
    res = http.post(url, payload, params);
    
    // 성공(200) 또는 최종 실패(400)인 경우 재시도 중단
    if (res.status === 200 || res.status === 400) {
      break;
    }
    
    // 409 Conflict (경합 실패)인 경우 재시도
    if (res.status === 409 && retryCount < maxRetries) {
      retryCount++;
      sleep(retryDelay);
      continue;
    }
    
    // 그 외의 경우도 재시도
    if (retryCount < maxRetries) {
      retryCount++;
      sleep(retryDelay);
      continue;
    }
    
    break;
  }

  check(res, {
    '상태 코드 200, 400 또는 409': (r) => r.status === 200 || r.status === 400 || r.status === 409,
    '응답 시간 < 1초': (r) => r.timings.duration < 1000,
  });
}

export function handleSummary(data) {
  return {
    'stdout': textSummary(data, { indent: ' ', enableColors: true }),
  };
}

function textSummary(data, options) {
  const indent = options.indent || '';
  const enableColors = options.enableColors || false;
  
  // 안전하게 값 추출하는 헬퍼 함수
  const safeValue = (value, defaultValue = 0) => {
    return (value !== undefined && value !== null) ? value : defaultValue;
  };
  
  const totalReqs = safeValue(data.metrics.http_reqs?.values?.count, 0);
  const failedReqs = safeValue(data.metrics.http_req_failed?.values?.passes, 0);
  const failRate = safeValue(data.metrics.http_req_failed?.values?.rate, 0);
  const avgDuration = safeValue(data.metrics.http_req_duration?.values?.avg, 0);
  const minDuration = safeValue(data.metrics.http_req_duration?.values?.min, 0);
  const maxDuration = safeValue(data.metrics.http_req_duration?.values?.max, 0);
  const p50Duration = safeValue(data.metrics.http_req_duration?.values?.['p(50)'], 0);
  const p95Duration = safeValue(data.metrics.http_req_duration?.values?.['p(95)'], 0);
  const p99Duration = safeValue(data.metrics.http_req_duration?.values?.['p(99)'], 0);
  
  let summary = `
${indent}========================================
${indent}📊 100 TPS 테스트 결과
${indent}========================================
${indent}총 요청 수: ${totalReqs}
${indent}성공 요청: ${totalReqs - failedReqs}
${indent}실패 요청: ${failedReqs}
${indent}실패율: ${(failRate * 100).toFixed(2)}%
${indent}
${indent}📈 응답 시간:
${indent}  평균: ${avgDuration.toFixed(2)}ms
${indent}  최소: ${minDuration.toFixed(2)}ms
${indent}  최대: ${maxDuration.toFixed(2)}ms
${indent}  p50: ${p50Duration.toFixed(2)}ms
${indent}  p95: ${p95Duration.toFixed(2)}ms ⭐
${indent}  p99: ${p99Duration.toFixed(2)}ms
${indent}
${indent}🎯 목표 달성 여부:
${indent}  p95 < 1초: ${p95Duration < 1000 ? '✅ 통과' : '❌ 실패'}
${indent}  p99 < 1초: ${p99Duration < 1000 ? '✅ 통과' : '❌ 실패'}
${indent}========================================
`;
  
  return summary;
}
