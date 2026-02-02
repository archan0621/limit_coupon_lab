package kr.co.archan.lab.limitcoupon.controller

import kr.co.archan.lab.limitcoupon.dto.CouponIssueRequest
import kr.co.archan.lab.limitcoupon.dto.CouponIssueResponse
import kr.co.archan.lab.limitcoupon.service.CouponService
import org.springframework.http.ResponseEntity
import org.springframework.web.bind.annotation.*

@RestController
@RequestMapping("/api/coupons")
class CouponController(
    private val couponService: CouponService
) {
    @PostMapping("/issue")
    fun issueCoupon(@RequestBody request: CouponIssueRequest): ResponseEntity<CouponIssueResponse> {
        return try {
            couponService.issueCoupon(request.couponId, request.userId)
            ResponseEntity.ok(CouponIssueResponse(success = true, message = "쿠폰이 발행되었습니다."))
        } catch (e: IllegalStateException) {
            // 락 획득 실패 시 429 (Too Many Requests) 반환
            if (e.message?.contains("요청이 많습니다") == true) {
                ResponseEntity.status(429)
                    .body(CouponIssueResponse(success = false, message = e.message!!))
            } else {
                ResponseEntity.badRequest()
                    .body(CouponIssueResponse(success = false, message = e.message ?: "쿠폰 발행에 실패했습니다."))
            }
        } catch (e: IllegalArgumentException) {
            ResponseEntity.badRequest()
                .body(CouponIssueResponse(success = false, message = e.message ?: "쿠폰 발행에 실패했습니다."))
        }
    }
}
