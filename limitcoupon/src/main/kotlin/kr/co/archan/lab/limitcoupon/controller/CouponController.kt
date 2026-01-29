package kr.co.archan.lab.limitcoupon.controller

import kr.co.archan.lab.limitcoupon.dto.CouponIssueRequest
import kr.co.archan.lab.limitcoupon.dto.CouponIssueResponse
import kr.co.archan.lab.limitcoupon.service.CouponService
import org.springframework.http.HttpStatus
import org.springframework.http.ResponseEntity
import org.springframework.orm.ObjectOptimisticLockingFailureException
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
            ResponseEntity.badRequest()
                .body(CouponIssueResponse(success = false, message = e.message ?: "쿠폰 발행에 실패했습니다."))
        } catch (e: IllegalArgumentException) {
            ResponseEntity.badRequest()
                .body(CouponIssueResponse(success = false, message = e.message ?: "쿠폰 발행에 실패했습니다."))
        } catch (e: ObjectOptimisticLockingFailureException) {
            // 낙관적 락 충돌 시 409 Conflict 반환 (클라이언트가 재시도할 수 있도록)
            ResponseEntity.status(HttpStatus.CONFLICT)
                .body(CouponIssueResponse(success = false, message = "동시성 충돌이 발생했습니다. 다시 시도해주세요."))
        }
    }
}
