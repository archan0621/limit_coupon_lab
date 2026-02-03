-- CockroachDB (PostgreSQL compatible) 문법

-- 쿠폰 테이블
CREATE TABLE coupon (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    total_quantity INT NOT NULL,
    issued_quantity INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 쿠폰 발행 이력 테이블 (복합 PK로 샤딩)
CREATE TABLE coupon_issue (
    coupon_id BIGINT NOT NULL,
    user_id BIGINT NOT NULL,
    issued_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (coupon_id, user_id),  -- 복합 PK: CockroachDB가 이걸 기준으로 샤딩
    CONSTRAINT fk_coupon FOREIGN KEY (coupon_id) REFERENCES coupon(id)
);

-- 인덱스는 CockroachDB가 복합 PK 기준으로 자동 생성
