package kr.co.archan.lab.limitcoupon.domain

import jakarta.persistence.*
import java.time.LocalDateTime

@Entity
@Table(name = "coupon_issue", uniqueConstraints = [UniqueConstraint(columnNames = ["coupon_id", "user_id"])])
class CouponIssue(
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    val id: Long = 0L,

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "coupon_id", nullable = false)
    var coupon: Coupon = Coupon(),

    @Column(name = "user_id", nullable = false)
    var userId: Long = 0L,

    @Column(name = "issued_at")
    var issuedAt: LocalDateTime = LocalDateTime.now()
)
