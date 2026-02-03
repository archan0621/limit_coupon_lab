package kr.co.archan.lab.limitcoupon.domain

import jakarta.persistence.*
import java.time.LocalDateTime

/**
 * 쿠폰 발급 이력
 * CockroachDB 샤딩: (coupon_id, user_id) 복합 PK로 자동 분산
 */
@Entity
@Table(name = "coupon_issue")
@IdClass(CouponIssueId::class)
class CouponIssue(
    @Id
    @Column(name = "coupon_id", nullable = false)
    var couponId: Long = 0L,

    @Id
    @Column(name = "user_id", nullable = false)
    var userId: Long = 0L,

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "coupon_id", insertable = false, updatable = false)
    var coupon: Coupon? = null,

    @Column(name = "issued_at")
    var issuedAt: LocalDateTime = LocalDateTime.now()
) {
    constructor(coupon: Coupon, userId: Long) : this(
        couponId = coupon.id,
        userId = userId,
        coupon = coupon
    )
}
