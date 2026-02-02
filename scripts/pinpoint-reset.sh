#!/bin/bash

# Pinpoint Quickstart 완전 초기화 스크립트

set -e

# 색상 정의
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================="
echo "Pinpoint APM Stack 완전 초기화"
echo "=========================================${NC}"
echo ""

# 1. 컨테이너 중지
echo -e "${YELLOW}1. 모든 컨테이너 중지 중...${NC}"
docker-compose down -v
echo -e "${GREEN}   ✅ 완료${NC}"
echo ""

# 2. 이전 볼륨 삭제
echo -e "${YELLOW}2. 이전 Pinpoint 데이터 삭제 중...${NC}"
docker volume rm limit_coupon_hbase_data 2>/dev/null && echo -e "${GREEN}   ✅ hbase_data 삭제됨${NC}" || echo -e "${YELLOW}   ⚠️  hbase_data 없음${NC}"
docker volume rm limit_coupon_zookeeper_data 2>/dev/null && echo -e "${GREEN}   ✅ zookeeper_data 삭제됨${NC}" || echo -e "${YELLOW}   ⚠️  zookeeper_data 없음${NC}"
docker volume rm limit_coupon_pinpoint_data 2>/dev/null && echo -e "${GREEN}   ✅ pinpoint_data 삭제됨${NC}" || echo -e "${YELLOW}   ⚠️  pinpoint_data 없음${NC}"
echo ""

# 3. Pinpoint 이미지 pull
echo -e "${YELLOW}3. Pinpoint 이미지 다운로드 중...${NC}"
docker-compose pull zoo1 pinpoint-hbase pinpoint-redis pinpoint-collector pinpoint-web
echo -e "${GREEN}   ✅ 완료${NC}"
echo ""

# 4. Pinpoint 서비스 시작 (단계별)
echo -e "${YELLOW}4. Zookeeper 시작 중...${NC}"
docker-compose up -d zoo1
sleep 10
echo -e "${GREEN}   ✅ Zookeeper 시작됨${NC}"
echo ""

echo -e "${YELLOW}5. HBase 시작 중...${NC}"
docker-compose up -d pinpoint-hbase
echo -e "${GREEN}   ✅ HBase 시작 중 (백그라운드)${NC}"
echo ""

echo -e "${YELLOW}6. Redis 시작 중...${NC}"
docker-compose up -d pinpoint-redis
echo -e "${GREEN}   ✅ Redis 시작됨${NC}"
echo ""

# 7. HBase 초기화 대기
echo -e "${YELLOW}7. HBase 초기화 대기 중 (120초)...${NC}"
echo -e "   ${YELLOW}다른 터미널에서 로그 확인: docker-compose logs -f pinpoint-hbase${NC}"
for i in {1..120}; do
    echo -n "."
    sleep 1
    if [ $((i % 30)) -eq 0 ]; then
        echo -n " $i초"
    fi
done
echo ""
echo -e "${GREEN}   ✅ 대기 완료${NC}"
echo ""

# 8. Collector, Web 시작
echo -e "${YELLOW}8. Collector, Web 시작 중...${NC}"
docker-compose up -d pinpoint-collector pinpoint-web
echo -e "${GREEN}   ✅ Collector, Web 시작됨${NC}"
echo ""

# 9. Web 초기화 대기
echo -e "${YELLOW}9. Pinpoint Web 초기화 대기 중 (60초)...${NC}"
for i in {1..60}; do
    echo -n "."
    sleep 1
    if [ $((i % 15)) -eq 0 ]; then
        echo -n " $i초"
    fi
done
echo ""
echo -e "${GREEN}   ✅ 대기 완료${NC}"
echo ""

# 10. Pinpoint 상태 확인
echo -e "${YELLOW}10. Pinpoint 상태 확인 중...${NC}"
ZK_STATUS=$(echo ruok | nc localhost 2181 2>/dev/null || echo "fail")
WEB_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8079 2>/dev/null || echo "000")

if [ "$ZK_STATUS" = "imok" ]; then
    echo -e "${GREEN}   ✅ Zookeeper: 정상${NC}"
else
    echo -e "${RED}   ❌ Zookeeper: 응답 없음${NC}"
fi

if [ "$WEB_STATUS" = "200" ]; then
    echo -e "${GREEN}   ✅ Pinpoint Web: 정상 (HTTP $WEB_STATUS)${NC}"
else
    echo -e "${RED}   ❌ Pinpoint Web: 응답 없음 (HTTP $WEB_STATUS)${NC}"
    echo -e "${YELLOW}   ⚠️  추가 대기가 필요할 수 있습니다.${NC}"
fi
echo ""

# 11. 나머지 서비스 시작
echo -e "${YELLOW}11. 나머지 서비스 시작 중...${NC}"
docker-compose up -d
echo -e "${GREEN}   ✅ 모든 서비스 시작됨${NC}"
echo ""

# 12. 서비스 상태 확인
echo -e "${YELLOW}12. 서비스 상태 확인 중...${NC}"
sleep 5
docker-compose ps
echo ""

# 13. 완료
echo -e "${GREEN}========================================="
echo "✅ 초기화 완료!"
echo "=========================================${NC}"
echo ""
echo -e "${YELLOW}📊 접속 URL:${NC}"
echo "  - Pinpoint Web: http://localhost:8079"
echo "  - HBase Master UI: http://localhost:16010"
echo "  - Application: http://localhost:8080"
echo "  - Grafana: http://localhost:3000"
echo ""
echo -e "${YELLOW}📝 다음 단계:${NC}"
echo "  1. Pinpoint Web 로그: docker-compose logs -f pinpoint-web"
echo "  2. HBase 로그: docker-compose logs -f pinpoint-hbase"
echo "  3. Collector 로그: docker-compose logs -f pinpoint-collector"
echo "  4. App 로그: docker-compose logs -f app"
echo ""
echo -e "${YELLOW}🎯 검증:${NC}"
echo "  1. Zookeeper: echo ruok | nc localhost 2181"
echo "  2. Web UI: open http://localhost:8079"
echo "  3. 트래픽 생성 후 1~2분 뒤 Call Tree 확인"
echo ""
echo -e "${YELLOW}⏰ 주의:${NC}"
echo "  - Applications 메뉴에서 coupon-service 찾기"
echo "  - Inspector → Transaction 탭에서 Call Tree 확인"
echo ""
