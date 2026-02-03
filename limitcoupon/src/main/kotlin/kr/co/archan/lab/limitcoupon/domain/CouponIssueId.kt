package kr.co.archan.lab.limitcoupon.domain

import java.io.Serializable

/**
 * CouponIssue 복합 PK
 * CockroachDB 샤딩을 위한 복합키: (coupon_id, user_id)
 */
data class CouponIssueId(
    var couponId: Long = 0L,
    var userId: Long = 0L
) : Serializable {
    companion object {
        private const val serialVersionUID = 1L
    }
}
