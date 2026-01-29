package kr.co.archan.lab.limitcoupon.service

import kr.co.archan.lab.limitcoupon.domain.CouponIssue
import kr.co.archan.lab.limitcoupon.repository.CouponIssueRepository
import kr.co.archan.lab.limitcoupon.repository.CouponRepository
import org.springframework.orm.ObjectOptimisticLockingFailureException
import org.springframework.stereotype.Service
import org.springframework.transaction.annotation.Transactional

@Service
class CouponService(
    private val couponRepository: CouponRepository,
    private val couponIssueRepository: CouponIssueRepository
) {
    @Transactional
    fun issueCoupon(couponId: Long, userId: Long) {
        // 중복 발행 체크
        if (couponIssueRepository.existsByCouponIdAndUserId(couponId, userId)) {
            throw IllegalStateException("이미 발행된 쿠폰입니다.")
        }

        // 낙관적 락으로 쿠폰 조회 (동시성 제어)
        val coupon = couponRepository.findById(couponId)
            .orElseThrow { IllegalArgumentException("쿠폰을 찾을 수 없습니다.") }

        // 쿠폰 발행 가능 여부 확인 및 발행
        coupon.issue()

        try {
            // 발행 이력 저장
            val couponIssue = CouponIssue(coupon = coupon, userId = userId)
            couponIssueRepository.save(couponIssue)
        } catch (e: ObjectOptimisticLockingFailureException) {
            // 낙관적 락 충돌 발생 시 예외를 다시 던져서 재시도 가능하도록 함
            throw e
        }
    }
}
