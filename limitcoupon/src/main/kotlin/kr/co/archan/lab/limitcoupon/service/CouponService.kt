package kr.co.archan.lab.limitcoupon.service

import kr.co.archan.lab.limitcoupon.domain.CouponIssue
import kr.co.archan.lab.limitcoupon.repository.CouponIssueRepository
import kr.co.archan.lab.limitcoupon.repository.CouponRepository
import org.apache.skywalking.apm.toolkit.trace.Trace
import org.springframework.stereotype.Service
import org.springframework.transaction.PlatformTransactionManager
import org.springframework.transaction.TransactionDefinition
import org.springframework.transaction.support.DefaultTransactionDefinition
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.TimeUnit
import java.util.concurrent.locks.ReentrantLock

@Service
class CouponService(
    private val couponRepository: CouponRepository,
    private val couponIssueRepository: CouponIssueRepository,
    private val transactionManager: PlatformTransactionManager
) {
    // 쿠폰별 락 관리 (동일 쿠폰에 대한 동시성 제어)
    private val locks = ConcurrentHashMap<Long, ReentrantLock>()
    private val lockTimeoutMs = 800L

    @Trace
    fun issueCoupon(couponId: Long, userId: Long) {
        // 쿠폰별 락 획득 (800ms 타임아웃)
        val lock = locks.computeIfAbsent(couponId) { ReentrantLock() }
        val lockAcquired = lock.tryLock(lockTimeoutMs, TimeUnit.MILLISECONDS)
        
        if (!lockAcquired) {
            throw ConcurrentModificationException("쿠폰 발행 경합이 발생했습니다. 잠시 후 다시 시도해주세요.")
        }

        // 트랜잭션 정의 생성
        val transactionDefinition = DefaultTransactionDefinition().apply {
            isolationLevel = TransactionDefinition.ISOLATION_READ_COMMITTED
            propagationBehavior = TransactionDefinition.PROPAGATION_REQUIRED
        }

        // 트랜잭션 시작
        val transactionStatus = transactionManager.getTransaction(transactionDefinition)

        try {
            // 중복 발행 체크 (락 내부, 트랜잭션 내부에서 체크)
            if (couponIssueRepository.existsByCouponIdAndUserId(couponId, userId)) {
                throw IllegalStateException("이미 발행된 쿠폰입니다.")
            }

            // 쿠폰 조회
            val coupon = couponRepository.findById(couponId)
                .orElseThrow { IllegalArgumentException("쿠폰을 찾을 수 없습니다.") }

            // 쿠폰 발행 가능 여부 확인 및 발행
            coupon.issue()

            // 발행 이력 저장
            val couponIssue = CouponIssue(coupon = coupon, userId = userId)
            couponIssueRepository.save(couponIssue)

            // 트랜잭션 커밋
            transactionManager.commit(transactionStatus)
            
            // 커밋 완료 후 락 해제
            lock.unlock()
        } catch (e: Exception) {
            // 예외 발생 시 롤백
            transactionManager.rollback(transactionStatus)
            // 롤백 후 락 해제
            lock.unlock()
            throw e
        }
    }
}
