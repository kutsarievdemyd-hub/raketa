const fs=require('fs');const {chromium}=require('playwright');const [,,W,H,cols]=process.argv.map(Number);
const D=JSON.parse(fs.readFileSync(`ui_${W}.json`));
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:W,height:H}});
for(let i=0;i<D.length;i++){await p.setContent('<body style="margin:0;background:linear-gradient(#1f7fe8,#6cc4ff 50%,#63b35a 60%,#4a9a48);overflow:hidden;font-family:Fredoka,Nunito,DejaVu Sans,sans-serif;font-weight:900">');
await p.evaluate(([D,W,H])=>{const m=document.createElement('canvas').getContext('2d');
function go(o,P,S,box,host){if(!Array.isArray(o.k))o.k=[];if(o.v===false)return;const one=t=>o.k.find(k=>k.c==t);const us=one('UIScale')?.s??1;const s=S*us;let r=box||null;
if(o.c=='ScreenGui')r=P;else if(!r){const w=P.w*o.size[0]*us+o.size[1]*s,h=P.h*o.size[2]*us+o.size[3]*s;r={w,h,x:P.x+P.w*o.pos[0]+o.pos[1]*S-o.a[0]*w,y:P.y+P.h*o.pos[2]+o.pos[3]*S-o.a[1]*h}}
let h2=host;if(o.c!='ScreenGui'){const e=document.createElement('div');const g=one('UIGradient'),c=one('UICorner'),st=o.k.find(k=>k.c=='UIStroke');const isT=o.t!==undefined&&o.t!=='';
e.style.cssText=`position:absolute;${o.rot?`transform:rotate(${o.rot}deg);`:''}box-sizing:border-box;left:${r.x-host.x}px;top:${r.y-host.y}px;width:${r.w}px;height:${r.h}px;border-radius:${(c?.r||0)*s}px;`+(o.bt<1?`opacity:1;background:${g?`linear-gradient(${g.g.join(',')})`:o.bg+Math.round((1-o.bt)*255).toString(16).padStart(2,'0')};`:'')+(o.c=='ScrollingFrame'?'overflow:hidden;':'')+(st&&!isT?`box-shadow:0 0 0 ${st.th*s}px ${st.sc};`:'');
if(isT){let f=100;m.font='900 100px DejaVu Sans';const w=m.measureText(o.t).width;f=Math.min(r.h/1.18,100*r.w/w,100);const t=document.createElement('span');t.textContent=o.t;t.style.cssText=`position:absolute;inset:0;display:flex;align-items:center;justify-content:${o.al=='Left'?'flex-start':'center'};white-space:nowrap;font-size:${f}px;color:${o.tc};paint-order:stroke;-webkit-text-stroke:${(st?.th||0)*1.6}px ${st?.sc||'#000'}`;e.appendChild(t);if(f<9)console.log('SMALL',o.t,f)}
host.e.appendChild(e);h2={e,x:r.x,y:r.y}}
const grid=one('UIGridLayout'),list=one('UIListLayout');const kids=o.k.filter(k=>k.size);if(grid){kids.sort((a,b)=>a.lo-b.lo);const cw=r.w*grid.cs[0]+grid.cs[1]*s,ch=r.h*grid.cs[2]+grid.cs[3]*s,gp=grid.cp[1]*s,x0=r.x+5*s,y0=r.y+5*s;const n=Math.max(1,Math.floor((r.w-17*s+gp)/(cw+gp)));kids.forEach((k,i)=>go(k,r,s,{x:x0+(i%n)*(cw+gp),y:y0+Math.floor(i/n)*(ch+gp),w:cw,h:ch},h2))}
else if(list){let y=r.y;kids.forEach(k=>{const h=k.size[3]*s;go(k,r,s,{x:r.x,y,w:r.w,h},h2);y+=h+list.pad*s})}else kids.forEach(k=>go(k,r,s,null,h2))}
go(D,{x:0,y:0,w:W,h:H},1,null,{e:document.body,x:0,y:0})},[D[i],W,H]);await p.screenshot({path:`ui/${W}_${String(i).padStart(2,'0')}.png`})}
await b.close()})()
