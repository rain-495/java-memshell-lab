#!/usr/bin/env python3
"""
运行时 attach 注入 Agent（agentmain 模式）
用于演示 Java Agent 型内存马：通过 attach 机制把 agent jar 注入到运行中的 Tomcat JVM。

用法（需在宿主机运行，且目标容器与本机共享 PID/或同主机）：
  python3 inject_agent.py --pid <JVM_PID> --agent /opt/agent/memshell-agent.jar

MacOS/Linux 可直接用 jattach；Windows 需 tools.jar / attach 机制。
本脚本为标准 JDK attach API 的教学封装，需在能访问目标 JVM 的环境运行。
"""
import argparse
import os
import sys

def main():
    p = argparse.ArgumentParser(description="Java Agent 内存马运行时注入")
    p.add_argument("--pid", required=True, type=int, help="目标 JVM 进程 PID")
    p.add_argument("--agent", required=True, help="agent jar 路径")
    p.add_argument("--args", default="", help="传给 agentmain 的参数")
    args = p.parse_args()

    try:
        # 尝试加载 attach API（JDK 自带 tools.jar / 现代 JDK 内置）
        from com.sun.tools.attach import VirtualMachine  # 运行在 JVM 内才能 import
        # 实际上 python 无法直接 import Java 类，这里给出 jattach 方式说明
    except Exception:
        pass

    # 跨语言实践：使用 jattach（更通用，不依赖 tools.jar）
    print("[*] Python 无法直接调用 JVM attach API，改用 jattach 方式：")
    print()
    print("    # 1. 找到目标 JVM 的 PID（容器内）")
    print("    docker exec java-memshell-lab jps -l")
    print()
    print("    # 2. 使用 jattach 加载 agent（同主机）")
    print(f"    jattach {args.pid} load instrument false {args.agent}={args.args}")
    print()
    print("    # 3. 或使用 JDK 自带 attach（在 JVM 内执行）")
    print(f"""    // 编写一个 Attacher.java:
    import com.sun.tools.attach.*;
    public class Attacher {{
        public static void main(String[] a) throws Exception {{
            VirtualMachine vm = VirtualMachine.attach("{args.pid}");
            vm.loadAgent("{args.agent}", "{args.args}");
            vm.detach();
            System.out.println("agent loaded");
        }}
    }}""")
    print()
    print("    javac -cp $JAVA_HOME/lib/tools.jar Attacher.java && java -cp .:$JAVA_HOME/lib/tools.jar Attacher")

if __name__ == "__main__":
    main()
