-- 낙관적 락을 위한 version 컬럼 추가
ALTER TABLE coupon ADD COLUMN version BIGINT NOT NULL DEFAULT 0;
