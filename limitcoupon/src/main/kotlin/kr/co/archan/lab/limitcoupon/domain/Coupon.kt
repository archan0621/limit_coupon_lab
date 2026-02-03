package kr.co.archan.lab.limitcoupon.domain

import jakarta.persistence.*
import java.time.LocalDateTime

@Entity
@Table(name = "coupon")
class Coupon(
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    val id: Long = 0L,

    @Column(nullable = false)
    var name: String = "",

    @Column(name = "total_quantity", nullable = false)
    var totalQuantity: Int = 0,

    @Column(name = "issued_quantity", nullable = false)
    var issuedQuantity: Int = 0,

    @Column(name = "created_at")
    var createdAt: LocalDateTime = LocalDateTime.now(),

    @Column(name = "updated_at")
    var updatedAt: LocalDateTime = LocalDateTime.now()
) {

    // ⚠️ DEPRECATED: Redis Atomic Counter 방식에서는 사용하지 않음
    // issuedQuantity는 Redis가 단일 진실 소스로 관리
    // DB의 이 필드는 더 이상 업데이트되지 않음
    @Deprecated("Use Redis Counter instead", ReplaceWith(""))
    fun isAvailable(): Boolean {
        return issuedQuantity < totalQuantity
    }

    // ⚠️ DEPRECATED: Redis Atomic Counter 방식에서는 사용하지 않음
    // 발급 개수는 Redis에서 관리: GET coupon:$couponId:issued_count
    @Deprecated("Use Redis Counter instead", ReplaceWith(""))
    fun issue() {
        if (!isAvailable()) {
            throw IllegalStateException("쿠폰이 모두 소진되었습니다.")
        }
        issuedQuantity++
    }
}
