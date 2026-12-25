// якорі 16..100 (файл kit6): корпус × роги × вістря × верхівка, усе різне за формою
import * as T from 'three';import {kitMaker} from './props.js';
const {sin,cos,PI,max,min,abs}=Math;const W='#ffffff',K='#1c1a26';
export const cone=(k,c,x,y,z,r,h,n=6,rt=[0,0,0],s=[1,1,1])=>k.add(new T.ConeGeometry(r,h,n),c,[x,y,z],rt,s);
export const oct=(k,c,x,y,z,r,s=[1,1,1],rt=[0,0,0])=>k.add(new T.OctahedronGeometry(r),c,[x,y,z],rt,s);
export const ext=(k,c,pts,x,y,z,s,d=.5,rz=0)=>{const h=new T.Shape();pts.forEach((p,i)=>h[i?'lineTo':'moveTo'](p[0]*s,p[1]*s));const g=new T.ExtrudeGeometry(h,{depth:d*s,bevelEnabled:true,bevelSize:.07*s,bevelThickness:.07*s,bevelSegments:1});g.translate(0,0,-d*s/2);k.add(g,c,[x,y,z],[0,0,rz])};
export const poly=(n,f)=>Array.from({length:n},(_,i)=>{const a=PI/2+i/n*2*PI,r=f(i,a);return[cos(a)*r,sin(a)*r]});
const heartP=Array.from({length:24},(_,i)=>{const t=i/24*2*PI;return[16*sin(t)**3/15,(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))/15]});
const moonP=(()=>{const a=[];for(let i=0;i<=14;i++){const q=-2.2+i/14*4.4+PI;a.push([cos(q)*1.1,sin(q)*1.1])}for(let i=14;i>=0;i--){const q=-1.75+i/14*3.5+PI;a.push([cos(q)*.85+.42,sin(q)*.85])}return a})();
const boltP=[[.2,1.3],[-.75,-.1],[-.1,-.1],[-.35,-1.3],[.8,.3],[.12,.3],[.65,1.3]],flameP=[[0,1.6],[-.35,.8],[-.8,1.1],[-1,-.1],[-.6,-.9],[0,-1.1],[.6,-.9],[1,0],[.75,.9],[.4,.6]],dropP=[[0,1.4],[-.75,.1],[-.75,-.55],[-.35,-1],[.35,-1],[.75,-.55],[.75,.1]],shieldP=[[-1,.9],[0,1.15],[1,.9],[.95,-.2],[0,-1.3],[-.95,-.2]],spadeP=[[0,1.3],[-1,.05],[-.9,-.55],[-.25,-.5],[-.5,-1.1],[.5,-1.1],[.25,-.5],[.9,-.55],[1,.05]],crossP=[[-.35,1.1],[.35,1.1],[.35,.35],[1.1,.35],[1.1,-.35],[.35,-.35],[.35,-1.1],[-.35,-1.1],[-.35,-.35],[-1.1,-.35],[-1.1,.35],[-.35,.35]];
// ---- дрібні форми: f(k,x,y,z,s,a,b,c,side)
export const S={
blade:(k,x,y,z,s,a,b)=>{cone(k,a,x,y+.4*s,z,1.1*s,2.9*s,4,[0,0,0],[1,1,.4]);cone(k,b,x,y+.3*s,z,.5*s,2.6*s,4,[0,0,0],[1,1,1.1])},
arrow:(k,x,y,z,s,a,b)=>{ext(k,a,[[0,1.7],[-1.3,-.4],[-.5,-.2],[-.5,-1],[.5,-1],[.5,-.2],[1.3,-.4]],x,y,z,s,.6);oct(k,b,x,y+.3*s,z+.4*s,.4*s)},
heart:(k,x,y,z,s,a,b)=>{ext(k,a,heartP,x,y+.2*s,z,s*1.1,.6);k.sph(b,x-.5*s,y+.7*s,z+.4*s,.24*s,[1,1,.5],7)},
star:(k,x,y,z,s,a,b)=>{ext(k,a,poly(10,i=>i%2?.62:1.45),x,y,z,s,.45);k.sph(b,x,y,z+.3*s,.42*s,[1,1,.6],8)},
flower:(k,x,y,z,s,a,b)=>{for(let i=0;i<6;i++){const q=i*PI/3;k.sph(a,x+cos(q)*.85*s,y+sin(q)*.85*s,z,.56*s,[1,1,.5],8)}k.sph(b,x,y,z+.25*s,.55*s,[1,1,.7],9)},
gear:(k,x,y,z,s,a,b)=>{ext(k,a,poly(32,i=>i%4<2?1.4:1.05),x,y,z,s,.5);k.cyl(b,x,y,z,.62*s,.85*s,.62*s,10,[PI/2,0,0]);k.cyl(K,x,y,z,.25*s,.95*s,.25*s,8,[PI/2,0,0])},
skull:(k,x,y,z,s,a,b)=>{k.sph(a,x,y+.25*s,z,1.1*s,[1,.95,.95],11);k.box(a,x,y-.75*s,z+.2*s,1.1*s,.7*s,1.1*s);for(const q of[-1,1]){k.sph(K,x+q*.42*s,y+.15*s,z+.85*s,.34*s,[1,1,.5],8);k.sph(b,x+q*.42*s,y+.15*s,z+1.02*s,.15*s,[1,1,1],6)}for(let i=0;i<3;i++)k.box(K,x+(i-1)*.3*s,y-.8*s,z+.76*s,.07*s,.5*s,.06*s)},
gem:(k,x,y,z,s,a,b)=>{k.cyl(a,x,y+.55*s,z,1.25*s,.5*s,.75*s,8);cone(k,b,x,y-.55*s,z,1.25*s,1.7*s,8,[PI,0,0])},
crystal:(k,x,y,z,s,a,b)=>{oct(k,a,x,y+.3*s,z,.85*s,[1,2.1,1]);for(const q of[-1,1])oct(k,b,x+q*.75*s,y-.4*s,z+.1*s,.45*s,[1,1.9,1],[0,0,-q*.4])},
claw:(k,x,y,z,s,a,b)=>{for(const q of[-1,0,1]){k.tube(a,[[x+q*.35*s,y-.9*s,z],[x+q*.95*s,y+.2*s,z+.35*s],[x+q*.75*s,y+1.1*s,z+.2*s]],.3*s);cone(k,b,x+q*.6*s,y+1.55*s,z+.1*s,.32*s,1*s,5,[0,0,q*.35])}},
leaf:(k,x,y,z,s,a,b)=>{ext(k,a,[[0,1.7],[-.7,.8],[-.85,-.1],[-.4,-.9],[0,-1.1],[.4,-.9],[.85,-.1],[.7,.8]],x,y,z,s,.25);k.box(b,x,y+.1*s,z,.12*s,2.4*s,.5*s)},
flame:(k,x,y,z,s,a,b)=>{ext(k,a,flameP,x,y,z,s*1.15,.4);ext(k,b,flameP,x,y-.25*s,z,s*.65,1)},
snow:(k,x,y,z,s,a,b)=>{for(let i=0;i<3;i++)k.box(a,x,y,z,.3*s,2.9*s,.3*s,[0,0,i*PI/3]);for(let i=0;i<6;i++){const q=i*PI/3;k.box(b,x+cos(q)*.95*s,y+sin(q)*.95*s,z,.22*s,.95*s,.22*s,[0,0,q])}k.sph(b,x,y,z,.42*s,[1,1,.7],6)},
moon:(k,x,y,z,s,a,b)=>{ext(k,a,moonP,x,y,z,s*1.2,.45);ext(k,b,poly(10,i=>i%2?.2:.46),x+.5*s,y+.15*s,z,s,.3)},
cube:(k,x,y,z,s,a,b)=>{k.box(a,x,y,z,1.7*s,1.7*s,1.7*s,[.3,.5,.1]);k.box(b,x,y,z,1.05*s,1.05*s,1.85*s,[.3,.5,.1]);k.box(b,x,y,z,1.85*s,1.05*s,1.05*s,[.3,.5,.1])},
brick:(k,x,y,z,s,a,b)=>{k.box(a,x,y,z,2*s,1.1*s,1.4*s);for(const q of[-1,1]){k.cyl(a,x+q*.5*s,y+.72*s,z,.36*s,.36*s,.36*s,10);k.box(b,x+q*.5*s,y,z+.72*s,.6*s,.6*s,.08*s)}},
rubik:(k,x,y,z,s,a,b,c)=>{const q=[a,b,c,'#ffd84a','#4ad06a','#4a8aff'];k.box(K,x,y,z,1.9*s,1.9*s,1.9*s);for(let i=0;i<3;i++)for(let j=0;j<3;j++){const u=(i-1)*.62*s,v=(j-1)*.62*s;k.box(q[(i*2+j)%6],x+u,y+v,z+.97*s,.52*s,.52*s,.06*s);k.box(q[(i+j*2+1)%6],x+u,y+v,z-.97*s,.52*s,.52*s,.06*s);k.box(q[(i+j+2)%6],x+.97*s,y+u,z+v,.06*s,.52*s,.52*s);k.box(q[(i*3+j)%6],x-.97*s,y+u,z+v,.06*s,.52*s,.52*s);k.box(q[(i+j*3)%6],x+u,y+.97*s,z+v,.52*s,.06*s,.52*s)}},
eye:(k,x,y,z,s,a,b)=>{k.sph(W,x,y,z,1.2*s,[1,1,1],12);for(const q of[-1,1]){k.sph(b,x,y,z+q*.62*s,.8*s,[1,1,.85],10);k.sph(K,x,y,z+q*1.05*s,.42*s,[.5,1.2,.7],8)}k.tor(a,x,y,z,1.22*s,.2*s,[0,PI/2,0]);k.tor(a,x,y,z,1.24*s,.16*s,[PI/2,0,0])},
wing:(k,x,y,z,s,a,b,c,d=1)=>{for(let i=0;i<5;i++){const q=.1+i*.32,L=(2.7-i*.32)*s;k.add(new T.SphereGeometry(1,7,5),i%2?b:a,[x+d*cos(q)*L*.5,y+sin(q)*L*.5-.3*s,z-i*.05],[0,0,d*(q-PI/2)],[.3*s,L*.55,.15*s])}},
trident:(k,x,y,z,s,a,b)=>{k.box(a,x,y-.7*s,z,2.3*s,.35*s,.45*s);for(const q of[-1,0,1]){k.box(a,x+q*s,y+.2*s,z,.3*s,1.7*s,.35*s);cone(k,b,x+q*s,y+1.55*s+(q?0:.4*s),z,.48*s,1.2*s,4)}},
hammer:(k,x,y,z,s,a,b)=>{k.box(a,x,y+.3*s,z,2.9*s,1.5*s,1.5*s);for(const q of[-1,1])k.box(b,x+q*1.25*s,y+.3*s,z,.35*s,1.75*s,1.75*s);k.box(b,x,y+.3*s,z,.6*s,1.6*s,1.62*s)},
axe:(k,x,y,z,s,a,b)=>{for(const q of[-1,1])ext(k,a,[[q*.2,.45],[q*1.3,1.2],[q*1.7,0],[q*1.3,-1.2],[q*.2,-.45]].sort(()=>0),x,y+.2*s,z,s,.35);k.cyl(b,x,y,z,.35*s,2.9*s,.35*s,7)},
book:(k,x,y,z,s,a,b)=>{for(const q of[-1,1]){k.box(a,x+q*.8*s,y,z,1.6*s,2.1*s,.18*s,[0,-q*.35,0]);k.box('#fff6e0',x+q*.75*s,y,z+.24*s,1.35*s,1.85*s,.3*s,[0,-q*.35,0])}k.box(b,x,y,z-.15*s,.3*s,2.15*s,.3*s)},
note:(k,x,y,z,s,a,b)=>{for(const q of[-1,1]){k.sph(a,x+q*.75*s-.3*s,y-.9*s,z,.52*s,[1.2,.9,.7],9);k.box(a,x+q*.75*s+.2*s,y+.2*s,z,.2*s,2.2*s,.3*s)}k.box(b,x+.2*s,y+1.2*s,z,1.7*s,.5*s,.32*s,[0,0,.12])},
crown:(k,x,y,z,s,a,b)=>{k.cyl(a,x,y-.5*s,z,1.1*s,.75*s,1.2*s,12);for(let i=0;i<6;i++){const q=i*PI/3;cone(k,a,x+cos(q)*s,y+.4*s,z+sin(q)*s,.36*s,1.3*s,4);k.sph(b,x+cos(q)*s,y+1.1*s,z+sin(q)*s,.2*s,[1,1,1],6);k.sph(b,x+cos(q+.5)*1.12*s,y-.5*s,z+sin(q+.5)*1.12*s,.2*s,[1,1,1],6)}},
shroom:(k,x,y,z,s,a,b)=>{k.cyl('#fff1dc',x,y-.6*s,z,.55*s,1.4*s,.42*s,9);k.add(new T.SphereGeometry(1.35*s,12,6,0,PI*2,0,PI/2),a,[x,y,z],[0,0,0],[1,.95,1]);k.cyl('#f3dcc0',x,y,z,1.33*s,.1*s,1.33*s,12);for(let i=0;i<5;i++){const q=i*1.257;k.sph(b,x+cos(q)*.95*s,y+.75*s,z+sin(q)*.95*s,.26*s,[1,.7,1],6)}k.sph(b,x,y+1.25*s,z,.32*s,[1,.5,1],7)},
fish:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,s,[.75,1.35,.55],10);ext(k,b,[[0,.3],[-.95,-.8],[0,-.45],[.95,-.8]],x,y-1.35*s,z,s,.2);for(const q of[-1,1])k.sph(W,x+q*.35*s,y+.6*s,z+.38*s,.24*s,[1,1,.7],7),k.sph(K,x+q*.35*s,y+.62*s,z+.54*s,.12*s,[1,1,.7],6);cone(k,b,x,y,z-.55*s,.4*s,1.2*s,4)},
bolt:(k,x,y,z,s,a,b)=>{ext(k,a,boltP,x,y,z,s*1.2,.4);ext(k,b,boltP,x,y,z,s*.75,.85)},
sun:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,.95*s,[1,1,.8],12);for(let i=0;i<10;i++){const q=i*PI/5;cone(k,b,x+cos(q)*1.4*s,y+sin(q)*1.4*s,z,.27*s,.8*s,4,[0,0,q-PI/2])}},
rocket:(k,x,y,z,s,a,b)=>{k.cyl(W,x,y,z,.62*s,1.9*s,.55*s,10);cone(k,a,x,y+1.4*s,z,.58*s,1*s,10);for(let i=0;i<3;i++){const q=i*2.094+PI/2;k.box(a,x+cos(q)*.7*s,y-.8*s,z+sin(q)*.7*s,.75*s,.9*s,.14*s,[0,-q,0])}k.sph(b,x,y+.3*s,z+.52*s,.3*s,[1,1,.5],8);cone(k,'#ffb02a',x,y-1.4*s,z,.42*s,1*s,7,[PI,0,0])},
bomb:(k,x,y,z,s,a,b)=>{k.sph(a,x,y-.1*s,z,1.15*s,[1,1,1],12);k.cyl('#7a7f92',x,y+1.05*s,z,.38*s,.4*s,.38*s,9);k.tube('#d8c49a',[[x,y+1.2*s,z],[x+.3*s,y+1.6*s,z],[x+.75*s,y+1.6*s,z]],.09*s);k.ico(b,x+.85*s,y+1.65*s,z,.3*s);k.sph(W,x-.45*s,y+.35*s,z+.85*s,.22*s,[1,1,.5],7)},
ball:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,1.2*s,[1,1,1],14);for(let i=0;i<3;i++)k.tor(b,x,y,z,1.19*s,.07*s,[i==0?PI/2:0,i==1?PI/2:0,0]);for(const q of[-1,1])k.tor(b,x+q*.85*s,y,z,.85*s,.06*s,[0,PI/2,0])},
soccer:(k,x,y,z,s,a,b)=>{k.ico(a,x,y,z,1.2*s);const G=(1+5**.5)/2;for(const q of[-1,1])for(const u of[-1,1])for(const p of[[0,q,u*G],[q,u*G,0],[u*G,0,q]]){const L=Math.hypot(...p);k.sph(b,x+p[0]/L*1.05*s,y+p[1]/L*1.05*s,z+p[2]/L*1.05*s,.33*s,[1,1,1],6)}},
pad:(k,x,y,z,s,a,b)=>{k.box(a,x,y,z,2.6*s,1.25*s,.6*s);for(const q of[-1,1])k.sph(a,x+q*1.15*s,y-.45*s,z,.68*s,[1,1.25,.7],9);k.box(K,x-.8*s,y+.1*s,z+.33*s,.65*s,.2*s,.1*s);k.box(K,x-.8*s,y+.1*s,z+.33*s,.2*s,.65*s,.1*s);for(let i=0;i<4;i++)k.sph([b,'#ffd84a','#4ad06a','#ff5a5a'][i],x+.8*s+cos(i*PI/2)*.28*s,y+.1*s+sin(i*PI/2)*.28*s,z+.33*s,.14*s,[1,1,.6],6)},
tv:(k,x,y,z,s,a,b)=>{k.box(a,x,y,z,2.4*s,1.9*s,1.1*s);k.box(b,x-.2*s,y,z+.56*s,1.6*s,1.4*s,.08*s);for(let i=0;i<4;i++)k.box([W,'#ffd84a','#4ad06a','#ff5ab0'][i],x-.75*s+i*.37*s,y,z+.6*s,.3*s,1.2*s,.06*s);for(const q of[-1,1]){k.cyl('#c9d3de',x+q*.4*s,y+1.4*s,z,.05*s,1.2*s,.05*s,5,[0,0,-q*.5]);k.sph(W,x+q*.7*s,y+1.95*s,z,.14*s,[1,1,1],6);k.box(K,x+q*.7*s,y-1.1*s,z,.3*s,.4*s,.6*s)}for(const q of[0,1])k.sph(K,x+.95*s,y+.4*s-q*.5*s,z+.58*s,.15*s,[1,1,.5],7)},
donut:(k,x,y,z,s,a,b)=>{k.tor('#e0a05a',x,y,z,.95*s,.5*s);k.tor(a,x,y,z+.14*s,.95*s,.47*s);for(let i=0;i<11;i++){const q=i*.571;k.box([b,W,'#ffe14a','#6ae0ff'][i%4],x+cos(q)*(.8+i%3*.15)*s,y+sin(q)*(.8+i%3*.15)*s,z+.6*s,.1*s,.3*s,.1*s,[0,0,i])}},
burger:(k,x,y,z,s,a,b)=>{k.cyl('#e8a14a',x,y-.75*s,z,1.25*s,.5*s,1.1*s,12);k.cyl('#7a4526',x,y-.32*s,z,1.32*s,.4*s,1.32*s,12);k.box('#ffd23a',x,y-.05*s,z,2.1*s,.14*s,2.1*s,[0,.4,0]);k.cyl(b,x,y+.12*s,z,1.38*s,.2*s,1.38*s,10);k.cyl('#e8453a',x,y+.28*s,z,1.2*s,.18*s,1.2*s,12);k.add(new T.SphereGeometry(1.3*s,12,6,0,PI*2,0,PI/2),a,[x,y+.36*s,z],[0,0,0],[1,.8,1]);for(let i=0;i<8;i++){const q=i*.785;k.sph('#fff1c8',x+cos(q)*.75*s,y+1.2*s,z+sin(q)*.75*s,.1*s,[1,.7,1],5)}},
sushi:(k,x,y,z,s,a,b)=>{k.cyl('#1f3a34',x,y,z,1.15*s,1.4*s,1.15*s,14,[PI/2,0,0]);k.cyl(W,x,y,z,.98*s,1.5*s,.98*s,14,[PI/2,0,0]);k.cyl(a,x-.2*s,y+.12*s,z,.38*s,1.58*s,.38*s,8,[PI/2,0,0]);k.cyl(b,x+.3*s,y-.2*s,z,.3*s,1.58*s,.3*s,8,[PI/2,0,0])},
cone:(k,x,y,z,s,a,b)=>{cone(k,'#e0a558',x,y-.75*s,z,.95*s,2*s,9,[PI,0,0]);k.sph(a,x,y+.55*s,z,1*s,[1,1,1],10);k.sph(b,x,y+1.45*s,z,.72*s,[1,1,1],9);k.sph('#e8304a',x,y+2.15*s,z,.28*s,[1,1,1],7)},
melon:(k,x,y,z,s,a,b)=>{const sl=(c,r,d)=>k.add(new T.CylinderGeometry(r*s,r*s,d*s,16,1,false,0,PI),c,[x,y+.7*s,z],[PI/2,PI/2,0]);sl('#2f9a4a',1.7,.6);sl('#e8ffd8',1.5,.66);sl(a,1.38,.72);for(let i=0;i<5;i++){const q=-.35-i*.61;for(const u of[-1,1])k.sph(K,x+cos(q)*.85*s,y+.7*s+sin(q)*.85*s,z+u*.36*s,.11*s,[.7,1.3,.5],5)}},
banana:(k,x,y,z,s,a,b)=>{for(const q of[-.5,0,.5])k.tube(a,[[x-.9*s,y+1.2*s,z+q*s],[x-.2*s,y-.3*s,z+q*1.1*s],[x+.3*s,y-.9*s,z+q*s],[x+1.2*s,y-1*s,z+q*.8*s]],.33*s);k.box(b,x-.95*s,y+1.4*s,z,.4*s,.6*s,1.2*s)},
berry:(k,x,y,z,s,a,b)=>{cone(k,a,x,y-.35*s,z,1.1*s,2.1*s,10,[PI,0,0]);k.sph(a,x,y+.55*s,z,1.08*s,[1,.55,1],10);for(let i=0;i<14;i++){const q=i*2.4,h=i/14;k.sph('#ffe9a0',x+cos(q)*(1.08-h*.7)*s,y+.5*s-h*1.3*s,z+sin(q)*(1.08-h*.7)*s,.09*s,[1,1.4,1],5)}for(let i=0;i<5;i++){const q=i*1.257;k.add(new T.OctahedronGeometry(.5*s),b,[x+cos(q)*.55*s,y+1.1*s,z+sin(q)*.55*s],[0,-q,.3],[1.3,.25,.6])}},
butter:(k,x,y,z,s,a,b)=>{for(const q of[-1,1]){k.sph(a,x+q*.95*s,y+.6*s,z,s,[.95,.85,.18],9);k.sph(b,x+q*.75*s,y-.65*s,z,.75*s,[.95,.85,.22],8);k.sph(W,x+q*1.1*s,y+.7*s,z+.17*s,.34*s,[1,1,.3],7);k.tube(K,[[x,y+.9*s,z],[x+q*.3*s,y+1.6*s,z],[x+q*.6*s,y+1.8*s,z]],.06*s)}k.sph(K,x,y,z,.26*s,[1,4,1],7)},
bee:(k,x,y,z,s,a,b)=>{for(let i=0;i<4;i++)k.sph(i%2?K:a,x,y-.7*s+i*.5*s,z,.85*s-abs(i-1.5)*.12*s,[1,.5,1],10);for(const q of[-1,1]){k.sph('#e8f8ff',x+q*1.1*s,y+.4*s,z-.3*s,.8*s,[1,.55,.15],8);k.sph(K,x+q*.32*s,y+.95*s,z+.62*s,.16*s,[1,1,1],6)}cone(k,K,x,y-1.3*s,z,.22*s,.7*s,5,[PI,0,0])},
cat:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,1.15*s,[1.1,.95,.9],11);for(const q of[-1,1]){cone(k,a,x+q*.7*s,y+1.1*s,z,.48*s,.95*s,4,[0,0,-q*.2]);cone(k,b,x+q*.7*s,y+1.05*s,z+.16*s,.27*s,.6*s,4,[0,0,-q*.2]);k.sph(K,x+q*.42*s,y+.15*s,z+.95*s,.2*s,[.8,1.3,.6],7);for(const u of[0,1])k.box(W,x+q*1.1*s,y-.2*s-u*.22*s,z+.8*s,.8*s,.05*s,.05*s,[0,0,q*(u-.5)*.4])}k.sph(b,x,y-.15*s,z+1.05*s,.14*s,[1.3,1,1],6);k.sph(W,x,y-.4*s,z+.85*s,.38*s,[1.3,.8,.6],8)},
frog:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,1.15*s,[1.2,.85,.95],11);for(const q of[-1,1]){k.sph(a,x+q*.65*s,y+.85*s,z+.2*s,.45*s,[1,1,1],8);k.sph(W,x+q*.65*s,y+.9*s,z+.5*s,.32*s,[1,1,.7],8);k.sph(K,x+q*.65*s,y+.92*s,z+.72*s,.16*s,[1,1,.7],6);k.sph('#ff9ab0',x+q*.85*s,y-.1*s,z+.85*s,.18*s,[1,.7,.5],6)}k.box(b,x,y-.25*s,z+1.05*s,1.5*s,.12*s,.14*s)},
crab:(k,x,y,z,s,a,b)=>{for(const q of[-1,1])k.tube(a,[[x,y-1*s,z],[x+q*1*s,y-.2*s,z],[x+q*.85*s,y+.9*s,z],[x+q*.2*s,y+1.4*s,z]],.42*s);for(let i=0;i<3;i++)for(const q of[-1,1])k.sph(b,x+q*(.62-i*.05)*s,y-.2*s+i*.4*s,z,.13*s,[1,1,1],5);k.sph(a,x,y-1.1*s,z,.6*s,[1,1,1],8)},
shell:(k,x,y,z,s,a,b)=>{for(let i=0;i<7;i++){const q=-1.05+i*.35;k.add(new T.SphereGeometry(1,7,5),i%2?b:a,[x+sin(q)*.95*s,y+cos(q)*.95*s-.5*s,z],[0,0,-q],[.32*s,1.15*s,.35*s])}k.sph('#fffaf0',x,y-.35*s,z+.45*s,.45*s,[1,1,1],10)},
dice:(k,x,y,z,s,a,b)=>{k.box(a,x,y,z,1.9*s,1.9*s,1.9*s);const d=(u,v,q)=>k.sph(b,x+(q==0?u:q==1?.95*s:u),y+(q==2?.95*s:v),z+(q==0?.95*s:q==1?u:v),.2*s,[1,1,1],7);for(const u of[-.5,.5])for(const v of[-.5,0,.5])d(u*s,v*s,0);for(const u of[-.5,0,.5])d(u*s,u*s,1);d(0,0,2)},
rook:(k,x,y,z,s,a,b)=>{k.cyl(a,x,y-1*s,z,1*s,.5*s,.85*s,10);k.cyl(a,x,y,z,.7*s,1.6*s,.6*s,10);k.cyl(b,x,y+.85*s,z,.95*s,.45*s,.95*s,10);for(let i=0;i<5;i++){const q=i*1.257;k.box(b,x+cos(q)*.7*s,y+1.3*s,z+sin(q)*.7*s,.42*s,.5*s,.42*s,[0,-q,0])}},
spade:(k,x,y,z,s,a,b)=>{k.box(W,x,y,z,2*s,2.7*s,.25*s);ext(k,a,spadeP,x,y,z,s*.75,.6);for(const q of[-1,1])k.box(b,x+q*.75*s,y+q*1.05*s,z,.25*s,.35*s,.4*s)},
hour:(k,x,y,z,s,a,b)=>{for(const q of[-1,1]){k.cyl(a,x,y+q*1.4*s,z,1.1*s,.3*s,1.1*s,10);k.cyl('#cfeeff',x,y+q*.65*s,z,q>0?.2*s:.9*s,1.2*s,q>0?.9*s:.2*s,10);k.cyl(a,x+q*.9*s,y,z,.12*s,2.8*s,.12*s,6)}cone(k,b,x,y-.9*s,z,.85*s,.8*s,10)},
ufo:(k,x,y,z,s,a,b)=>{k.sph(a,x,y-.1*s,z,1.6*s,[1,.32,1],14);k.sph('#bff4ff',x,y+.3*s,z,.75*s,[1,1,1],10);k.sph(b,x,y+.35*s,z,.35*s,[1,1.3,1],8);for(let i=0;i<8;i++){const q=i*.785;k.sph(b,x+cos(q)*1.35*s,y-.2*s,z+sin(q)*1.35*s,.17*s,[1,1,1],6)}},
planet:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,s,[1,1,1],14);k.sph(b,x,y+.25*s,z,.99*s,[1,.22,1],14);k.add(new T.TorusGeometry(1.65*s,.2*s,4,28),b,[x,y,z],[PI/2-.35,.25,0],[1,1,.35])},
rock:(k,x,y,z,s,a,b)=>{k.add(new T.DodecahedronGeometry(1.2*s),a,[x,y,z],[.4,.3,.2],[1,1.1,.95]);for(let i=0;i<6;i++){const q=i*2.4;k.ico(b,x+cos(q)*.85*s,y+(i/3-.85)*.9*s,z+sin(q)*.85*s,.33*s)}},
cloud:(k,x,y,z,s,a,b)=>{for(const [u,v,r] of[[-.9,-.1,.7],[0,.25,1],[.9,-.05,.75],[.3,-.35,.7],[-.4,-.35,.65]])k.sph(a,x+u*s,y+v*s,z,r*s,[1,.85,.8],9);ext(k,b,boltP,x,y-1.35*s,z+.2*s,s*.7,.4)},
twist:(k,x,y,z,s,a,b)=>{for(let i=0;i<6;i++)k.add(new T.TorusGeometry((.35+i*.23)*s,.2*s,6,16),i%2?b:a,[x+sin(i*1.3)*.16*s,y-1.2*s+i*.48*s,z],[PI/2+.12*sin(i),0,0])},
arch:(k,x,y,z,s)=>{['#ff4a5a','#ff9a3a','#ffe14a','#4ad06a','#4a9aff','#a45cff'].forEach((c,i)=>k.tor(c,x,y-.6*s,z,(1.6-i*.2)*s,.13*s,[0,0,0],PI));for(const q of[-1,1])k.sph(W,x+q*1.1*s,y-.7*s,z,.55*s,[1.2,.8,1],8)},
atom:(k,x,y,z,s,a,b)=>{for(let i=0;i<3;i++)k.add(new T.TorusGeometry(1.35*s,.1*s,5,24),a,[x,y,z],[1.2,i*1.047,0]);k.sph(b,x,y,z,.5*s,[1,1,1],10);for(let i=0;i<3;i++){const q=i*2.094;k.sph(b,x+cos(q)*1.3*s,y+sin(q)*.6*s,z+.4*s,.2*s,[1,1,1],6)}},
rad:(k,x,y,z,s,a,b)=>{k.cyl(a,x,y,z,1.4*s,.45*s,1.4*s,18,[PI/2,0,0]);for(let i=0;i<3;i++){const q=PI/2+i*2.094;ext(k,b,[[cos(q-.45)*.35,sin(q-.45)*.35],[cos(q-.5)*1.15,sin(q-.5)*1.15],[cos(q)*1.25,sin(q)*1.25],[cos(q+.5)*1.15,sin(q+.5)*1.15],[cos(q+.45)*.35,sin(q+.45)*.35]],x,y,z,s,.6)}k.cyl(b,x,y,z,.22*s,.75*s,.22*s,9,[PI/2,0,0])},
dragon:(k,x,y,z,s,a,b)=>{k.box(a,x,y,z,1.5*s,1.3*s,1.5*s);k.box(a,x,y-.25*s,z+1.15*s,1.1*s,.7*s,1.3*s);k.box(b,x,y-.72*s,z+1*s,1*s,.25*s,1.2*s,[.2,0,0]);for(const q of[-1,1]){k.tube(b,[[x+q*.5*s,y+.6*s,z-.3*s],[x+q*.9*s,y+1.4*s,z-.7*s],[x+q*.7*s,y+2.1*s,z-1*s]],.2*s);k.sph('#ffe14a',x+q*.62*s,y+.25*s,z+.72*s,.22*s,[1,1,1],7);k.sph(K,x+q*.3*s,y,z+1.82*s,.1*s,[1,1,1],5);for(let i=0;i<3;i++)cone(k,W,x+q*.45*s,y-.62*s,z+.8*s+i*.35*s,.1*s,.35*s,4,[PI,0,0]);ext(k,b,[[0,0],[q*1.2,.6],[q*1,-.1],[q*1.1,-.7]],x+q*.7*s,y,z-.3*s,s,.15)}for(let i=0;i<3;i++)cone(k,b,x,y+.85*s,z+.4*s-i*.5*s,.22*s,.6*s,4)},
uni:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,s,[.8,1,1],10);k.sph(a,x,y-.4*s,z+.85*s,.6*s,[.85,.8,1.2],9);for(let i=0;i<5;i++)k.cyl(i%2?W:'#ffd84a',x,y+1*s+i*.3*s,z+.55*s+i*.1*s,(.26-i*.045)*s,.32*s,(.22-i*.045)*s,7,[.3,0,0]);['#ff6ab0','#ffd84a','#6ae0ff','#a87aff'].forEach((c,i)=>k.sph(c,x,y+.95*s-i*.5*s,z-.55*s-i*.18*s,.45*s,[.9,1,1],7));for(const q of[-1,1]){cone(k,a,x+q*.5*s,y+1.05*s,z,.2*s,.6*s,5);k.sph(K,x+q*.68*s,y+.1*s,z+.55*s,.16*s,[.6,1.2,1],6)}},
bird:(k,x,y,z,s,a,b,c)=>{k.sph(a,x,y,z,.9*s,[1,1.1,1],10);cone(k,b,x,y-.05*s,z+1.05*s,.3*s,.9*s,5,[PI/2,0,0]);for(const q of[-1,1]){k.sph(K,x+q*.45*s,y+.25*s,z+.7*s,.16*s,[1,1,1],6);S.wing(k,x+q*.6*s,y,z-.2*s,1.05*s,a,b,c,q)}for(let i=0;i<3;i++)cone(k,[b,'#ffe27a',b][i],x+(i-1)*.3*s,y+1.25*s,z-.2*s,.2*s,1*s,5,[0,0,-(i-1)*.35])},
octo:(k,x,y,z,s,a,b)=>{k.sph(a,x,y+.5*s,z,1.15*s,[1,1.1,1],11);for(let i=0;i<7;i++){const q=i*.9;k.tube(a,[[x+cos(q)*.5*s,y-.3*s,z+sin(q)*.5*s],[x+cos(q)*1.2*s,y-.9*s,z+sin(q)*1.2*s],[x+cos(q)*1.75*s,y-.55*s,z+sin(q)*1.75*s]],.22*s)}for(const q of[-1,1]){k.sph(W,x+q*.42*s,y+.5*s,z+.95*s,.32*s,[1,1,.7],8);k.sph(K,x+q*.42*s,y+.5*s,z+1.17*s,.16*s,[1,1,.7],6)}for(let i=0;i<4;i++)k.sph(b,x+cos(i*2)*.7*s,y+1.4*s,z+sin(i*2)*.6*s,.2*s,[1,.6,1],6)},
scythe:(k,x,y,z,s,a,b,c,d=1)=>{ext(k,a,[[0,-.9],[-.25,.7],[d*.8,1.6],[d*2.3,1.2],[d*1,1],[d*.35,.4],[.25,-.9]],x,y,z,s,.25);oct(k,b,x,y+.5*s,z+.3*s,.4*s)},
horn:(k,x,y,z,s,a,b,c,d=1)=>{k.tube(a,[[x,y-1*s,z],[x+d*.9*s,y-.2*s,z],[x+d*.95*s,y+1*s,z],[x+d*.2*s,y+1.8*s,z]],.42*s);for(let i=0;i<3;i++)k.tor(b,x+d*(.55+.17*i)*s,y-.55*s+i*.5*s,z,.45*s,.1*s,[PI/2,0,0]);cone(k,b,x+d*.02*s,y+2.05*s,z,.3*s,.8*s,6,[0,0,d*.9])},
helm:(k,x,y,z,s,a,b,c)=>{k.sph(a,x,y+.2*s,z,1.15*s,[1,1.05,1],11);k.cyl(a,x,y-.6*s,z,1.15*s,1.1*s,1.15*s,11);k.box(K,x,y,z+1.05*s,1.5*s,.3*s,.3*s);k.box(b,x,y-.3*s,z+1.12*s,.2*s,1.7*s,.3*s);for(let i=0;i<5;i++)k.sph(c,x,y+1.3*s-abs(i-1)*.12*s,z+.5*s-i*.4*s,.38*s,[.6,1.2,1],7)},
kabuto:(k,x,y,z,s,a,b)=>{k.add(new T.SphereGeometry(1.25*s,12,6,0,PI*2,0,PI/2),a,[x,y,z]);k.cyl(b,x,y-.1*s,z,1.7*s,.35*s,1.2*s,12);k.box(K,x,y-.6*s,z+.6*s,1.4*s,.9*s,.9*s);for(const q of[-1,1]){k.sph('#ff4a3a',x+q*.35*s,y-.5*s,z+1.07*s,.14*s,[1.4,.7,1],6);ext(k,b,[[0,0],[q*.4,1.1],[q*1.3,2],[q*.8,.8],[q*.3,-.1]],x,y+.5*s,z+1.1*s,s,.15)}k.cyl(b,x,y+.6*s,z+1.15*s,.32*s,.2*s,.32*s,9,[PI/2,0,0])},
shuriken:(k,x,y,z,s,a,b)=>{ext(k,a,poly(8,i=>i%2?.5:1.75),x,y,z,s,.25,.2);k.cyl(b,x,y,z,.42*s,.5*s,.42*s,9,[PI/2,0,0]);k.cyl(K,x,y,z,.2*s,.6*s,.2*s,8,[PI/2,0,0])},
ankh:(k,x,y,z,s,a,b)=>{k.tor(a,x,y+.75*s,z,.6*s,.25*s);k.box(a,x,y-.55*s,z,.45*s,1.6*s,.45*s);k.box(a,x,y-.05*s,z,2*s,.42*s,.45*s);k.sph(b,x,y-.05*s,z+.25*s,.28*s,[1,1,1],7)},
hat:(k,x,y,z,s,a,b)=>{k.cyl(a,x,y-.7*s,z,1.7*s,.2*s,1.7*s,14);cone(k,a,x,y+.45*s,z,1.05*s,2.3*s,10);k.cyl(b,x,y-.42*s,z,1.02*s,.36*s,.94*s,10);ext(k,b,poly(10,i=>i%2?.17:.4),x,y+.5*s,z+.65*s,s,.15);cone(k,a,x+.35*s,y+1.65*s,z,.28*s,1*s,6,[0,0,-1])},
cowhat:(k,x,y,z,s,a,b)=>{k.sph(a,x,y-.6*s,z,1.8*s,[1,.18,.75],14);k.cyl(a,x,y+.2*s,z,.95*s,1.5*s,.75*s,10);k.cyl(b,x,y-.25*s,z,1*s,.32*s,.97*s,10);k.box(K,x,y+.95*s,z,.3*s,.15*s,1.1*s)},
bat:(k,x,y,z,s,a,b)=>{k.sph(a,x,y,z,.7*s,[1,1.05,1],9);for(const q of[-1,1]){ext(k,a,[[q*.3,.3],[q*1.2,1.2],[q*2.3,.7],[q*1.9,-.3],[q*1.5,.05],[q*1.1,-.5],[q*.8,0],[q*.3,-.4]],x,y,z,s,.12);cone(k,a,x+q*.35*s,y+.8*s,z,.2*s,.6*s,4);k.sph(b,x+q*.27*s,y+.12*s,z+.58*s,.17*s,[1,1,1],6);cone(k,W,x+q*.18*s,y-.35*s,z+.6*s,.08*s,.3*s,4,[PI,0,0])}},
clown:(k,x,y,z,s,a,b)=>{k.sph('#ffe4cc',x,y,z,1.05*s,[1,1,1],11);for(const q of[-1,1]){for(let i=0;i<3;i++)k.sph(a,x+q*(.95+.12*(i%2))*s,y+.6*s-i*.45*s,z-.1*s,.45*s,[1,1,1],8);k.sph(K,x+q*.38*s,y+.25*s,z+.9*s,.16*s,[.8,1.6,.6],6)}k.sph('#ff3a4a',x,y-.05*s,z+1.1*s,.32*s,[1,1,1],8);k.box('#ff3a4a',x,y-.5*s,z+.88*s,.8*s,.16*s,.2*s);cone(k,b,x,y+1.45*s,z,.55*s,1.3*s,9);k.sph(a,x,y+2.1*s,z,.25*s,[1,1,1],7)},
robot:(k,x,y,z,s,a,b)=>{k.box(a,x,y,z,2*s,1.6*s,1.5*s);k.box(K,x,y+.1*s,z+.76*s,1.6*s,.8*s,.1*s);for(const q of[-1,1]){k.sph(b,x+q*.4*s,y+.1*s,z+.82*s,.24*s,[1,1,.5],8);k.cyl(b,x+q*1.1*s,y,z,.35*s,.3*s,.35*s,9,[0,0,PI/2])}k.cyl(a,x,y+1.1*s,z,.08*s,.7*s,.08*s,5);k.sph(b,x,y+1.5*s,z,.25*s,[1,1,1],7);for(let i=0;i<4;i++)k.box(b,x-.45*s+i*.3*s,y-.55*s,z+.77*s,.16*s,.2*s,.08*s)},
pumpkin:(k,x,y,z,s,a,b)=>{for(let i=0;i<8;i++){const q=i*.785;k.sph(a,x+cos(q)*.5*s,y,z+sin(q)*.5*s,.85*s,[.75,1,.75],8)}k.cyl('#4a7a3a',x,y+.95*s,z,.2*s,.6*s,.12*s,6,[0,0,.2]);for(const q of[-1,1])ext(k,b,[[0,.35],[-.32,-.2],[.32,-.2]],x+q*.45*s,y+.2*s,z+1.05*s,s,.15);ext(k,b,[[-.7,.1],[-.35,-.05],[0,.1],[.35,-.05],[.7,.1],[.35,-.4],[-.35,-.4]],x,y-.3*s,z+1.08*s,s,.15)},
hand:(k,x,y,z,s,a,b)=>{k.box(a,x,y-.5*s,z,1.5*s,1.4*s,.7*s);for(let i=0;i<4;i++)k.tube(a,[[x-.57*s+i*.38*s,y+.1*s,z],[x-.65*s+i*.43*s,y+.9*s,z+.05*s],[x-.6*s+i*.4*s,y+1.4*s-abs(i-1.5)*.15*s,z+.4*s]],.2*s);k.tube(a,[[x+.7*s,y-.8*s,z],[x+1.25*s,y-.3*s,z+.1*s],[x+1.2*s,y+.3*s,z+.35*s]],.22*s);k.cyl(b,x,y-1.25*s,z,.75*s,.4*s,.8*s,9)},
cactus:(k,x,y,z,s,a,b)=>{k.cyl(a,x,y,z,.55*s,2.4*s,.55*s,9);k.sph(a,x,y+1.2*s,z,.55*s,[1,1,1],9);for(const q of[-1,1])k.tube(a,[[x+q*.4*s,y-.3*s+q*.2*s,z],[x+q*1.15*s,y-.1*s+q*.2*s,z],[x+q*1.15*s,y+.8*s+q*.2*s,z]],.3*s);k.sph(b,x,y+1.75*s,z,.36*s,[1.3,.7,1.3],7);for(let i=0;i<8;i++)k.box('#fff8d0',x+cos(i*2.1)*.56*s,y-1*s+i*.28*s,z+sin(i*2.1)*.56*s,.07*s,.07*s,.3*s,[0,-i*2.1+PI/2,0])},
pot:(k,x,y,z,s,a,b)=>{k.sph(a,x,y-.2*s,z,1.15*s,[1,1.05,1],11);k.cyl(a,x,y+.95*s,z,.72*s,.35*s,.85*s,11);k.cyl(b,x,y+1.05*s,z,.6*s,.4*s,.6*s,11);for(let i=0;i<3;i++)k.tube(b,[[x+cos(i*2.1)*.6*s,y+1.1*s,z+sin(i*2.1)*.6*s],[x+cos(i*2.1)*1*s,y+.8*s,z+sin(i*2.1)*1*s],[x+cos(i*2.1)*1.2*s,y+(-.1-i*.15)*s,z+sin(i*2.1)*1.2*s]],.2*s)},
chest:(k,x,y,z,s,a,b)=>{k.box(a,x,y-.4*s,z,2.3*s,1.1*s,1.5*s);k.cyl(a,x,y+.5*s,z-.35*s,.78*s,2.3*s,.78*s,10,[0,0,PI/2]);for(const q of[-1,0,1])k.box(b,x+q*1*s,y-.4*s,z,.25*s,1.15*s,1.6*s);for(let i=0;i<8;i++)k.sph(b,x-.8*s+i*.23*s,y+.25*s,z+.5*s+(i%2)*.15*s,.27*s,[1,1,.5],7)},
cross:(k,x,y,z,s,a,b)=>{ext(k,a,crossP,x,y,z,s*1.1,.5);k.box(b,x,y,z+.33*s,.4*s,.4*s,.15*s)},
shield:(k,x,y,z,s,a,b)=>{ext(k,a,shieldP,x,y,z,s*1.25,.3);ext(k,b,shieldP,x,y,z+.12*s,s*.9,.3);oct(k,a,x,y+.05*s,z+.4*s,.5*s,[1,1.3,.6])},
disco:(k,x,y,z,s,a,b)=>{k.add(new T.SphereGeometry(1.3*s,12,8),a,[x,y,z]);for(let i=0;i<30;i++){const h=1-2*(i+.5)/30,r=Math.sqrt(1-h*h),q=i*2.4;k.box(i%2?b:W,x+cos(q)*r*1.27*s,y+h*1.27*s,z+sin(q)*r*1.27*s,.26*s,.26*s,.26*s,[0,-q,0])}k.cyl('#7a7f92',x,y+1.45*s,z,.25*s,.4*s,.25*s,7)},
hole:(k,x,y,z,s,a,b)=>{k.sph('#08060f',x,y,z,.95*s,[1,1,1],13);k.add(new T.TorusGeometry(1.5*s,.3*s,5,28),a,[x,y,z],[PI/2-.45,.2,0],[1,1,.4]);k.add(new T.TorusGeometry(1.95*s,.14*s,4,28),b,[x,y,z],[PI/2-.45,.2,0],[1,1,.4]);k.tor(b,x,y,z,1.03*s,.09*s)},
};
// ---- корпус: H(k,a,b,c)
const H={
rod:(k,a,b)=>{k.cyl(a,0,5.6,0,.62,9.4,.52,10);for(const y of[2.4,5.4,9.6])k.cyl(b,0,y,0,.85,.4,.85,10)},
twist:(k,a,b)=>{for(let i=0;i<20;i++)k.box(i%2?a:b,0,1.2+i*.46,0,1.15,.5,1.15,[0,i*.35,0])},
gem:(k,a,b)=>{oct(k,a,0,5.6,0,1.25,[1,4,1]);for(const s of[-1,1])oct(k,b,s*.8,4,.3,.5,[1,3.4,1],[0,0,-s*.12])},
blade:(k,a,b)=>{ext(k,a,[[0,-1.2],[-.95,.6],[-.95,8.6],[.95,8.6],[.95,.6]],0,1.2,0,1,.35);k.box(b,0,5.4,0,.4,8,.7)},
column:(k,a,b)=>{k.cyl(a,0,5.4,0,.8,8.2,.68,12);for(let i=0;i<8;i++){const q=i*.785;k.cyl(b,cos(q)*.75,5.4,sin(q)*.75,.13,8,.12,5)}k.box(b,0,9.8,0,2.1,.5,2.1);k.box(b,0,1.3,0,2,.5,2)},
candy:(k,a,b)=>{for(let i=0;i<15;i++)k.cyl(i%2?a:b,0,1.1+i*.6,0,.72,.6,.72,10,[.12,0,.12])},
bamboo:(k,a,b)=>{for(let i=0;i<5;i++){k.cyl(a,0,1.8+i*1.9,0,.68,1.8,.6,9);k.cyl(b,0,2.72+i*1.9,0,.78,.2,.78,9)}for(const s of[-1,1])k.add(new T.OctahedronGeometry(.9),b,[s*1.1,6+s,.2],[0,0,s*.7],[1.4,.35,.2])},
zig:(k,a,b)=>{for(let i=0;i<6;i++){k.box(a,i%2?.35:-.35,1.4+i*1.65,0,.95,2,.8,[0,0,i%2?.42:-.42]);k.box(b,i%2?.35:-.35,1.4+i*1.65,.3,.4,1.7,.4,[0,0,i%2?.42:-.42])}},
bone:(k,a,b)=>{k.cyl(a,0,5.5,0,.5,8.4,.5,8);for(let i=0;i<6;i++){k.sph(a,0,2.2+i*1.35,0,.72,[1,.62,1],8);for(const s of[-1,1])cone(k,b,s*.9,2.2+i*1.35,0,.2,.9,5,[0,0,-s*PI/2])}},
box:(k,a,b)=>{k.box(a,0,5.5,0,1.5,9.2,1.3);for(const s of[-1,1])k.box(b,0,5.5,s*.68,.35,8.6,.1);for(let i=0;i<4;i++)k.box(b,0,2+i*2.2,0,1.75,.3,1.55)},
helix:(k,a,b)=>{for(const s of[0,PI]){const p=[];for(let i=0;i<=16;i++){const q=i*.55+s;p.push([cos(q)*.8,.9+i*.58,sin(q)*.8])}k.tube(s?a:b,p,.32)}for(let i=0;i<8;i++){const q=i*1.1+.5;k.box(W,0,1.7+i*1.1,0,1.5,.16,.16,[0,-q,0])}},
beads:(k,a,b)=>{for(let i=0;i<9;i++)k.sph(i%2?a:b,0,1.2+i*1.08,0,.78-.12*(i%2),[1,.85,1],10)},
glass:(k,a,b)=>{k.cyl(a,0,5.4,0,.95,7.6,.95,12);for(let i=0;i<7;i++)k.sph(b,cos(i*2)*.6,2.4+i*1,sin(i*2)*.6+.25,.42,[1,1,1],7);for(const y of[1.4,9.4])k.cyl('#5b6675',0,y,0,1.2,.7,1.2,12)},
vine:(k,a,b)=>{k.tube(a,[[0,.6,0],[.45,3,.2],[-.4,5.6,-.2],[.35,8,.2],[0,10,0]],.6);const p=[];for(let i=0;i<=14;i++)p.push([cos(i*.9)*.9,.8+i*.64,sin(i*.9)*.9]);k.tube(b,p,.2);for(let i=0;i<5;i++)k.add(new T.OctahedronGeometry(.6),b,[cos(i*2.2)*1.3,2+i*1.6,sin(i*2.2)*1.3],[0,-i*2.2,.4],[1.3,.3,.7])},
scale:(k,a,b)=>{for(let i=0;i<10;i++)cone(k,i%2?b:a,0,1.6+i*.92,0,1.05-i*.03,1.5,7,[PI,i*.4,0])},
pencil:(k,a,b)=>{k.cyl(a,0,5.8,0,.8,7.8,.8,6);cone(k,'#f0cfa0',0,1.2,0,.8,1.6,6,[PI,0,0]);cone(k,K,0,.62,0,.27,.55,6,[PI,0,0]);k.cyl('#c9d3de',0,9.6,0,.86,.5,.86,10);k.cyl(b,0,10.1,0,.8,.6,.8,10)}};
// ---- роги: повертають місце вістря [x,y]
const A={
arc:(k,a)=>{k.tor(a,0,4.9,0,4,.66,[0,0,PI],PI);return[4,5.4]},
vee:(k,a,b)=>{for(const s of[-1,1]){k.box(a,s*2.3,2.6,0,5.7,.95,.95,[0,0,s*.72]);k.sph(b,s*4.3,4.5,0,.7,[1,1,1],8)}return[4.4,5.6]},
square:(k,a,b)=>{k.box(a,0,1.2,0,8.6,1.1,1.1);for(const s of[-1,1]){k.box(a,s*4,3.2,0,1.1,4.2,1.1);k.box(b,s*4,1.2,0,1.4,1.4,1.4)}return[4,6]},
double:(k,a,b)=>{k.tor(a,0,4.9,0,4.2,.5,[0,0,PI],PI);k.tor(b,0,5.4,0,2.7,.38,[0,0,PI],PI);for(const s of[-1,1])cone(k,b,s*2.7,6,0,.5,1.4,5);return[4.2,5.6]},
horns:(k,a,b)=>{for(const s of[-1,1]){k.tube(a,[[0,1,0],[s*3,1,0],[s*5,3,0],[s*4.7,5.2,0],[s*3.7,6,0]],.7);for(let i=0;i<3;i++)k.tor(b,s*(1.6+i*1.15),1+i*.5,0,.78,.15,[0,PI/2,s*.3*i])}return[4,6.6]},
zig:(k,a,b)=>{for(const s of[-1,1]){k.box(a,s*1.3,1.4,0,3,.9,.8,[0,0,s*.5]);k.box(a,s*2.9,1.9,0,1.9,.9,.8,[0,0,-s*.6]);k.box(a,s*3.9,3.2,0,3.6,.9,.8,[0,0,s*1.15]);k.box(b,s*3.9,3.2,.3,3,.35,.4,[0,0,s*1.15])}return[4.5,5.6]},
wings:(k,a,b)=>{for(const s of[-1,1]){k.tube(a,[[0,1,0],[s*2.2,1.4,0],[s*3.8,3.4,0],[s*4.3,5,0]],.6);for(let i=0;i<5;i++)k.add(new T.SphereGeometry(1,7,5),i%2?a:b,[s*(1.6+i*.75),.7+i*.62,-.2],[0,0,s*(.5+i*.12)],[.32,1.5-i*.08,.2])}return[4.3,5.9]},
curl:(k,a,b)=>{for(const s of[-1,1]){const p=[[0,.8,0]];for(let i=0;i<=12;i++){const q=-PI/2+i*.5;const r=2.7-i*.15;p.push([s*(2.5+cos(q)*r),3.4+sin(q)*r,0])}k.tube(a,p,.5);k.sph(b,s*2.6,3.6,0,.7,[1,1,1],9)}return[4.9,6]},
ring:(k,a,b)=>{k.tor(a,0,3.9,0,3.6,.55);for(let i=0;i<8;i++){const q=i*.785;k.sph(b,cos(q)*3.6,3.9+sin(q)*3.6,.35,.42,[1,1,1],7)}return[4.6,5.4]},
chain:(k,a,b)=>{for(const s of[-1,1])for(let i=0;i<6;i++){const q=-PI/2+i*.3;k.tor(i%2?a:b,s*cos(q)*4,4.9+sin(q)*4,0,.62,.22,[i%2?PI/2:0,0,s*(q+PI/2)])}return[4.1,5.9]},
steps:(k,a,b)=>{for(const s of[-1,1])for(let i=0;i<5;i++)k.box(i%2?a:b,s*(.7+i*.85),1+i*.85,0,1.2,1.2,1.2);return[4.2,6]},
beads:(k,a,b)=>{for(const s of[-1,1])for(let i=0;i<7;i++){const q=-PI/2+i*.25;k.sph(i%2?a:b,s*cos(q)*4,4.9+sin(q)*4,0,.62,[1,1,1],9)}return[4.1,6]},
saw:(k,a,b)=>{k.tor(a,0,4.9,0,4,.6,[0,0,PI],PI);for(let i=0;i<9;i++){const q=PI+(i+.5)/9*PI;cone(k,b,cos(q)*4.9,4.9+sin(q)*4.9,0,.42,1.3,4,[0,0,q-PI/2])}return[4,5.6]},
tent:(k,a,b)=>{for(const s of[-1,1]){k.tube(a,[[0,1.2,0],[s*1.8,.3,.6],[s*3.8,1.4,.2],[s*4.8,3.6,-.2],[s*4.3,5.4,0]],.72);for(let i=0;i<5;i++)k.sph(b,s*(1.4+i*.75),.55+i*i*.17,.75-i*.12,.28,[1,1,.6],6)}return[4.3,6]}};
// ім'я: [корпус, роги, вістря, верхівка, a, b, c]
const D=`cactus bamboo curl leaf cactus 4fae55 2f7d3f ff7ac0
bamboo bamboo vee leaf moon 8ccf4a 4f8f2f ffe9a0
honey beads arc bee bee ffb52a d97f14 fff0b0
pumpkin vine horns pumpkin pumpkin ff8a24 4a7a3a ffe14a
shark blade saw blade fish 7f9fb8 dfeaf2 ff5a5a
pizza rod square star melon ffb84a e8453a fff0c0
music box curl note note a45cff ffd84a ffffff
soccer rod ring soccer soccer ffffff 22242e 4ad06a
basket column arc ball ball ff8a3a 2a2024 ffd0a0
robot box square robot robot b8c4d4 3ad6ff ff5a5a
knight blade vee shield helm c9d3de 4a6ad0 e8453a
samurai blade horns shuriken kabuto c8322b ffcf4a 26262e
ninja rod chain shuriken shuriken 3a3f56 c9d3de ff4a5a
viking twist double axe horn b0683a c9d3de ffd84a
pharaoh column horns ankh ankh ffcf4a 2f6fd0 3fd8d0
wizard twist curl star hat 5a4ad6 ffe14a 9affff
vampire bone wings bat bat 5a1f3a ff3a4a e8d0e0
witch vine curl pot hat 6a3a8e 8aff4a ff9a2a
zombie bone horns hand hand 7fae5a 5a4a68 d8ff9a
clown candy beads clown clown ff4a7a 4ad0ff ffe14a
cowboy rod horns star cowhat a8663a ffd84a f4e0c0
bricks box steps brick brick ff4a4a ffd84a 4a9aff
rubik box square rubik rubik ff5a4a ffffff ff9a3a
pixel box steps cube heart 4ad06a 2a7a3a ffe14a
gamer box vee pad pad 3f4668 ff5ab0 4affd0
disco beads ring disco disco c8d0ff ff5af0 5affff
retro box curl tv tv ff8a5a 6af0ff ffe9a0
donut candy ring donut donut ff7fc0 fff2f8 ffe14a
burger column arc burger burger f0a850 7ac84a ff5a3a
sushi bamboo double sushi sushi ff8a6a ffd84a 1f3a34
icecream candy curl cone cone ffb0d8 a8f0ff ff5a7a
melon beads arc melon melon ff4a5a 2f9a4a ffffff
banana vine horns banana banana ffe14a 7a5a2a fff6b0
berry vine curl berry berry ff3a5a 4fae55 ffd0d8
shroom vine tent shroom shroom ff4a4a fff4e0 ffd0a0
butterfly vine wings butter butter ff8a3a 5ac8ff ffe14a
hive beads vee bee crown ffd23a 3a2a1a fff0b0
cat rod curl cat cat ffb060 ff8ab0 ffffff
frog vine tent frog frog 5fd05a 2f8a4a ffe14a
octopus vine tent octo octo c05aff ffb0e8 7affff
crab scale tent crab crab ff5a3a ffc0a0 ffe14a
pearl column wings shell shell ffd0e4 b8a0ff ffffff
diver rod ring fish bomb 4a6a8a ffcf4a 6affff
treasure rod double crown chest a8663a ffd23a ff4a6a
dice box steps dice dice ffffff e8304a 2a2a36
chess column square rook crown f4ead8 3a3440 d8b46a
cards box vee spade spade 22242e e8304a ffffff
hourglass glass double hour hour e8b84a ffe0a0 5affdc
rocket rod vee rocket rocket ff4a4a c9d3de ffb02a
ufo box ring ufo ufo a8b4c8 8aff4a 5affff
saturn gem ring planet planet ffb86b ff6bea 8a5cff
meteor scale saw rock rock 5a4a58 ff7a24 ffd84a
moon gem curl moon moon fff0b8 8a8ad8 ffffff
sun rod saw sun sun ffc62a ff7a1a fff4b0
storm zig zig bolt cloud 5a6a9a ffe14a bfe0ff
tornado twist curl twist twist b8d0e0 6a8aa8 ffffff
rainbow candy curl arch arch ff6ab0 6ae0ff ffe14a
aurora helix wings star moon 5affb0 7a5aff c0ffff
ruby gem vee gem gem ff2a4a ff8a9a ffd84a
emerald gem square gem crystal 1fc86a 9affb8 ffd84a
sapphire gem double gem gem 2a6aff 9ac8ff ffffff
amethyst gem horns crystal crystal 9a4aff d8a8ff ffe14a
diamond gem wings gem gem bff4ff ffffff 7ae0ff
gold column double crown crown ffc82a fff0a0 ff3a5a
obsidian gem saw crystal eye 2a1f3a a03aff ff5af0
plasma glass zig atom atom 6a3aff ff6af0 6affff
radio glass square rad rad ffe12a 2a2a22 8aff3a
laser box vee arrow eye 2a2f4a ff2a4a ffb0b8
hologram helix ring cube atom 3ae0ff b0f8ff ff5af0
cyber box saw dragon dragon 2a2f4a 2affd0 ff2fd0
phoenix scale wings flame bird ff5a1f ffc62a fff4b0
unicorn candy wings heart uni ffffff ffb0e0 a8e0ff
dragon scale wings claw dragon 3fae5a ffcf4a ff5a2a
kraken vine tent eye octo 1f8a8a 7affd8 ffe14a
reaper bone chain scythe skull 3a3448 8affc0 e8e4d8
demon bone horns horn skull 8a1f2a ff8a24 ffd84a
valkyrie blade wings wing helm f4f8ff ffd24a 8ac8ff
zeus zig zig bolt sun ffd84a ffffff 6ac8ff
poseidon twist tent trident trident 2aa8d8 ffcf4a b0fff0
thor column square hammer hammer 8a94a8 ffcf4a 6ad8ff
time glass curl hour gear ffcf5c 5affdc ffffff
blackhole helix ring hole hole ff8a3a b04aff ffe0b0
supernova zig saw sun atom ffb02a ff4ad0 ffffff
voidking bone wings eye crown 3a1f6a c25aff ff4aa0
cosmic helix double star planet 2a1f6a 5cf2ff ff6bea`.split('\n').map(l=>l.split(' '));
export const ROWS=D;
export function anchorsP(){const {P,mk}=kitMaker();
D.forEach(([n,h,r,t,p,a0,b0,c0],i)=>mk('anchor'+(16+i),k=>{const a='#'+a0,b='#'+b0,c='#'+c0;H[h](k,a,b,c);const [x,y]=A[r](k,b,c);
 const f=S[t],tip=n=='rubik'?.95:t=='wing'?1.1:t=='planet'||t=='hole'||t=='ufo'?.85:1.05;k.cyl(b,0,10.7,0,.5,1.6,.7,8);for(const s of[-1,1])f(k,s*x,y+.75,0,tip*1.2,a,b,c,s);
 // перекладина й герой посередині
 const v=i%4;if(v==0){k.cyl(b,0,8.6,0,.42,5.6,.42,8,[0,0,PI/2]);for(const s of[-1,1])k.sph(c,s*2.9,8.6,0,.62,[1,1,1],9)}else if(v==1){k.box(a,0,8.7,0,5,.75,.8);for(const s of[-1,1])oct(k,c,s*2.7,8.7,0,.75)}else if(v==2){for(const s of[-1,1])k.tube(b,[[0,8.2,0],[s*1.7,8.4,0],[s*2.8,9.5,0]],.34),cone(k,c,s*2.95,9.9,0,.42,1.1,6,[0,0,-s*.4])}else{k.tor(b,0,8.6,0,1.55,.3);for(let q=0;q<4;q++)k.sph(c,cos(q*PI/2+.785)*1.55,8.6+sin(q*PI/2+.785)*1.55,0,.42,[1,1,1],7)}
 S[p](k,0,4.6,1.15,.95,c,a,b,1);  // емблема на корпусі
 S[p](k,0,12.2,0,1.25,a,b,c,1);   // верхівка
 k.sph(c,0,.35,0,.95,[1,1,1],10);cone(k,b,0,-.7,0,.7,1.6,6,[PI,0,0])}));
D.forEach((r,i)=>mk('em'+(16+i),k=>S[r[4]](k,0,0,0,1,...r.slice(5).map(q=>'#'+q),1)));
return P}
