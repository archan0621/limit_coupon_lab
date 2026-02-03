package kr.co.archan.lab.limitcoupon.service

import kr.co.archan.lab.limitcoupon.domain.CouponIssue
import kr.co.archan.lab.limitcoupon.repository.CouponIssueRepository
import org.redisson.api.RedissonClient
import org.springframework.stereotype.Service
import org.springframework.transaction.support.TransactionTemplate

@Service
class CouponService(
    private val couponIssueRepository: CouponIssueRepository,
    private val redissonClient: RedissonClient,
    private val transactionTemplate: TransactionTemplate
) {
    companion object {
        private const val MAX_COUPON_COUNT = 10000L
    }

    fun issueCoupon(couponId: Long, userId: Long) {
        val userSetKey = "coupon:$couponId:users"
        val counterKey = "coupon:$couponId:issued_count"
        
        val userSet = redissonClient.getSet<Long>(userSetKey)
        val counter = redissonClient.getAtomicLong(counterKey)

        // 1. Redis Set에 userId 추가 (atomic, 이미 있으면 false 반환)
        val added = userSet.add(userId)
        
        if (!added) {
            throw IllegalStateException("이미 발급받은 쿠폰입니다.")
        }

        try {
            // 2. Redis Atomic Counter로 발급 가능 여부 체크
            val currentCount = counter.incrementAndGet()

            if (currentCount > MAX_COUPON_COUNT) {
                // 한도 초과 시 롤백
                counter.decrementAndGet()
                userSet.remove(userId)
                throw IllegalStateException("쿠폰이 모두 소진되었습니다.")
            }

            try {
                // 3. 트랜잭션 시작 (락 없이 빠른 처리)
                transactionTemplate.executeWithoutResult { _ ->
                    // 발행 이력만 저장 (couponId 바로 사용, DB 조회 없음)
                    val couponIssue = CouponIssue(
                        couponId = couponId,
                        userId = userId
                    )
                    couponIssueRepository.save(couponIssue)
                }
            } catch (e: Exception) {
                // 4. DB 저장 실패 시 Redis 카운터 & Set 롤백
                counter.decrementAndGet()
                userSet.remove(userId)
                throw e
            }
        } catch (e: Exception) {
            // Set 추가는 성공했지만 이후 실패 시 롤백
            if (e !is IllegalStateException || !e.message!!.contains("이미 발급")) {
                userSet.remove(userId)
            }
            throw e
        }
    }
}
