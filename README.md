# 🎫 선착순 쿠폰 발급 시스템 실험실

선착순 쿠폰 이벤트의 다양한 구현 방식과 성능 개선을 실험하는 프로젝트입니다.

> 📊 **성능 테스트 결과는 [`Result.md`](Result.md) 파일을 참고하세요**

## 📌 프로젝트 개요

이 프로젝트는 **선착순 쿠폰 발급 시스템**의 여러 구현 방식을 비교하고, 각 방식의 성능을 측정하기 위한 실험실입니다.

### 현재 환경 (main 브랜치)
- **구현 방식**: **Redis Atomic Counter**를 이용한 동시성 제어
- **동시성 전략**: 
  - Redis INCR/DECR atomic 연산
  - 락 없음 (Lock-free)
  - 10000개 한도 제어
  - 실패 시 카운터 롤백

- **Application**: Spring Boot 4.0.2 (Kotlin)
- **Database**: MySQL 8.0 (1 vCPU, 1GB RAM, max_connections=200)
- **Connection Pool**: HikariCP (max=150, min-idle=10)
- **Cache & Counter**: Redis 7.0.14 (Redisson 3.37.0)
- **APM**: Pinpoint 2.5.4 (메서드 레벨 Call Tree 추적)
- **⚠️ 네트워크 오버헤드**: 미구현 (로컬 Docker 환경, 실제 네트워크 지연 없음)

## 🔐 동시성 제어 방식

### Redis Atomic Counter + Set (Redisson)

```kotlin
// 1. Redis Set에 userId 추가 (중복 발급 방지, atomic!)
val userSet = redissonClient.getSet<Long>("coupon:$couponId:users")
val added = userSet.add(userId)  // 이미 있으면 false

if (!added) {
    throw IllegalStateException("이미 발급받은 쿠폰입니다")
}

// 2. Redis Atomic Counter로 10000개 한도 체크
val counter = redissonClient.getAtomicLong("coupon:$couponId:issued_count")
val currentCount = counter.incrementAndGet()

if (currentCount > 10000) {
    counter.decrementAndGet()
    userSet.remove(userId)  // 롤백
    throw IllegalStateException("쿠폰 소진")
}

// 3. 트랜잭션 실행 (락 없이 즉시 처리)
transactionTemplate.executeWithoutResult {
    val coupon = couponRepository.findById(couponId)  // 존재 확인만
    couponIssueRepository.save(...)  // 발급 이력만 저장
    // ⚠️ Coupon 테이블 업데이트 안 함 (Redis가 단일 진실 소스)
}

// 4. 실패 시 카운터 & Set 롤백
catch (e: Exception) {
    counter.decrementAndGet()
    userSet.remove(userId)
    throw e
}
```

### 특징
- ✅ **락 없음**: 대기 시간 0ms, 즉시 처리
- ✅ **Atomic 연산**: Redis Set.add() + Counter로 동시성 보장
- ✅ **중복 방지**: Redis Set으로 userId 중복 발급 차단
- ✅ **Redis가 단일 진실 소스**: Coupon 테이블 업데이트 없음
- ✅ **빠른 응답**: 락 획득 대기 없이 즉시 성공/실패 판단
- ✅ **재시도 불필요**: 클라이언트 재시도 로직 제거

### 장점
- ✅ **초고속 처리**: 락 대기 없어 Latency 최소화
- ✅ **중복 방지**: Redis Set으로 userId 중복 발급 원천 차단 (atomic)
- ✅ **높은 처리량**: 10000+ TPS에서 안정적
- ✅ **확장성**: 다중 인스턴스 환경에서 동작
- ✅ **단순함**: 복잡한 락 관리 불필요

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

# 3. Redis 초기화 (각 테스트 전 실행 권장)
./reset-redis.sh

# 4. k6 부하 테스트 실행
k6 run k6/tps-100.js    # 100 TPS 테스트
k6 run k6/tps-500.js    # 500 TPS 테스트
k6 run k6/tps-1000.js   # 1000 TPS 테스트
k6 run k6/tps-2000.js   # 2000 TPS 테스트
k6 run k6/tps-10000.js  # 10000 TPS 테스트 🔥
k6 run k6/tps-50000.js  # 50000 TPS 테스트 💥
```

### Redis 데이터 초기화

```bash
# 자동 초기화 스크립트
./reset-redis.sh

# 또는 수동 초기화
docker-compose exec app-redis redis-cli DEL coupon:1:issued_count
docker-compose exec app-redis redis-cli DEL coupon:1:users

# 현재 상태 확인
docker-compose exec app-redis redis-cli GET coupon:1:issued_count    # 발급 개수
docker-compose exec app-redis redis-cli SCARD coupon:1:users         # 발급 사용자 수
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

1. **동시성 제어**: Redis Atomic Counter를 이용한 Lock-free 선착순 이벤트 처리
   - Redis INCR/DECR atomic 연산
   - 락 없이 동시성 보장
   - 카운터 롤백 패턴
2. **성능 최적화**: 
   - 락 대기 시간 0ms → 초고속 처리
   - DB 커넥션 효율화
   - 재시도 불필요 (즉시 성공/실패 판단)
3. **모니터링**: 
   - Prometheus, Grafana를 통한 시스템 메트릭 시각화
   - Pinpoint APM으로 메서드 단위 Call Tree 추적
4. **부하 테스트**: k6를 이용한 TPS 기반 성능 측정 (최대 50000 TPS)

## ⚠️ 주의사항

### 🔴 Redis가 단일 진실 소스 (Source of Truth)

- **Coupon 테이블의 `issuedQuantity`는 업데이트되지 않음**
  - 발급 개수 확인: Redis `GET coupon:$couponId:issued_count`
  - 발급 사용자 확인: Redis `SMEMBERS coupon:$couponId:users`
  - DB의 `CouponIssue` 테이블은 발급 이력 관리용 (감사 로그)
- **Redis 데이터 영속성 필수**:
  - AOF 또는 RDB 설정으로 Redis 재시작 시 데이터 복구
  - Redis 장애 시 발급 개수/사용자 정보 손실 가능

### 기타

- 이 프로젝트는 **학습 및 실험 목적**입니다
- 성능 수치는 **상대적 비교**를 위한 것이며, 절대적인 지표가 아닙니다
- **⚠️ 네트워크 오버헤드 미구현**: 모든 서비스가 로컬 Docker 네트워크에서 실행되므로, 실제 프로덕션 환경의 네트워크 지연이 반영되지 않았습니다
- 프로덕션 환경에서는 추가 고려사항 필요:
  - Redis Cluster (고가용성)
  - Circuit Breaker 패턴
  - Rate Limiting
  - 보안, 장애 대응, 모니터링 강화

## 📝 라이선스

이 프로젝트는 학습 목적으로 제공됩니다.

---

**Happy Experimenting! 🚀**
