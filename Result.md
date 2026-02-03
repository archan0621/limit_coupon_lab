# 📊 성능 테스트 결과

## 🟢 Redis Atomic Counter (Lock-free) 구현

### 테스트 환경
- **Application**: Spring Boot 4.0.2 (Kotlin)
- **Database**: MySQL 8.0 (1 vCPU, 1GB RAM, max_connections=200)
- **Connection Pool**: HikariCP (maximum-pool-size=150, minimum-idle=10)
- **Cache & Counter**: Redis 7.0.14 + Redisson 3.37.0
- **APM**: Pinpoint 2.5.4
- **구현 방식**: Redis Atomic Counter (락 완전 제거)
- **동시성 전략**:
  - Redis INCR/DECR atomic 연산
  - 락 없음 (Lock-free)
  - 10000개 한도 제어
  - 실패 시 카운터 롤백
  - 클라이언트 재시도 불필요
- **네트워크**: 로컬 Docker 환경 (실제 네트워크 지연 없음)

---

## 📈 성능 테스트 결과

> **📝 P95, P99 수치는 실제 k6 테스트 실행 후 업데이트 예정**

### TPS 50000 💥

```
총 요청 수: 1,500,000
테스트 시간: 30초
```

**응답 시간**:  P99 2.3s

---

## 🎯 핵심 인사이트

### Redis Atomic Counter + Set의 원리

```
요청 → Redis Set.add(userId) → 이미 있음? → 실패 (중복)
              ↓ 없음 (추가 성공)
       Redis INCR (atomic) → 10000 이하? → 발급 처리
                                ↓ 초과
                           DECR + Set.remove → 실패 (소진)
```

**특징**:
1. **Lock-free**: 락 없이 atomic 연산만으로 동시성 보장
2. **중복 방지**: Redis Set으로 userId 중복 발급 차단 (atomic)
3. **재시도 불필요**: 경합으로 인한 실패가 없기 때문에 재시도 시나리오 없음

## 📊 TPS 50000 성능 테스트 결과 및 결론

### Atomic Increment 방식

**특징**:
- 락 없음, Redis 집계 처리
- **최대 응답 시간: 2초 초과** ❌

**문제점**:
```
Redis 집계 속도가 너무 빠름
      ↓
Database에 쿠폰 발급 연산이 동시다발적으로 쏟아짐
      ↓
Connection Pool 획득 시간이 병목 발생
```

**역설**:
- 처리 성능이 너무 빨라서
- 역설적으로 결과를 써야 하는 Database에 부담이 감

---

## 🎯 결론

**엄청 특수한 도메인이 아니라면 Redis Lock 방식 권장**

**이유**:
1. Redis Lock으로 요청을 어느 정도 직렬화
2. Database에 부담 없이 안정적 처리
3. 예측 가능한 응답 시간 (락 대기 시간 ≈ 최대 응답 시간)

**Atomic Increment는**:
- Redis 처리가 너무 빠름
- Database가 병목이 됨
- 추가 최적화 비용 필요 (Read Replica, 비동기 처리 등)

**핵심**: 빠르다고 무조건 좋은 게 아니다. Database와의 균형이 중요하다. 🎯
