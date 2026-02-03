# 🎫 선착순 쿠폰 발급 시스템 실험실

선착순 쿠폰 이벤트의 다양한 구현 방식과 성능 개선을 실험하는 프로젝트입니다.

> 📊 **성능 테스트 결과는 [`Result.md`](Result.md) 파일을 참고하세요**

## 📌 프로젝트 개요

이 프로젝트는 **선착순 쿠폰 발급 시스템**의 여러 구현 방식을 비교하고, 각 방식의 성능을 측정하기 위한 실험실입니다.

### 현재 아키텍처 (main 브랜치)

#### 🎯 핵심 구현
- **동시성 제어**: **Redis Atomic Counter** (Lock-free, 10000개 한도)
- **쓰기 부하 분산**: **CockroachDB** 5-node 클러스터 기반 자동 샤딩

#### 💡 기술적 개선
- **문제**: MySQL 환경에서 커넥션 풀 부족으로 인한 tail latency 급증
- **해결**: 샤딩에 native한 분산 RDB(CockroachDB)로 전환하여 쓰기 부하 자동 분산

#### 🛠 기술 스택
- **Application**: Spring Boot 4.0.2 (Kotlin)
- **Database**: CockroachDB v23.1 (5-node cluster)
- **Cache**: Redis 7.0.14 (Redisson 3.37.0)
- **APM**: Pinpoint 2.5.4
- **Load Test**: k6

## 🏗 아키텍처 설계

### 동시성 제어: Redis Atomic Counter
- **목적**: Lock-free 방식으로 10000개 선착순 한도 제어
- **방식**: Redis Atomic 연산 (INCR/DECR)으로 동시성 보장
- **특징**: 락 대기 없이 즉시 처리, 실패 시 자동 롤백

### 쓰기 부하 분산: CockroachDB 샤딩
- **목적**: 동시 다발적 쓰기 요청의 병목 해소
- **방식**: `(coupon_id, user_id)` 복합 PK 기반 5개 노드에 자동 샤딩
- **효과**: MySQL 단일 인스턴스 대비 커넥션 풀 경합 제거, tail latency 안정화

### 데이터 흐름
```
[클라이언트 요청]
       ↓
[Redis Counter 검증] ← 10000개 한도 체크 (atomic)
       ↓
[CockroachDB 저장] ← 5개 노드에 자동 분산 (샤딩)
       ↓
[응답 반환]
```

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
- **CockroachDB Admin UI**: http://localhost:8081 (클러스터 상태, 샤딩 분포)
- **Grafana**: http://localhost:3000 (admin/admin)
- **Prometheus**: http://localhost:9090
- **Pinpoint APM**: http://localhost:8079 (메서드 Call Tree 확인)
- **HBase Master UI**: http://localhost:16010
- **App Redis**: localhost:6380
- **Pinpoint Redis**: localhost:6379

### CockroachDB 클러스터 관리

```bash
# 노드 상태 확인
docker exec cockroachdb-1 cockroach node status --insecure

# SQL 접속
docker exec -it cockroachdb-1 cockroach sql --insecure --database=limit_coupon

# 샤딩 분포 확인
SHOW RANGES FROM TABLE coupon_issue;
```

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
- **Database**: CockroachDB v23.1 (5-node cluster)
  - 분산 SQL, 수평 확장
  - 복합 PK 기반 자동 샤딩: `(coupon_id, user_id)`
  - PostgreSQL 호환
- **Cache & Lock**: Redis 7.0.14 + Redisson 3.37.0
- **ORM**: JPA (Hibernate)
- **Migration**: Flyway
- **Monitoring**: 
  - CockroachDB Admin UI (클러스터 상태, 샤딩 분포)
  - Prometheus (메트릭 수집)
  - Grafana (시각화)
  - Pinpoint APM 2.5.4 (메서드 레벨 Call Tree)
- **Load Test**: k6 (TPS 기반 부하 테스트)
- **Container**: Docker, Docker Compose

## 📖 학습 포인트

1. **동시성 제어**: Redis Atomic Counter를 이용한 Lock-free 선착순 한도 관리
2. **분산 아키텍처**: CockroachDB 샤딩으로 쓰기 부하 분산 및 확장성 확보
3. **성능 최적화**: MySQL 커넥션 풀 병목 → 분산 RDB 전환으로 tail latency 개선
4. **모니터링**: Prometheus, Grafana, Pinpoint APM을 통한 전체 스택 가시성
5. **부하 테스트**: k6 기반 TPS 측정 및 성능 검증 (최대 50000 TPS)

## ⚠️ 주의사항

### 🔴 Redis가 발급 수량의 Source of Truth
- DB의 `CouponIssue` 테이블은 발급 이력 저장용 (감사 로그)
- 실제 발급 수량은 Redis Counter로 관리
- Redis 영속성 설정(AOF/RDB) 필수

### 프로덕션 환경 적용 시 추가 고려사항
- Redis Cluster 구성 (고가용성)
- CockroachDB 노드 확장 전략
- Circuit Breaker, Rate Limiting
- 보안, 장애 대응, 모니터링 강화

### 실험 환경 제약
- 로컬 Docker 네트워크 환경 (실제 네트워크 지연 없음)
- 성능 수치는 상대적 비교용이며 절대값 아님

## 📝 라이선스

이 프로젝트는 학습 목적으로 제공됩니다.

---

**Happy Experimenting! 🚀**
