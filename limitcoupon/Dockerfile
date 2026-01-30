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

# SkyWalking Agent 다운로드
RUN apt-get update && apt-get install -y wget && \
    wget https://archive.apache.org/dist/skywalking/java-agent/9.1.0/apache-skywalking-java-agent-9.1.0.tgz && \
    tar -xzf apache-skywalking-java-agent-9.1.0.tgz && \
    rm apache-skywalking-java-agent-9.1.0.tgz && \
    apt-get remove -y wget && apt-get clean && rm -rf /var/lib/apt/lists/*

COPY --from=build /app/build/libs/*.jar app.jar
COPY skywalking-agent.config /app/skywalking-agent.config

# JVM 옵션 및 Spring 프로파일 설정  
ENV SPRING_PROFILES_ACTIVE=docker
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75 -XX:InitialRAMPercentage=75 -javaagent:/app/skywalking-agent/skywalking-agent.jar -Dskywalking_config=/app/skywalking-agent.config"

EXPOSE 8080
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
