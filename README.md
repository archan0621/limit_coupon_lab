# 🎫 선착순 쿠폰 발급 시스템 실험실

선착순 쿠폰 이벤트의 다양한 구현 방식과 성능 개선을 실험하는 프로젝트입니다.

> 📊 **성능 테스트 결과는 [`Result.md`](Result.md) 파일을 참고하세요**

## 📌 프로젝트 개요

이 프로젝트는 **선착순 쿠폰 발급 시스템**의 여러 구현 방식을 비교하고, 각 방식의 성능을 측정하기 위한 실험실입니다.

### 현재 환경 (main 브랜치)
- **구현 방식**: **Redis 분산 락(Redisson)**을 이용한 동시성 제어
- **동시성 전략**: 
  - 락 획득 시도: 800ms
  - 락 자동 해제: 1000ms
  - 클라이언트 재시도: 최대 5회 (0.5초 간격)
  - 서버 즉시 응답: 429 Too Many Requests

- **Application**: Spring Boot 4.0.2 (Kotlin)
- **Database**: MySQL 8.0 (1 vCPU, 1GB RAM)
- **Cache & Lock**: Redis 7.0.14 (Redisson 3.37.0)
- **APM**: Pinpoint 2.5.4 (메서드 레벨 Call Tree 추적)
- **⚠️ 네트워크 오버헤드**: 미구현 (로컬 Docker 환경, 실제 네트워크 지연 없음)

## 🔐 동시성 제어 방식

### Redis 분산 락 (Redisson)

```kotlin
// 1. 락 획득 (800ms 대기)
val lock = redissonClient.getLock("coupon:lock:$couponId")
val acquired = lock.tryLock(800, 1000, TimeUnit.MILLISECONDS)

if (!acquired) {
    throw IllegalStateException("429 Too Many Requests")  // 즉시 응답
}

// 2. 트랜잭션 실행 (락 획득 후)
transactionTemplate.executeWithoutResult {
    val coupon = couponRepository.findById(couponId)
    coupon.issue()
    couponIssueRepository.save(...)
}

// 3. 락 해제 (트랜잭션 완료 후)
lock.unlock()
```

### 클라이언트 재시도 전략

```javascript
// K6 테스트 스크립트
const MAX_RETRIES = 5;
while (retryCount <= MAX_RETRIES) {
    const res = http.post(url, payload);
    
    if (res.status === 200) break;        // 성공
    if (res.status === 429) {             // 락 실패
        retryCount++;
        sleep(0.5);                       // 0.5초 대기 후 재시도
        continue;
    }
    break;
}
```

### 장점
- ✅ **DB 커넥션 효율**: 락 대기 중 커넥션 점유 안 함
- ✅ **서버 리소스**: Thread blocking 없음, 즉시 응답
- ✅ **확장성**: 다중 인스턴스 환경에서 동작
- ✅ **성능**: 메모리 기반 락으로 빠른 처리

## 🚀 빠른 시작

### 사전 요구사항
- Docker & Docker Compose
- k6 (부하 테스트용)

### 실행 방법

```bash
# 1. 저장소 클론
git clone https://github.com/archan0621/limit_coupon_lab
cd limit_coupon

# 2. 서비스 시작 (초기 쿠폰이 자동으로 생성됩니다)
./start.sh

# 또는 직접 Docker Compose 실행
docker-compose up -d

# 3. k6 부하 테스트 실행
k6 run k6/tps-100.js    # 100 TPS 테스트
k6 run k6/tps-500.js    # 500 TPS 테스트
k6 run k6/tps-1000.js   # 1000 TPS 테스트
k6 run k6/tps-2000.js   # 2000 TPS 테스트
k6 run k6/tps-10000.js  # 10000 TPS 테스트 🔥
k6 run k6/tps-50000.js  # 50000 TPS 테스트 💥
```

### 서비스 중지

```bash
docker-compose down

# 데이터까지 삭제
docker-compose down -v
```

