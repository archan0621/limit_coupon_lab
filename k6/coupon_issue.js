import http from 'k6/http';
import { check, sleep } from 'k6';

// 설정: 1명의 가상 사용자가 10000번 순차적으로 실행
export const options = {
  vus: 1,           // 가상 사용자 1명 (순차 실행)
  iterations: 10000, // 총 10000번 실행
  thresholds: {
    http_req_duration: ['p(95)<2000'], // 95%의 요청이 2초 이내 완료
  },
};

// 기본 URL 설정 (필요시 변경)
const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';
const COUPON_ID = __ENV.COUPON_ID || 1;

export default function () {
  // userId는 1부터 10000까지 순차적으로 증가
  // __ITER는 0부터 9999까지 증가하므로 +1을 해서 1부터 10000까지
  const userId = __ITER + 1;
  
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

  // 응답 검증
  check(res, {
    '쿠폰 발급 성공': (r) => r.status === 200 && JSON.parse(r.body).success === true,
    '응답 시간 < 2초': (r) => r.timings.duration < 2000,
  });

  // 각 요청 사이에 짧은 대기 시간 (선택사항)
  sleep(0.1);
}
