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
    var updatedAt: LocalDateTime = LocalDateTime.now(),

    @Version
    @Column(nullable = false)
    var version: Long = 0L
) {

    fun isAvailable(): Boolean {
        return issuedQuantity < totalQuantity
    }

    fun issue() {
        if (!isAvailable()) {
            throw IllegalStateException("쿠폰이 모두 소진되었습니다.")
        }
        issuedQuantity++
    }
}
