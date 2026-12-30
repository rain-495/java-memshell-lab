#!/usr/bin/env python3
"""
内存马检测脚本（学习版）
检测思路：
  1. 对比基线：正常 filter/servlet/listener 列表 vs 当前列表，找新增的"异常"项
  2. 内存扫描：dump 堆，grep 可疑类名/字符串（cmd、exec、ProcessBuilder、Runtime）
  3. 特征检测：内存马常用的反射调用链、类名特征

用法（在宿主机执行，需 Docker 环境）：
  python3 detect.py --container java-memshell-lab
  python3 detect.py --heapdump-dir ./heapdump
"""
import argparse
import subprocess
import os
import re
import sys

# 内存马常见特征（类名、字符串、方法）
SUSPICIOUS_PATTERNS = [
    r"Runtime\.getRuntime\(\)\.exec",
    r"ProcessBuilder",
    r"getDeclaredField\(\"context\"",
    r"ApplicationContext",
    r"StandardContext",
    r"FilterDef",
    r"FilterMap",
    r"ApplicationFilterConfig",
    r"MemServlet",
    r"MemFilter",
    r"MemListener",
    r"MemValve",
    r"MemInterceptor",
    r"InjectController",
    r"agentmain",
    r"premain",
]

def run(cmd):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True)

def detect_via_cmdline(container):
    """检测 1：通过容器内的 jmap/jps 等"""
    print("=" * 60)
    print("[检测1] 容器内进程与内存对象")
    print("=" * 60)
    # 列出 JVM 进程
    r = run(f"docker exec {container} jps -l")
    print("[jps]")
    print(r.stdout or r.stderr)

def detect_via_heapdump(container, out_dir):
    """检测 2：dump 堆并 grep 特征"""
    print("=" * 60)
    print("[检测2] Heap Dump 分析")
    print("=" * 60)
    os.makedirs(out_dir, exist_ok=True)
    r = run(f"docker exec {container} jmap -dump:live,format=b,file=/tmp/heap.hprof 1")
    print("[jmap dump]", r.stdout or r.stderr)
    r = run(f"docker cp {container}:/tmp/heap.hprof {out_dir}/heap.hprof")
    print("[导出堆]", r.stdout or r.stderr)
    heapfile = os.path.join(out_dir, "heap.hprof")
    if os.path.exists(heapfile):
        size = os.path.getsize(heapfile) / 1024 / 1024
        print(f"[*] 堆文件: {heapfile} ({size:.1f} MB)")
        # 简单字符串扫描（学习用；真实场景用 OQL/MAT/Eclipse MemoryAnalyzer）
        print("[*] 扫描可疑字符串...")
        with open(heapfile, "rb") as f:
            data = f.read()
        text = data.decode("latin1", "ignore")
        for pat in SUSPICIOUS_PATTERNS:
            count = text.count(pat)
            if count > 0:
                print(f"    [可疑] {pat!r} 出现 {count} 次")

def detect_via_classlist(container):
    """检测 3：已加载类列表检测"""
    print("=" * 60)
    print("[检测3] 已加载类列表")
    print("=" * 60)
    r = run(f"docker exec {container} sh -c 'jcmd 1 GC.class_histogram 2>/dev/null | head -80'")
    print(r.stdout or r.stderr)

def main():
    p = argparse.ArgumentParser(description="内存马检测脚本")
    p.add_argument("--container", default="java-memshell-lab")
    p.add_argument("--heapdump-dir", default="./heapdump")
    args = p.parse_args()

    detect_via_cmdline(args.container)
    detect_via_classlist(args.container)
    detect_via_heapdump(args.container, args.heapdump_dir)

    print("\n" + "=" * 60)
    print("检测结论提示：")
    print("  1. 若在堆中发现 Runtime.exec/ProcessBuilder/FilterDef 等高频异常 → 可能已注入内存马")
    print("  2. 若 class_histogram 出现非业务自定义的 Mem* / Inject* 类 → 确认内存马")
    print("  3. 实战推荐工具：")
    print("     - 内存马专杀：RASP、Copagent、java-memshell-scanner")
    print("     - 内存分析：Eclipse MAT、jhat、VisualVM、arthas")
    print("     - 运行时监控：javaagent + premain 做行为监控")
    print("=" * 60)

if __name__ == "__main__":
    main()