## 📊 모니터링

### 접속 URL
- **애플리케이션**: http://localhost:8080
- **Grafana**: http://localhost:3000 (admin/admin)
- **Prometheus**: http://localhost:9090
- **Pinpoint APM**: http://localhost:8079 (메서드 Call Tree 확인)
- **HBase Master UI**: http://localhost:16010
- **App Redis**: localhost:6380
- **Pinpoint Redis**: localhost:6379
- **MySQL Exporter**: http://localhost:9104/metrics

## 🧪 부하 테스트

### 테스트 시나리오
각 TPS(Transaction Per Second) 테스트는 선착순 쿠폰 발급의 동시성 제어 성능을 측정합니다.

| 테스트 | TPS | Duration | 총 요청수 | 목표 |
|--------|-----|----------|-----------|------|
| tps-100.js | 100 | 30s | 3,000 | p95 < 1s, p99 < 1s |
| tps-500.js | 500 | 30s | 15,000 | p95 < 1s, p99 < 1s |
| tps-1000.js | 1,000 | 30s | 30,000 | p95 < 1s, p99 < 1s |
| tps-2000.js | 2,000 | 30s | 60,000 | p95 < 1s, p99 < 1s |
| tps-10000.js | 10,000 | 30s | 300,000 | p95 < 1s, p99 < 2s 🔥 |
| tps-50000.js | 50,000 | 30s | 1,500,000 | p95 < 1s, p99 < 2s 💥 |

**출력**: P95, P99 응답 시간만 간결하게 표시

### 주의사항
- 각 테스트 사이에 쿠폰을 재생성해야 합니다
- 테스트는 순차적으로 실행하세요 (동시 실행 금지)

## 🛠 기술 스택

- **Language**: Kotlin 2.2.21
- **Framework**: Spring Boot 4.0.2
- **Database**: MySQL 8.0
- **Cache & Lock**: Redis 7.0.14 + Redisson 3.37.0
- **ORM**: JPA (Hibernate)
- **Migration**: Flyway
- **Monitoring**: 
  - Prometheus (메트릭 수집)
  - Grafana (시각화)
  - Pinpoint APM 2.5.4 (메서드 레벨 Call Tree)
- **Load Test**: k6 (TPS 기반 부하 테스트)
- **Container**: Docker, Docker Compose

## 📖 학습 포인트

이 프로젝트를 통해 다음을 학습할 수 있습니다:

1. **동시성 제어**: Redis 분산 락(Redisson)을 이용한 선착순 이벤트 처리
   - 락-트랜잭션 동기화 패턴
   - 클라이언트 재시도 전략 (서버 리소스 효율화)
2. **성능 최적화**: 
   - DB 커넥션 풀 효율화 (락 대기 중 커넥션 점유 방지)
   - Redis 기반 고속 락 처리
3. **모니터링**: 
   - Prometheus, Grafana를 통한 시스템 메트릭 시각화
   - Pinpoint APM으로 메서드 단위 Call Tree 추적
4. **부하 테스트**: k6를 이용한 TPS 기반 성능 측정 (최대 50000 TPS)

## ⚠️ 주의사항

- 이 프로젝트는 **학습 및 실험 목적**입니다
- 성능 수치는 **상대적 비교**를 위한 것이며, 절대적인 지표가 아닙니다
- **⚠️ 네트워크 오버헤드 미구현**: 모든 서비스가 로컬 Docker 네트워크에서 실행되므로, 실제 프로덕션 환경의 네트워크 지연이 반영되지 않았습니다
- 프로덕션 환경에서는 추가 고려사항 필요:
  - Redis 클러스터링 (고가용성)
  - 락 타임아웃 튜닝
  - Circuit Breaker 패턴
  - Rate Limiting
  - 보안, 장애 대응, 모니터링 강화

## 📝 라이선스

이 프로젝트는 학습 목적으로 제공됩니다.

---

**Happy Experimenting! 🚀**
