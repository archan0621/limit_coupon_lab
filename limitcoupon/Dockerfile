# 빌드 스테이지
FROM gradle:8-jdk21 AS build
WORKDIR /app
COPY build.gradle settings.gradle ./
COPY gradle ./gradle
COPY src ./src
RUN gradle build -x test --no-daemon

# 실행 스테이지
FROM eclipse-temurin:21-jre
WORKDIR /app

# Pinpoint Agent 다운로드 및 설치
# 안정 버전 2.5.4 사용
RUN apt-get update && apt-get install -y wget && \
    mkdir -p /pinpoint-agent && \
    wget -O /tmp/pinpoint-agent.tar.gz https://github.com/pinpoint-apm/pinpoint/releases/download/v2.5.4/pinpoint-agent-2.5.4.tar.gz && \
    tar -xzf /tmp/pinpoint-agent.tar.gz -C /pinpoint-agent --strip-components=1 && \
    rm /tmp/pinpoint-agent.tar.gz && \
    apt-get remove -y wget && apt-get clean && rm -rf /var/lib/apt/lists/*

COPY --from=build /app/build/libs/*.jar app.jar

# JVM 옵션 및 Spring 프로파일 설정  
ENV SPRING_PROFILES_ACTIVE=docker
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75 -XX:InitialRAMPercentage=75"

EXPOSE 8080
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
