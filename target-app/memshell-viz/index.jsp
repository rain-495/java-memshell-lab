<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>内存马原理可视化靶场</title>
<style>
  body{background:#0b0f14;color:#e8f0f8;font-family:Consolas,Menlo,"Microsoft YaHei",monospace;padding:32px;line-height:1.6;font-size:17px}
  h1{color:#4dd0e1;margin-bottom:6px;font-size:30px}
  .sub{color:#b0bec5;margin-top:0;font-size:16px}
  .card{background:#161d27;border:1px solid #2f4252;border-radius:12px;padding:20px;margin:18px 0;transition:border .2s}
  .card:hover{border-color:#4dd0e1}
  .card h2{margin-top:0;color:#ffb74d;font-size:22px}
  a{color:#4dd0e1;text-decoration:none;font-size:16px}
  a:hover{text-decoration:underline}
  .tag{display:inline-block;background:#1e2a38;border:1px solid #3a5068;border-radius:4px;padding:4px 10px;font-size:14px;margin-right:6px;color:#a5d6ff}
  ol{color:#e8f0f8;font-size:16px}
  code{background:#0d1117;padding:3px 8px;border-radius:4px;color:#7ee787;font-size:15px}
</style>
</head>
<body>
<h1>🔬 内存马原理可视化靶场</h1>
<p class="sub">不是"点点点"，而是把 JVM 内部结构实时 dump 出来给你看 —— 让看不见的内存马变成看得见。</p>

<div class="card" style="border-color:#4dd0e1;background:#0f1a24">
  <h2>🎬 动态演示（推荐先看）</h2>
  <p>三个会动的动画：反射穿透 / 请求流转 / 恶意 Filter 飞进内存结构。看动画建立直观印象。</p>
  <span class="tag">反射为什么能穿透包装层</span>
  <span class="tag">请求如何在链路流转</span>
  <span class="tag">内存马如何"插队"</span>
  <p><a href="animate.jsp">→ 进入动态演示</a></p>
</div>

<div class="card">
  <h2>① 解剖式注入台（Filter 型）</h2>
  <p>把 Filter 内存马的注入<b>拆成 5 个原子步骤</b>，每做一步实时显示 <code>filterDefs / filterMaps / filterConfigs</code> 的变化，新增对象标 <b>⭐高亮</b>。</p>
  <span class="tag">理解：内存马往内存塞了什么</span>
  <span class="tag">理解：为什么三个数据结构缺一不可</span>
  <p><a href="inject.jsp">→ 进入解剖式注入台</a></p>
</div>

<div class="card">
  <h2>② 请求链路追踪器</h2>
  <p>展示一次 HTTP 请求从 Connector → Engine → Host → Context → Pipeline → Filter → Listener → Servlet 的<b>完整旅程</b>，并在每个环节标注"内存马插队点"。</p>
  <span class="tag">理解：内存马为什么能插队</span>
  <span class="tag">理解：Filter 为什么最常用</span>
  <p><a href="trace.jsp">→ 进入请求链路追踪器</a></p>
</div>

<div class="card">
  <h2>③ Servlet vs Filter 对比台</h2>
  <p>亲手注入一个 Servlet 内存马，对比 <code>children / servletMappings</code> 与 Filter 三件套的差异，搞懂"注册路由 vs 插队请求链"。</p>
  <span class="tag">理解：Servlet 和 Filter 的本质区别</span>
  <p><a href="servlet.jsp">→ 进入对比台</a></p>
</div>

<div class="card">
  <h2>📖 建议学习顺序</h2>
  <ol>
    <li>先看 <b>② 请求链路追踪器</b>，建立"请求经过哪些组件"的全局地图</li>
    <li>再看 <b>① 解剖式注入台</b>，一步步注入，盯紧四个字段的变化</li>
    <li>最后看 <b>③ 对比台</b>，理解 Servlet 和 Filter 的异同</li>
    <li>配合 <code>docs/01-原理与请求链路.md</code> 和 <code>docs/02-内存马注入点图谱.md</code> 阅读</li>
  </ol>
</div>

<p style="color:#546e7a">访问入口：<code>http://localhost:8888/memshell/memshell-viz/</code></p>
</body>
</html>
