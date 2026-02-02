#!/bin/bash

# 로컬 환경에서 Pinpoint Agent와 함께 애플리케이션을 실행하는 스크립트

set -e

# 색상 정의
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}======================================"
echo "Pinpoint APM 로컬 실행 스크립트"
echo "======================================${NC}"
echo ""

# Pinpoint Agent 다운로드 경로
PINPOINT_AGENT_DIR="$HOME/.pinpoint-agent"
PINPOINT_AGENT_VERSION="2.5.4"

# Pinpoint Agent가 없으면 다운로드
if [ ! -d "$PINPOINT_AGENT_DIR" ]; then
    echo -e "${YELLOW}📦 Pinpoint Agent를 다운로드합니다...${NC}"
    mkdir -p "$PINPOINT_AGENT_DIR"
    cd "$PINPOINT_AGENT_DIR"
    wget "https://github.com/pinpoint-apm/pinpoint/releases/download/v${PINPOINT_AGENT_VERSION}/pinpoint-agent-${PINPOINT_AGENT_VERSION}.tar.gz"
    tar -xzf "pinpoint-agent-${PINPOINT_AGENT_VERSION}.tar.gz"
    rm "pinpoint-agent-${PINPOINT_AGENT_VERSION}.tar.gz"
    cd -
    echo -e "${GREEN}✅ 다운로드 완료: $PINPOINT_AGENT_DIR${NC}"
else
    echo -e "${GREEN}✅ Pinpoint Agent 발견: $PINPOINT_AGENT_DIR${NC}"
fi

echo ""

# 애플리케이션 JAR 확인
APP_JAR="limitcoupon/build/libs/limitcoupon-0.0.1-SNAPSHOT.jar"

if [ ! -f "$APP_JAR" ]; then
    echo -e "${YELLOW}📦 애플리케이션을 빌드합니다...${NC}"
    cd limitcoupon
    ./gradlew clean build -x test
    cd ..
    echo -e "${GREEN}✅ 빌드 완료${NC}"
else
    echo -e "${GREEN}✅ 애플리케이션 JAR 발견: $APP_JAR${NC}"
fi

echo ""

# Pinpoint 설정 확인
PINPOINT_CONFIG="$PINPOINT_AGENT_DIR/pinpoint-root.config"
if [ -f "$PINPOINT_CONFIG" ]; then
    echo -e "${YELLOW}📝 Pinpoint 설정 업데이트 중...${NC}"
    # Collector IP를 localhost로 설정
    sed -i.bak 's/profiler.transport.grpc.agent.collector.ip=.*/profiler.transport.grpc.agent.collector.ip=localhost/' "$PINPOINT_CONFIG"
    sed -i.bak 's/profiler.transport.grpc.stat.collector.ip=.*/profiler.transport.grpc.stat.collector.ip=localhost/' "$PINPOINT_CONFIG"
    sed -i.bak 's/profiler.transport.grpc.span.collector.ip=.*/profiler.transport.grpc.span.collector.ip=localhost/' "$PINPOINT_CONFIG"
    echo -e "${GREEN}✅ 설정 완료${NC}"
fi

echo ""
echo -e "${GREEN}======================================"
echo "🚀 애플리케이션 시작 중..."
echo "======================================${NC}"
echo ""

# Pinpoint 설정
AGENT_ID=${PINPOINT_AGENT_ID:-$(hostname)-local}
APP_NAME=${PINPOINT_APP_NAME:-coupon-service}
COLLECTOR_IP=${PINPOINT_COLLECTOR_IP:-localhost}
SAMPLING_RATE=${PINPOINT_SAMPLING_RATE:-100}

echo -e "${YELLOW}📋 Pinpoint 설정:${NC}"
echo "  - Agent ID: $AGENT_ID"
echo "  - Application Name: $APP_NAME"
echo "  - Collector IP: $COLLECTOR_IP"
echo "  - Sampling Rate: $SAMPLING_RATE%"
echo ""

# 애플리케이션 실행
java \
  -javaagent:$PINPOINT_AGENT_DIR/pinpoint-bootstrap.jar \
  -Dpinpoint.agentId=$AGENT_ID \
  -Dpinpoint.applicationName=$APP_NAME \
  -Dpinpoint.profiler.profiles.active=release \
  -Dpinpoint.collector.grpc.agent.ip=$COLLECTOR_IP \
  -Dpinpoint.collector.grpc.agent.port=9991 \
  -Dpinpoint.collector.grpc.stat.ip=$COLLECTOR_IP \
  -Dpinpoint.collector.grpc.stat.port=9992 \
  -Dpinpoint.collector.grpc.span.ip=$COLLECTOR_IP \
  -Dpinpoint.collector.grpc.span.port=9993 \
  -Dpinpoint.profiler.sampling.type=PERCENT \
  -Dpinpoint.profiler.sampling.percent.sampling-rate=$SAMPLING_RATE \
  -Dpinpoint.profiler.jdbc.tracesqlbindvalue=true \
  -XX:MaxRAMPercentage=75 \
  -XX:InitialRAMPercentage=75 \
  -jar "$APP_JAR"
