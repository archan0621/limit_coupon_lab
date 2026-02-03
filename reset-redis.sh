#!/bin/bash

echo "🔄 Redis 쿠폰 데이터 초기화 시작..."

# Docker Compose 환경에서 실행
if docker ps | grep -q "limitcoupon-app-redis"; then
    echo "📦 Docker 환경 감지됨"
    
    # 쿠폰 관련 키 삭제
    echo "🗑️  쿠폰 데이터 삭제 중..."
    docker-compose exec -T app-redis redis-cli << EOF
DEL coupon:1:issued_count
DEL coupon:1:users
SAVE
EOF
    
    echo "✅ Redis 초기화 완료!"
    echo ""
    echo "📊 현재 상태:"
    docker-compose exec -T app-redis redis-cli << EOF
GET coupon:1:issued_count
SCARD coupon:1:users
EOF
    
else
    echo "❌ Docker 컨테이너가 실행 중이 아닙니다."
    echo "💡 docker-compose up -d 를 먼저 실행하세요."
    exit 1
fi

echo ""
echo "🎯 테스트 준비 완료! k6 테스트를 실행하세요:"
echo "   k6 run k6/tps-10000.js"
