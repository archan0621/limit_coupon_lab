-- 초기 쿠폰 데이터 생성 (CockroachDB: ID를 명시적으로 1로 지정)
INSERT INTO coupon (id, name, total_quantity, issued_quantity) VALUES (1, '선착순 쿠폰', 10000, 0);
