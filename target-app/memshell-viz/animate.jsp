<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<title>内存马 · 动态演示</title>
<style>
  :root{ --bg:#0b0f14; --panel:#141b26; --border:#2f4252; --cyan:#4dd0e1;
         --orange:#ffb74d; --green:#69f0ae; --red:#ff5252; --blue:#1e88e5;
         --purple:#ab47bc; --text:#e8f0f8; }
  *{box-sizing:border-box}
  body{margin:0;background:var(--bg);color:var(--text);
       font-family:"Segoe UI","Microsoft YaHei",Consolas,monospace;font-size:17px;line-height:1.5}
  .wrap{max-width:1000px;margin:0 auto;padding:24px 20px 60px}
  h1{color:var(--cyan);font-size:28px;margin-bottom:4px}
  .sub{color:#90a4ae;margin-top:0;font-size:15px}
  .scene{background:var(--panel);border:1px solid var(--border);border-radius:14px;
         padding:22px;margin:24px 0}
  .scene h2{color:var(--orange);font-size:22px;margin:0 0 6px}
  .scene .desc{color:#b0bec5;font-size:15px;margin-bottom:16px}
  .btn{background:var(--blue);color:#fff;border:0;padding:11px 20px;border-radius:8px;
       cursor:pointer;font-size:16px;font-weight:bold;margin:4px 6px 4px 0}
  .btn:hover{filter:brightness(1.15)}
  .btn.green{background:#2e7d32}.btn.purple{background:var(--purple)}
  .btn.orange{background:#ef6c00}
  .btn:disabled{opacity:.4;cursor:not-allowed}
  .stage{position:relative;background:#0d1117;border:1px solid #30363d;border-radius:10px;
         min-height:260px;overflow:hidden;margin-top:8px}
  .stage svg{display:block}
  .note{color:#ffcc80;font-size:14px;margin-top:10px;min-height:20px}
</style>
</head>
<body>
<div class="wrap">
  <h1>🎬 内存马 · 动态演示</h1>
  <p class="sub">把「看不见的内存结构」变成「会动的动画」—— 点按钮看效果</p>

  <!-- ============ 场景1：反射穿透 ============ -->
  <div class="scene">
    <h2>① 反射穿透：拿到 StandardContext</h2>
    <div class="desc">Tomcat 的 ServletContext 是一层包装，真正的"总控室" StandardContext 藏在两层包装里。内存马用<b>反射</b>（reflection）穿透这两层。</div>
    <button class="btn" id="btnReflect">▶ 播放穿透动画</button>
    <div class="stage" id="stageReflect"></div>
    <div class="note" id="noteReflect"></div>
  </div>

  <!-- ============ 场景2：请求流转 ============ -->
  <div class="scene">
    <h2>② 请求流转：一个 HTTP 请求的旅程</h2>
    <div class="desc">看看一个请求从浏览器进来，要经过多少组件。内存马就是在这条链路上<b>"插队"</b>。</div>
    <button class="btn green" id="btnFlow">▶ 播放请求小球</button>
    <button class="btn orange" id="btnFlowInject">注射恶意 Filter 后重播</button>
    <div class="stage" id="stageFlow"></div>
    <div class="note" id="noteFlow"></div>
  </div>

  <!-- ============ 场景3：注入动画 ============ -->
  <div class="scene">
    <h2>③ 注入：恶意 Filter 飞进内存结构</h2>
    <div class="desc">恶意 Filter 对象被塞进 StandardContext 的三个容器（filterDefs / filterMaps / filterConfigs），容器实时 +1。</div>
    <button class="btn purple" id="btnInject">▶ 播放注入动画</button>
    <div class="stage" id="stageInject"></div>
    <div class="note" id="noteInject"></div>
  </div>

  <p style="color:#546e7a;font-size:14px">配合真实靶场：<a href="inject.jsp" style="color:#4dd0e1">解剖式注入台</a>（查看真实字段） · <a href="trace.jsp" style="color:#4dd0e1">链路追踪</a></p>
</div>

<script>
// ============ 通用工具 ============
function svg(stageId, w, h){
  const stage = document.getElementById(stageId);
  stage.innerHTML = '';
  const s = document.createElementNS('http://www.w3.org/2000/svg','svg');
  s.setAttribute('width','100%'); s.setAttribute('height', h);
  s.setAttribute('viewBox', `0 0 ${w} ${h}`);
  stage.appendChild(s);
  return s;
}
function rect(s,x,y,w,h,fill,stroke,rx,extra){
  const r=document.createElementNS('http://www.w3.org/2000/svg','rect');
  r.setAttribute('x',x);r.setAttribute('y',y);r.setAttribute('width',w);r.setAttribute('height',h);
  r.setAttribute('fill',fill||'#1e2a38');r.setAttribute('stroke',stroke||'#3a5068');
  if(rx)r.setAttribute('rx',rx);
  if(extra)for(const k in extra)r.setAttribute(k,extra[k]);
  s.appendChild(r);return r;
}
function text(s,x,y,str,size,fill,anchor,weight){
  const t=document.createElementNS('http://www.w3.org/2000/svg','text');
  t.setAttribute('x',x);t.setAttribute('y',y);t.setAttribute('font-size',size||14);
  t.setAttribute('fill',fill||'#e8f0f8');t.setAttribute('text-anchor',anchor||'middle');
  if(weight)t.setAttribute('font-weight',weight);
  t.textContent=str;s.appendChild(t);return t;
}
function circle(s,cx,cy,r,fill,extra){
  const c=document.createElementNS('http://www.w3.org/2000/svg','circle');
  c.setAttribute('cx',cx);c.setAttribute('cy',cy);c.setAttribute('r',r);c.setAttribute('fill',fill||'#ff5252');
  if(extra)for(const k in extra)c.setAttribute(k,extra[k]);
  s.appendChild(c);return c;
}
function line(s,x1,y1,x2,y2,stroke,w,dash){
  const l=document.createElementNS('http://www.w3.org/2000/svg','line');
  l.setAttribute('x1',x1);l.setAttribute('y1',y1);l.setAttribute('x2',x2);l.setAttribute('y2',y2);
  l.setAttribute('stroke',stroke||'#4dd0e1');l.setAttribute('stroke-width',w||2);
  if(dash)l.setAttribute('stroke-dasharray',dash);
  s.appendChild(l);return l;
}
function arrow(s,x1,y1,x2,y2,color){
  const l = line(s,x1,y1,x2,y2,color,2.5);
  // 箭头三角
  const ang=Math.atan2(y2-y1,x2-x1); const al=10;
  const p=document.createElementNS('http://www.w3.org/2000/svg','polygon');
  const pts=`${x2},${y2} ${x2-al*Math.cos(ang-0.4)},${y2-al*Math.sin(ang-0.4)} ${x2-al*Math.cos(ang+0.4)},${y2-al*Math.sin(ang+0.4)}`;
  p.setAttribute('points',pts);p.setAttribute('fill',color);s.appendChild(p);
  return l;  // 返回 line，便于做描边动画
}
function sleep(ms){return new Promise(r=>setTimeout(r,ms));}
function note(id,str){document.getElementById(id).textContent=str;}

// ============ 场景1：反射穿透 ============
async function playReflect(){
  const s = svg('stageReflect', 900, 250);
  const W=900;
  // 三个盒子：ServletContext 包装 → ApplicationContext 包装 → StandardContext
  const bx=60, bw=200, bh=140, by=50;
  const boxes=[
    {x:60,  label:'ServletContext', sub:'(包装层 Facade)', c:'#1e88e5'},
    {x:350, label:'ApplicationContext', sub:'(包装层)', c:'#8e24aa'},
    {x:640, label:'StandardContext', sub:'(总控室 ★)', c:'#2e7d32'},
  ];
  boxes.forEach(b=>{
    rect(s,b.x,by,bw,bh,'#10161f',b.c,10);
    text(s,b.x+bw/2,by+30,b.label,17,'#fff','middle','bold');
    text(s,b.x+bw/2,by+60,b.sub,13,b.c,'middle');
  });
  // 内部小球表示"真正的 context"
  boxes.slice(0,2).forEach(b=>circle(s,b.x+bw/2, by+bh-30, 6, '#ffcc80'));
  circle(s,640+bw/2, by+bh-25, 10, '#69f0ae');

  note('noteReflect','🔍 第1层反射：穿透 ServletContext 的 context 字段...');
  await sleep(400);
  // 箭头穿透第一层
  const a1=arrow(s, 60+bw, by+70, 350, by+70, '#ff5252');
  animateStroke(a1);
  await sleep(1000);
  note('noteReflect','✅ 拿到 ApplicationContext 对象（第一层包装已穿透）');
  // 高亮第一层
  flashBox(boxes[0]);

  await sleep(800);
  note('noteReflect','🔍 第2层反射：穿透 ApplicationContext 的 context 字段...');
  const a2=arrow(s, 350+bw, by+70, 640, by+70, '#ff5252');
  animateStroke(a2);
  await sleep(1000);
  note('noteReflect','🎯 成功拿到 StandardContext！这就是内存马的"万能第一步"');
  flashBox(boxes[1]);
  // 让 StandardContext 发光
  glow(boxes[2], s);
}
function animateStroke(el){
  const len=el.getTotalLength? el.getTotalLength():200;
  el.style.strokeDasharray=len; el.style.strokeDashoffset=len;
  el.style.transition='stroke-dashoffset .8s';
  requestAnimationFrame(()=>{ el.style.strokeDashoffset='0'; });
}
function glow(box,s){
  // 找到对应 rect 加发光
  const rects=s.querySelectorAll('rect');
  rects.forEach(r=>{ if(parseFloat(r.getAttribute('x'))===box.x){
    r.style.transition='filter .6s'; r.style.filter='drop-shadow(0 0 12px #69f0ae)';
  }});
}
async function flashBox(box){
  // 闪烁：快速改变全局透明度提示被穿透的盒子
  const s=document.getElementById('stageReflect').querySelector('svg');
  const rects=s.querySelectorAll('rect');
  for(const r of rects){
    if(parseFloat(r.getAttribute('x'))===box.x){
      for(let k=0;k<2;k++){
        r.style.filter='drop-shadow(0 0 16px #ffcc80)';
        await sleep(120);
        r.style.filter='none';
        await sleep(120);
      }
    }
  }
}

// ============ 场景2：请求流转 ============
const FLOW_NODES=[
  {label:'浏览器', sub:'HTTP'}, 
  {label:'Connector', sub:'收Socket·解析'},
  {label:'Engine→Host→Context', sub:'路由定位'},
  {label:'Pipeline', sub:'责任链'},
  {label:'Filter', sub:'拦截点★'},
  {label:'Servlet', sub:'业务逻辑'},
];
let injected=false;

async function playFlow(){
  const s = svg('stageFlow', 900, 200);
  const n=FLOW_NODES.length;
  const gaps=900/(n+1);
  const nodes=[];
  FLOW_NODES.forEach((nd,i)=>{
    const cx=gaps*(i+1), cy=80, r=46;
    const color = (i===4&&injected)?'#ff5252':'#1e88e5';
    circle(s,cx,cy,r,'#10161f',{stroke:color,'stroke-width':2.5});
    text(s,cx,cy-6,nd.label,13,'#fff');
    text(s,cx,cy+14,nd.sub,11, color);
    nodes.push({cx,cy,nd});
    if(i>0) line(s, nodes[i-1].cx+r, cy, cx-r, cy, '#3a5068', 1.5, '4 4');
  });
  if(injected){
    // 恶意 Filter 红色标记
    const e=nodes[4];
    text(s,e.cx,e.cy-42,'⚠️ 内存马',11,'#ff5252','middle','bold');
  }
  // 小球滚动（平滑 tween）
  const ball=circle(s,nodes[0].cx,80,8,'#4dd0e1',{id:'ball'});
  note('noteFlow','🚀 请求从小球出发...');
  for(let i=0;i<n;i++){
    if(i>0) await tween(ball,{cx:nodes[i].cx}, 550);
    const nn=nodes[i].nd;
    note('noteFlow',`📍 经过 ${nn.label}（${nn.sub}）`);
    if(i===4 && injected){
      ball.setAttribute('fill','#ff5252');
      note('noteFlow','💥 命中恶意 Filter！请求被拦截，命令执行！');
      await pulse(nodes[i],s);
      await sleep(1200);
      break;
    }
    await sleep(500);
  }
  if(!injected){
    note('noteFlow','✅ 请求走完整个链路，正常到达 Servlet');
  }
}
async function pulse(node,s){
  // Filter 节点闪烁（变大再恢复）
  const c=s.querySelectorAll('circle');
  let target=null;
  c.forEach(cc=>{ if(Math.abs(parseFloat(cc.getAttribute('cx'))-node.cx)<1 && Math.abs(parseFloat(cc.getAttribute('cy'))-node.cy)<1){
    target=cc;
  }});
  if(!target) return;
  for(let k=0;k<3;k++){
    target.setAttribute('stroke','#ff5252');target.setAttribute('stroke-width',5);
    await sleep(150);
    target.setAttribute('stroke-width',2.5);
    await sleep(150);
  }
}
document.getElementById('btnFlow').addEventListener('click',()=>playFlow());
document.getElementById('btnFlowInject').addEventListener('click',()=>{injected=true;playFlow();});

// ============ 通用：tween 动画（requestAnimationFrame 手动插值，跨浏览器可靠） ============
function tween(el, props, dur){
  return new Promise(res=>{
    const start={};
    const from={};
    for(const k in props){
      from[k]=parseFloat(el.getAttribute(k)||0);
      start[k]=performance.now();
    }
    function step(now){
      let done=true;
      for(const k in props){
        const t=Math.min(1,(now-start[k])/dur);
        const v=from[k]+(props[k]-from[k])*t;
        el.setAttribute(k, v);
        if(t<1) done=false;
      }
      if(!done) requestAnimationFrame(step);
      else res();
    }
    requestAnimationFrame(step);
  });
}

// ============ 场景3：注入动画 ============
async function playInject(){
  // 重新渲染舞台
  const s = svg('stageInject', 900, 300);
  const W=900;
  const containers=[
    {x:40, y:130, w:250, label:'filterDefs',    color:'#1e88e5', items:0},
    {x:325,y:130, w:250, label:'filterMaps',    color:'#8e24aa', items:0},
    {x:610,y:130, w:250, label:'filterConfigs', color:'#2e7d32', items:0},
  ];
  // 画容器
  containers.forEach(c=>{
    rect(s,c.x,c.y,c.w,90,'#10161f',c.color,10);
    text(s,c.x+c.w/2,c.y+30,c.label,18,'#fff','middle','bold');
    text(s,c.x+c.w/2,c.y+62,c.items+' 项',15,'#90a4ae','middle');
  });

  note('noteInject','🔄 准备注入恶意 Filter（EvilFilter）...');
  await sleep(500);

  // 恶意方块（初始在顶部中央，带内部文字）
  const evil=rect(s, W/2-70, -60, 140, 50, '#b71c1c', '#ff5252', 8);
  const evilLabel=text(s, W/2, -28, 'EvilFilter', 16, '#fff','middle','bold');

  for(let i=0;i<containers.length;i++){
    const c=containers[i];
    // 1. 飞到目标容器上方
    note('noteInject', `✈️ EvilFilter 飞向 ${c.label} ...`);
    await tween(evil,{x: W/2-70, y: c.y-70}, 450);
    await tween(evilLabel,{x: W/2, y: c.y-38}, 450);
    // 2. 落入容器内
    await tween(evil,{x: c.x+(c.w/2-70), y: c.y+18}, 350);
    await tween(evilLabel,{x: c.x+c.w/2, y: c.y+50}, 350);
    await sleep(150);
    // 3. 容器内新增一个绿色条目，计数 +1
    c.items++;
    setContainerItems(s,c);
    note('noteInject', `✅ 已塞入 ${c.label}（现有 ${c.items} 项）`);
    // 4. Evil 方块缩进容器后淡出
    evil.setAttribute('opacity',0);
    evilLabel.setAttribute('opacity',0);
    await sleep(250);
    // 复位
    evil.setAttribute('opacity',1);
    evilLabel.setAttribute('opacity',1);
    evil.setAttribute('x', W/2-70); evil.setAttribute('y',-60);
    evilLabel.setAttribute('x', W/2); evilLabel.setAttribute('y',-28);
  }
  note('noteInject','🎉 三个容器都塞入了 EvilFilter → 内存马生效！对应真实字段 filterDefs / filterMaps / filterConfigs');
}
function setContainerItems(s,c){
  // 更新该容器的计数文字 + 加一个绿色小方块
  const texts=s.querySelectorAll('text');
  texts.forEach(t=>{
    if(t.getAttribute('x')==(c.x+c.w/2) && t.getAttribute('y')==(c.y+62)){
      t.textContent = c.items+' 项';
      t.setAttribute('fill','#69f0ae');
    }
  });
  // 在容器底部加绿色条目
  const ox = c.x + 16 + (c.items-1)*46;
  rect(s, ox, c.y+70, 40, 15, '#1b5e20', '#4caf50', 3);
}
document.getElementById('btnReflect').addEventListener('click',playReflect);
document.getElementById('btnInject').addEventListener('click',playInject);
</script>
</body>
</html>
