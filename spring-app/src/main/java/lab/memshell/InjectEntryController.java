package lab.memshell;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/**
 * 漏洞入口：模拟一个已存在的"代码执行落脚点"（如 SSTI/SpEL/反序列化后拿到执行能力）。
 * 这里用一个刻意留的 exec 接口模拟，实际场景是不存在的。
 */
@RestController
public class InjectEntryController {

    @GetMapping("/inject-controller")
    public String injectController(@RequestParam(required = false) String cmd) throws Exception {
        if (cmd != null && !cmd.isEmpty()) {
            return "<pre>" + exec(cmd) + "</pre>";
        }
        return "这是一个模拟落脚点。传入 ?cmd=whoami 会执行。";
    }

    @GetMapping("/inject-interceptor")
    public String injectInterceptor() {
        return "拦截器内存马注入入口（占位，实际通过 /inject-controller 的 exec 能力调 payload）";
    }

    private String exec(String cmd) throws Exception {
        Process p = Runtime.getRuntime().exec(cmd);
        BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()));
        StringBuilder sb = new StringBuilder();
        String l;
        while ((l = r.readLine()) != null) sb.append(l).append("\n");
        return sb.toString();
    }
}
