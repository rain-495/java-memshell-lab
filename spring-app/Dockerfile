# Spring Boot 内存马靶场
# 用于复现 SpringMVC Controller / Interceptor 内存马
# 单阶段构建：用 maven 镜像编译并直接运行，避免 openjdk:8-jre 已下架的问题
FROM maven:3.8-openjdk-8 AS build
WORKDIR /app
COPY spring-app/pom.xml .
RUN mvn -q -DskipTests dependency:resolve
COPY spring-app/src ./src
RUN mvn -q -DskipTests package

WORKDIR /app
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app/target/spring-memshell-app-1.0.0.jar"]
