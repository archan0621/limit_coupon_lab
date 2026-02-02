#!/bin/bash

# Pinpoint APM 설정을 검증하는 스크립트

set -e

# 색상 정의
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}======================================"
echo "Pinpoint APM 검증 스크립트"
echo "======================================${NC}"
echo ""

# 1. HBase 상태 확인
echo -e "${YELLOW}📊 1. HBase 상태 확인...${NC}"
if docker-compose exec -T pinpoint-hbase hbase shell <<< "status" 2>/dev/null | grep -q "1 active master"; then
    echo -e "${GREEN}   ✅ HBase: Running${NC}"
else
    echo -e "${RED}   ❌ HBase: 연결 실패 (초기화 중일 수 있음)${NC}"
fi
echo ""

# 2. Pinpoint Collector 상태 확인
echo -e "${YELLOW}📊 2. Pinpoint Collector 상태 확인...${NC}"
COLLECTOR_STATUS=$(docker-compose logs pinpoint-collector 2>/dev/null | grep -c "Started PinpointCollectorApp" || echo "0")
if [ "$COLLECTOR_STATUS" -gt 0 ]; then
    echo -e "${GREEN}   ✅ Collector: Running${NC}"
else
    echo -e "${RED}   ❌ Collector: 시작 로그 없음${NC}"
fi
echo ""

# 3. Pinpoint Web 상태 확인
echo -e "${YELLOW}📊 3. Pinpoint Web 상태 확인...${NC}"
WEB_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8079 2>/dev/null || echo "000")
if [ "$WEB_STATUS" = "200" ] || [ "$WEB_STATUS" = "302" ]; then
    echo -e "${GREEN}   ✅ Web UI: $WEB_STATUS${NC}"
else
    echo -e "${RED}   ❌ Web UI: 연결 실패 (http_code: $WEB_STATUS)${NC}"
fi
echo ""

# 4. 애플리케이션 상태 확인
echo -e "${YELLOW}📊 4. 애플리케이션 상태 확인...${NC}"
APP_STATUS=$(curl -s http://localhost:8080/actuator/health 2>/dev/null | grep -o '"status":"[^"]*"' | cut -d'"' -f4)
if [ "$APP_STATUS" = "UP" ]; then
    echo -e "${GREEN}   ✅ Application: UP${NC}"
else
    echo -e "${RED}   ❌ Application: 연결 실패${NC}"
fi
echo ""

# 5. Pinpoint Agent 연결 확인
echo -e "${YELLOW}📊 5. Pinpoint Agent 연결 확인...${NC}"
AGENT_LOG=$(docker-compose logs app 2>/dev/null | grep -c "pinpoint" || echo "0")
if [ "$AGENT_LOG" -gt 0 ]; then
    echo -e "${GREEN}   ✅ Agent: Pinpoint 관련 로그 발견${NC}"
    docker-compose logs app 2>/dev/null | grep "pinpoint" | tail -3 | sed 's/^/      /'
else
    echo -e "${RED}   ⚠️  Agent: Pinpoint 로그 없음${NC}"
fi
echo ""

# 6. 테스트 트래픽 생성
echo -e "${YELLOW}🚀 6. 테스트 트래픽 생성 중...${NC}"
SUCCESS_COUNT=0
for i in {1..10}; do
    RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" -X POST http://localhost:8080/api/coupons/issue \
        -H "Content-Type: application/json" \
        -d "{\"userId\": $i, \"couponId\": 1}" 2>/dev/null || echo "000")
    if [ "$RESPONSE" = "200" ] || [ "$RESPONSE" = "201" ]; then
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    fi
    echo -n "."
done
echo ""
echo -e "${GREEN}   ✅ ${SUCCESS_COUNT}/10 요청 성공${NC}"
echo ""

# 7. HBase 테이블 확인
echo -e "${YELLOW}📊 7. HBase 테이블 확인 (데이터 수집 여부)...${NC}"
sleep 3  # 데이터 저장 대기
HBASE_TABLES=$(docker-compose exec -T pinpoint-hbase hbase shell <<< "list" 2>/dev/null | grep -c "AgentInfo\|AgentStatV2\|ApplicationTraceIndex" || echo "0")
if [ "$HBASE_TABLES" -gt 0 ]; then
    echo -e "${GREEN}   ✅ HBase 테이블: 정상 생성됨${NC}"
    docker-compose exec -T pinpoint-hbase hbase shell <<< "list" 2>/dev/null | grep "Agent\|Application" | head -5 | sed 's/^/      /'
else
    echo -e "${RED}   ⚠️  HBase 테이블: 아직 생성되지 않음${NC}"
fi
echo ""

# 8. 접속 URL 안내
echo -e "${GREEN}======================================"
echo "✅ 검증 완료!"
echo "======================================${NC}"
echo ""
echo -e "${YELLOW}📊 모니터링 URL:${NC}"
echo "  - Pinpoint Web: http://localhost:8079"
echo "  - Application: http://localhost:8080"
echo ""
echo -e "${YELLOW}💡 다음 단계:${NC}"
echo "  1. Pinpoint Web에 접속하세요: http://localhost:8079"
echo "  2. 상단에서 'coupon-service' 선택"
echo "  3. Scatter Chart에서 점들 드래그 선택"
echo "  4. Call Tree 탭에서 메서드 흐름 확인"
echo ""
echo -e "${YELLOW}⏰ 주의:${NC}"
echo "  - 처음 실행 시 데이터가 Pinpoint에 나타나기까지 1~2분 소요될 수 있습니다."
echo "  - 애플리케이션이 안 보이면 트래픽을 더 생성해보세요."
echo ""
echo -e "${GREEN}======================================"
echo ""
