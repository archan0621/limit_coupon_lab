package kr.co.archan.lab.limitcoupon.repository

import kr.co.archan.lab.limitcoupon.domain.Coupon
import org.springframework.data.jpa.repository.JpaRepository

interface CouponRepository : JpaRepository<Coupon, Long>
