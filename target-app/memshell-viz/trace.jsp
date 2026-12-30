<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.lang.reflect.*" %>
<%@ page import="java.util.*" %>
<%@ page import="org.apache.catalina.*" %>
<%@ page import="org.apache.catalina.core.*" %>
<%@ page import="javax.servlet.*" %>
<%@ page import="javax.servlet.http.*" %>
<%@ include file="_introspect.jspf" %>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>请求链路追踪器</title>
<style>
  body{background:#0b0f14;color:#e8f0f8;font-family:Consolas,Menlo,"Microsoft YaHei",monospace;padding:28px;line-height:1.6;font-size:17px}
  h1{color:#4dd0e1;font-size:30px} h2{color:#ffb74d;border-left:5px solid #ffb74d;padding-left:14px;margin-top:30px;font-size:24px}
  .lane{display:flex;align-items:center;margin:8px 0}
  .node{background:#1e2a38;border:1px solid #3a5068;border-radius:6px;padding:8px 14px;font-size:15px}
  .node.hit{background:#1b3a2a;border-color:#4caf50;color:#7ee787}
  .arrow{color:#546e7a;padding:0 8px;font-size:18px}
  .memo{color:#b0bec5;font-size:14px;margin-left:8px}
  table{border-collapse:collapse;width:100%;font-size:15px;margin-top:10px}
  th,td{border:1px solid #2a3a4a;padding:10px;text-align:left}
  th{background:#131a24;color:#ff8a65}
  pre{font-size:15px}
</style>
</head>
<body>
<h1>🔎 请求链路追踪器</h1>
<p>这个页面回答一个问题：<b>一个 HTTP 请求进来后，到底经过了哪些组件？内存马能在哪一步「插队」？</b></p>

<h2>1. Tomcat 请求链路全景（静态示意图）</h2>
<div style="background:#0d1117;border:1px solid #30363d;border-radius:8px;padding:14px;font-size:13px">
<pre style="margin:0;color:#a5d6ff">
 浏览器 HTTP 请求
        │
        ▼
 ┌─ Connector（Endpoint 收 Socket → Processor 解析 HTTP → Adapter 转 ServletRequest）
 │      ▲ 连接器：负责网络 I/O 和协议解析
 ├─ Engine → Host → Context（用 URL 定位到具体 Web 应用）
 │      ▲ 容器：负责"路由"到正确的应用
 ├─ Pipeline 责任链 ────── ① <span style="color:#ff5252">Valve 内存马插队点</span>
 │      ▲ 每个请求必经
 ├─ Filter 链 ──────────── ② <span style="color:#ff5252">Filter 内存马插队点</span>（最常用）
 │      ▲ 每个请求必经
 ├─ Listener（请求事件）── ③ <span style="color:#ff5252">Listener 内存马插队点</span>
 │      ▲ 盲打（拿不到 response）
 ├─ Servlet / Wrapper ──── ④ <span style="color:#ff5252">Servlet 内存马插队点</span>
 │      ▲ 特定 URL
 └─ 响应原路返回
</pre>
</div>

<div class="memo" style="margin-top:8px">
  核心结论：<b>谁在链路上「必经」，谁就能做成内存马。</b> Filter 因为配 <code>/*</code> 时每个请求都过，所以最常用。
</div>

<h2>2. 当前这个 Web 应用里的实际组件（实时 dump）</h2>
<%
    StandardContext sc = null;
    try {
        sc = getStandardContext(application);
    } catch (Throwable t) {
        out.print("<p style='color:#ff5252'>获取失败：" + t.getMessage() + "</p>");
    }

    if (sc != null) {
%>
<table>
<tr><th>组件类型</th><th>当前内容</th><th>说明</th></tr>
<tr>
  <td>Valve（pipeline）</td>
  <td><%= dumpField(sc.getPipeline(), "valves", null) %></td>
  <td>最底层责任链，每个请求都过</td>
</tr>
<tr>
  <td>Filter（filterConfigs）</td>
  <td><%= dumpField(sc, "filterConfigs", null) %></td>
  <td>请求链第一道"应用层"关卡</td>
</tr>
<tr>
  <td>Listener</td>
  <td><%= dumpField(sc, "applicationEventListenersList", null) %></td>
  <td>监听请求事件（盲打）</td>
</tr>
<tr>
  <td>Servlet（children）</td>
  <td><%= dumpField(sc, "children", null) %></td>
  <td>最终处理请求的业务逻辑</td>
</tr>
</table>
<%
    }
%>

<h2>3. 为什么 Filter 内存马能"抢在所有业务之前"？</h2>
<div style="background:#0d1117;border:1px solid #30363d;border-radius:8px;padding:14px;font-size:13px;color:#a5d6ff">
  因为我们在注入时用了 <code>addFilterMapBefore()</code>，它把恶意 Filter 的 FilterMap 放到了 <b>filterMaps 列表的最前面</b>。<br>
  Tomcat 处理请求时，会按 filterMaps 的<b>顺序</b>组装 FilterChain，所以我们的恶意 Filter 排在第一位，<br>
  请求还没碰到任何业务 Filter/Servlet，就先被我们的 EvilFilter 拦截了。<br><br>
  你可以回到 <a href="inject.jsp" style="color:#4dd0e1">解剖式注入台</a>，注入完成后，在这个页面的 filterMaps 里，
  观察 <b>EvilFilter 是不是排在了最前面</b>。
</div>

<h2>4. 动手验证：看请求"命中"了谁</h2>
<p style="color:#90a4ae">注入 EvilFilter 后，访问本页会先经过 EvilFilter（但它会放行，因为没带 cmd 参数）。<br>
如果你带了 <code>?cmd=whoami</code>，EvilFilter 会拦截并回显，根本到不了这个 JSP —— 这本身就是"插队"的证明。</p>

</body>
</html>
