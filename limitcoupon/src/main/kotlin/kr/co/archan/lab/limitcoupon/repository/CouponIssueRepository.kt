package kr.co.archan.lab.limitcoupon.repository

import kr.co.archan.lab.limitcoupon.domain.CouponIssue
import kr.co.archan.lab.limitcoupon.domain.CouponIssueId
import org.springframework.data.jpa.repository.JpaRepository

/**
 * CouponIssue Repository - 복합 PK (CouponIssueId) 사용
 */
interface CouponIssueRepository : JpaRepository<CouponIssue, CouponIssueId> {
    fun existsByCouponIdAndUserId(couponId: Long, userId: Long): Boolean
}
