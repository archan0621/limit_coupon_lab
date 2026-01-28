package kr.co.archan.lab.limitcoupon.repository

import kr.co.archan.lab.limitcoupon.domain.CouponIssue
import org.springframework.data.jpa.repository.JpaRepository

interface CouponIssueRepository : JpaRepository<CouponIssue, Long> {
    fun existsByCouponIdAndUserId(couponId: Long, userId: Long): Boolean
}
