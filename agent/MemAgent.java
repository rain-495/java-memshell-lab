/**
 * Java Agent 型内存马 - premain / agentmain
 *
 * 原理：利用 Java 的 Instrumentation API，在目标 JVM 已运行或启动时，
 * 通过 attach 机制将字节码注入到运行中的进程，修改已有类的字节码（如
 * 修改某个 Filter/Interceptor 的逻辑），实现"无文件、正交于中间件/框架"的内存马。
 *
 * 用法：
 *   1. 编译成 memshell-agent.jar，MANIFEST 含 Premain-Class 和 Agent-Class
 *   2. Premain 模式（启动注入）：
 *        java -javaagent:memshell-agent.jar -jar app.jar
 *   3. Agentmain 模式（运行中注入）：
 *        tools/inject_agent.py 通过 attach 到运行中的 Tomcat 进程
 *
 * 本示例：修改 org.apache.catalina.core.ApplicationFilterChain 或
 * 某个已存在的 Filter 的 doFilter 方法，植入命令执行逻辑。
 * 为便于学习，这里用 ClassFileTransformer 演示最简化操作。
 */
package lab.memshell;

import java.lang.instrument.ClassFileTransformer;
import java.lang.instrument.Instrumentation;
import java.security.ProtectionDomain;

public class MemAgent {

    // ====== 两种入口：premain（启动时）、agentmain（运行时 attach）======
    public static void premain(String args, Instrumentation inst) {
        System.out.println("[MemAgent] premain 已加载");
        install(inst);
    }

    public static void agentmain(String args, Instrumentation inst) {
        System.out.println("[MemAgent] agentmain 已注入 (运行时 attach 成功)");
        install(inst);
        // agentmain 注入时需要 retransform 已加载的类
        retransformLoaded(inst);
    }

    private static void install(Instrumentation inst) {
        inst.addTransformer(new MemTransformer(), true);
        System.out.println("[MemAgent] ClassFileTransformer 已注册");
    }

    private static void retransformLoaded(Instrumentation inst) {
        try {
            // 遍历所有已加载类，找到目标类并 retransform
            for (Class<?> c : inst.getAllLoadedClasses()) {
                if (c.getName().startsWith("org.apache.catalina") ||
                    c.getName().startsWith("javax.servlet")) {
                    if (inst.isModifiableClass(c)) {
                        try {
                            inst.retransformClasses(c);
                        } catch (Throwable ignored) {}
                    }
                }
            }
            System.out.println("[MemAgent] retransform 完成");
        } catch (Throwable t) {
            t.printStackTrace();
        }
    }

    /**
     * 学习用最简 Transformer：
     * 这里演示"拦截类加载"这个动作本身。真正的字节码修改需要
     * javassist/ASM 库，参考 docs/03-检测与防御.md 的进阶说明。
     */
    static class MemTransformer implements ClassFileTransformer {
        @Override
        public byte[] transform(ClassLoader loader, String className,
                                Class<?> classBeingRedefined,
                                ProtectionDomain protectionDomain,
                                byte[] classfileBuffer) {
            // 演示：打印被转换的类（便于理解 transform 时机）
            if (className != null && className.startsWith("org/apache/catalina")) {
                System.out.println("[MemAgent] transform 类: " + className.replace('/', '.'));
            }
            // 返回 null 表示不修改，保持原字节码
            return null;
        }
    }
}
