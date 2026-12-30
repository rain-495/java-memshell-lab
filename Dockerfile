# 内存马学习靶场 - 基于 Tomcat 9 (JDK 8)
# 该镜像集成了漏洞入口 + 内存马 payload + 检测工具
FROM tomcat:9.0-jdk8-temurin

LABEL maintainer="java-memshell-lab"
LABEL description="Java 内存马学习靶场 (Tomcat 9 / JDK8)"

# 安装常用检测工具
# 注意：jmap 是 JDK 自带命令（jdk 容器内已有），不是 apt 包，不能 apt install
RUN apt-get update && apt-get install -y --no-install-recommends \
        procps \
        python3 \
        curl \
        vim-tiny \
    && rm -rf /var/lib/apt/lists/*

# 设置工作目录
WORKDIR /usr/local/tomcat

# 创建 agent 与工具目录（在 compose volume 挂载前先放默认内容）
RUN mkdir -p /opt/tools /opt/agent

EXPOSE 8080
CMD ["catalina.sh", "run"]
