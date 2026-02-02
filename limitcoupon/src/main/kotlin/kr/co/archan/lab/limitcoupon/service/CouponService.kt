package kr.co.archan.lab.limitcoupon.service

import kr.co.archan.lab.limitcoupon.domain.CouponIssue
import kr.co.archan.lab.limitcoupon.repository.CouponIssueRepository
import kr.co.archan.lab.limitcoupon.repository.CouponRepository
import org.redisson.api.RedissonClient
import org.springframework.data.repository.findByIdOrNull
import org.springframework.stereotype.Service
import org.springframework.transaction.support.TransactionTemplate
import java.util.concurrent.TimeUnit

@Service
class CouponService(
    private val couponRepository: CouponRepository,
    private val couponIssueRepository: CouponIssueRepository,
    private val redissonClient: RedissonClient,
    private val transactionTemplate: TransactionTemplate
) {
    companion object {
        private const val LOCK_WAIT_TIME_MS = 100L
        private const val LOCK_LEASE_TIME_MS = 1000L
    }

    fun issueCoupon(couponId: Long, userId: Long) {
        val lockKey = "coupon:lock:$couponId"
        val lock = redissonClient.getLock(lockKey)

        try {
            // 1. 락 획득 시도 (800ms 대기, 1초 후 자동 해제)
            val acquired = lock.tryLock(LOCK_WAIT_TIME_MS, LOCK_LEASE_TIME_MS, TimeUnit.MILLISECONDS)
            
            if (!acquired) {
                // 락 획득 실패 시 즉시 예외 throw (클라이언트에서 재시도)
                throw IllegalStateException("쿠폰 발행 요청이 많습니다. 잠시 후 다시 시도해주세요.")
            }

            // 2. 락 획득 성공 후 트랜잭션 시작
            transactionTemplate.executeWithoutResult { _ ->
                // 중복 발행 체크
                if (couponIssueRepository.existsByCouponIdAndUserId(couponId, userId)) {
                    throw IllegalStateException("이미 발행된 쿠폰입니다.")
                }

                // 쿠폰 조회
                val coupon = couponRepository.findByIdOrNull(couponId)
                    ?: throw IllegalArgumentException("쿠폰을 찾을 수 없습니다.")

                // 쿠폰 발행 가능 여부 확인 및 발행
                coupon.issue()

                // 발행 이력 저장
                val couponIssue = CouponIssue(coupon = coupon, userId = userId)
                couponIssueRepository.save(couponIssue)
            }
            // 트랜잭션 커밋 완료 후 finally 블록으로 이동
            
        } finally {
            // 3. 트랜잭션 완료 후 락 해제 (커밋/롤백과 동기화)
            if (lock.isHeldByCurrentThread) {
                lock.unlock()
            }
        }
    }
}
