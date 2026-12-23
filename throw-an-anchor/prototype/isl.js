const {sin,cos,abs,max,min,sqrt,PI,hypot,floor}=Math;
const sm=(a,b,k)=>{const h=max(k-abs(a-b),0)/k;return min(a,b)-h*h*k*.25};
const sph=(x,y,z,a,b,c,rx,ry,rz)=>(hypot((x-a)/rx,(y-b)/ry,(z-c)/rz)-1)*min(rx,ry,rz);
// плита: верх на висоті t, звужується донизу
const slab=(x,y,z,a,t,c,r,dep,pw=1.4)=>{const d=hypot(x-a,z-c),k=max(0,(t-y)/dep);return max(y-t,(d-r*max(0,1-k**pw)),(t-dep)-y)*.75};
const mix=(g,r,s=.62)=>(x,y,z,n)=>n>s?g[floor(abs(sin(x*.21)+cos(z*.23)+sin((x+z)*.1))*1.1)%g.length]:r[abs(floor(y/3.1+sin(x*.3)*.7+cos(z*.27)*.7))%r.length];
export const ISL={
castle:{sky:['#4f9df0','#a8dcff','#fff0d2'],cam:{at:[0,6,0],d:196,el:.24,az:.4},make:async a=>{
 const f=(x,y,z)=>{let d=max(hypot(x-sin(y*.09)*4,z-cos(y*.08)*4)-(8+max(0,(y+30))*.13),y-24,-46-y)*.8;for(const [p,t,q,r,e] of T)d=sm(d,slab(x,y,z,p,t,q,r,e),5);return d+a.F(x*.11,y*.09,z*.11)*4.2*(y>-100?1:0)*(T.some(q=>abs(y-q[1])<1.6)?.12:1)};
 const T=[[0,24,0,15,15],[19,8,9,12,15],[-20,2,8,13,17],[14,-12,20,10,13],[-9,-16,20,9,14],[-17,17,-12,8,10]];
 a.land(f,[-50,50],100,mix(['#7ccf4e','#69bd45','#8fdc5c'],['#8b8fa8','#767a96','#a2a4b8','#6b6e8a']));
 await a.put('k/building_castle_blue',0,-1,27,{r:.2});for(const [x,z,k,h,r] of [[10,7,'k/building_home_B_blue',6,.6],[-10,7,'k/building_tower_A_blue',11,0],[-10,-6,'k/building_home_A_blue',5,.3],[2,11,'k/building_market_blue',4.4,.2]])await a.put(k,x,z,h,{r});
 for(const [x,z,k,h,r,fr] of [[20,10,'k/building_windmill_blue',14,.4,22],[26,6,'k/building_home_A_blue',5,1,22],[14,14,'k/building_well_blue',3.6,0,20],[-22,7,'k/building_church_blue',13,.3,15],[-15,14,'k/building_home_B_blue',6.5,.2,15],[-28,12,'k/building_tavern_blue',7,.5,15],[13,21,'k/building_blacksmith_blue',7,.3,-2],[19,24,'k/building_home_A_blue',4.5,.7,-2],[-9,21,'k/building_lumbermill_blue',8,.2,-8],[-17,-12,'k/building_tower_B_blue',12,0,40]])await a.put(k,x,z,h,{r,from:fr});
 for(let i=0;i<46;i++){const t=T[i%6],q=i*2.4,R=t[3]*(.74+a.H(i,2,3)*.16);await a.put(i%3?'k/tree_single_B':'k/tree_single_A',t[0]+cos(q)*R,t[2]+sin(q)*R,2.6+a.H(i,1,1)*2.6,{from:t[1]+4})}
 a.tube([[7,23,11],[9,23.4,14],[10,15,17],[10.4,-5,18],[10.4,-40,18]],1.5,'#8fe4ff',{a:.85,rough:.1});a.tube([[-22,1.4,17],[-23,1.6,21],[-23.4,-8,23],[-23.4,-40,23]],1.1,'#8fe4ff',{a:.85,rough:.1})}},
dragon:{sky:['#1b0f2e','#6a1f3c','#ff8a3c'],light:{sky:0xffb89a,gnd:0x5a2038,hem:1.5,sun:0xffd0a0,rim:0xff5a3a,pow:3},cloud:'#7a4a5c',cam:{at:[0,8,0],d:150,el:.3,az:.35},make:async a=>{
 const f=(x,y,z)=>{const r=hypot(x,z);let c=max(r-(33-(y+14)*.62-a.N(x*.09,2,z*.09)*7),y-15,-14-y)*.8;c=max(c,-(sph(x,y,z,0,17,2,14,11,14)));let u=slab(x,y,z,0,-10,0,36,30,.9);const an=Math.atan2(z,x);const sp=max(r-30-8*max(0,cos(an*5)),abs(y+10)-3);return sm(sm(c,u,4),sp*.6,4)+a.F(x*.13,y*.13,z*.13)*4};
 a.land(f,[-50,50],100,(x,y,z,n)=>y<8&&n>.75&&a.N(x*.12,1,z*.12)>.12?'#ff6a1c':['#4a3540','#3a2a36','#5a3f48','#2f222e'][abs(floor(y/2.6+a.N(x*.2,0,z*.2)*3))%4]);
 a.prim(new a.T.CylinderGeometry(12.6,12.6,1,40),'#ff7a1a',[0,10.4,2],{glow:1});a.lamp([0,16,2],0xff7a2a,2600,70);a.glow([0,14,2],'#ff7a22',50,.55);
 for(const p of [[[4,10.6,12],[7,11,16],[11,2,22],[13,-8,27],[15,-12,33],[16,-42,36]],[[-9,10.6,10],[-14,10,14],[-18,0,20],[-20,-9,25],[-23,-14,31],[-24,-38,33]]])a.tube(p,1.7,'#ff8420',{glow:1});
 await a.put('n/dragon',0,1,36,{r:.25,y:9});
 for(let i=0;i<15;i++){const q=i*.42+.2,R=29+i%3*3;await a.put(['s/Skeleton_Warrior','s/Skeleton_Mage','s/Skeleton_Rogue','s/Skeleton_Minion'][i%4],cos(q)*R,sin(q)*R,4.6,{r:PI/2-q+PI,from:0})}
 for(let i=0;i<9;i++){const q=i*.7+.5;await a.put(i%2?'h/ribcage':'d/pillar',cos(q)*33,sin(q)*33,i%2?6:9,{rz:i%2?0:.2*sin(i*3),r:i,from:2})}
 for(let i=0;i<8;i++)await a.put(['d/chest_gold','d/coin_stack_large'][i%2],-7+i*2.1,30+sin(i)*2,2.8,{from:0})}},
candy:{sky:['#ff9ed2','#ffd3ec','#fff4d6'],cloud:'#ffd9ef',cam:{at:[0,2,0],d:176,el:.36,az:.35},make:async a=>{
 await a.put('n/cake',0,0,62,{y:-26,wide:true,ground:true});await a.put('n/donut',0,0,86,{y:-24,wide:true,rx:.12,rz:-.1});
 await a.put('n/ice_cream',-11,-9,34,{y:3});await a.put('n/cupcake',12,-7,20,{y:4});await a.put('n/ice_cream',15,8,13,{rx:PI,y:21,tint:'#c8ffdf'});
 for(let i=0;i<9;i++){const q=i*.7;const t=['n/burger','n/cupcake','n/cookie','n/donut','n/watermelon'][i%5];await a.put(t,cos(q)*37,sin(q)*37,9,{y:-9+sin(q)*4,wide:true,r:i})}
 for(let i=0;i<16;i++){const q=i*.393,x=cos(q)*25,z=sin(q)*25;a.prim(new a.T.CylinderGeometry(.5,.5,7,12),'#ffffff',[x,7,z]);a.prim(new a.T.SphereGeometry(2.4,24,16),['#ff4f8b','#5ad1ff','#ffd23f','#8be36b'][i%4],[x,11.5,z],{rough:.2})}
 for(const [k,x,z,h] of [['n/slime_pink',-3,13,7],['n/bee',8,14,5],['n/slime_green',-13,12,5],['n/blob_bird',3,20,4]])await a.put(k,x,z,h,{r:.2,y:4});
 a.tube([[-16,8,16],[-20,7,22],[-24,-4,27],[-25,-30,29]],2,'#5a2d1c',{rough:.15})}},
grave:{sky:['#0d1030','#2b2a63','#7a5fa8'],light:{sky:0x9aa8ff,gnd:0x302850,hem:1.5,sun:0xc7d4ff,rim:0x8a5bff,pow:2.3},cloud:'#54508a',cam:{at:[0,-4,0],d:158,el:.32,az:.3},make:async a=>{
 const f=(x,y,z)=>{const L=slab(x,y,z,-23,-2,0,21,34,1),R=slab(x,y,z,23,5,-3,20,38,1.1);return min(L,R)+a.F(x*.12,y*.1,z*.12)*(y>-5&&x<0||y>2?1:4.5)};
 a.land(f,[-50,50],100,mix(['#4b6e63','#3f5f5b','#56796a'],['#4a4468','#3b365a','#5c547c']));
 await a.put('h/skull',-24,-8,24,{r:.45,sink:2});a.lamp([-22,7,3],0x7dff9a,900,26);a.glow([-27,10,0],'#5dff8a',9);a.glow([-19,10,3],'#5dff8a',9);
 await a.put('h/crypt',25,-7,17,{r:-.2});for(let i=0;i<4;i++)await a.put('h/fence',10+i*8,12-abs(i-1.5)*1,4,{r:0});
 for(let i=0;i<9;i++){a.prim(new a.T.BoxGeometry(1.7,.4,5),'#6d4a34',[-6+i*1.6,-2.4+i*.85-sin(i/8*PI)*2.4,2],{rot:[0,0,.3]})}
 for(let i=0;i<15;i++){const s=i%2?1:-1,x=s*23+(a.H(i,3,1)-.5)*30,z=6+a.H(i,5,2)*10;await a.put(['h/grave_A','h/grave_B','h/gravestone','h/gravemarker_A','h/grave_A_destroyed'][i%5],x,z-(s>0?6:0),4.2,{r:(a.H(i,1,1)-.5)*.8})}
 for(const [x,z,h] of [[-38,2,19],[-10,-10,16],[38,3,18],[14,-14,21],[36,-14,15]])await a.put('h/tree_dead_large',x,z,h,{r:x});
 for(const [k,x,z,h] of [['h/lantern_standing',-13,12,4],['h/post_lantern',12,7,9],['h/pumpkin_orange_jackolantern',-16,14,4],['h/pumpkin_orange_jackolantern',32,7,5],['h/pumpkin_yellow_jackolantern',-32,12,3.4],['n/ghost_skull',4,4,9],['n/bat',-6,-6,6],['s/Skeleton_Mage',20,5,6],['s/Skeleton_Minion',-20,10,5],['h/coffin_decorated',-29,13,2.2]])await a.put(k,x,z,h,{r:.3,y:k=='n/ghost_skull'?12:k=='n/bat'?22:undefined});
 for(const p of [[-13,2,12],[13,12,8],[-16,1,15],[32,8,9]]){a.lamp(p,0xffa040,160,16);a.glow(p,'#ffa030',8,.7)}
 a.glow([-6,40,-60],'#cfd8ff',70,.9)}},
city:{sky:['#ff7e5f','#ffb58a','#ffe9c0'],cam:{at:[0,4,0],d:160,el:.3,az:.5},make:async a=>{
 const f=(x,y,z)=>{const q=max(abs(x)-30,abs(z)-24);const k=max(0,(-4-y));return max(y+4,q+k*.7+a.F(x*.12,y*.12,z*.12)*5*(y<-6?1:.1),-38-y)*.7};
 a.land(f,[-50,50],100,(x,y,z,n)=>n>.7?((abs(x)<4||abs(z-3)<4)?(abs(abs(x)<4&&abs(z-3)>4?x:z-3)<.5?'#ffe08a':'#4c5264'):'#a9b0bd'):y>-9?'#8a8f9c':['#7a5a48','#66493c','#8c6a54'][abs(floor(y/3))%3]);
 const B=[[-24,-15,'n/skyscraper_a',34],[-13,-17,'c/building_H_withoutBase',18],[12,-17,'n/skyscraper_b',42],[24,-15,'c/building_C_withoutBase',19],[-24,-5,'c/building_F_withoutBase',15],[25,-5,'n/skyscraper_c',27],[-24,14,'c/building_A_withoutBase',11],[-12,16,'c/building_E_withoutBase',13],[24,16,'c/building_D_withoutBase',12]];
 for(const [x,z,k,h] of B)await a.put(k,x,z,h,{sink:.3});await a.put('n/skyscraper_b',10,14,30,{rz:-.32,sink:3});
 await a.put('n/trex',-2,4,26,{r:.9});await a.put('n/robot_large',22,6,11,{r:-1.2});
 for(const [k,x,z,r,o] of [['c/car_taxi',-18,4,1.57],['c/car_police',12,2,-1.5],['c/car_police',14,6,-1.3],['c/car_sedan',2,19,0],['c/car_hatchback',-2,-14,3.1],['n/firetruck',-26,3,1.57],['n/ambulance',28,3,-1.57]])await a.put(k,x,z,2.9,{r});await a.put('c/car_sedan',-9,12,3,{y:16,rx:.9,rz:.7});
 await a.put('n/robot_flyer',12,0,7,{y:34,r:-1});for(let i=0;i<14;i++)a.prim(new a.T.DodecahedronGeometry(1+a.H(i,1,1)*2),'#a7adba',[(a.H(i,4,1)-.5)*66,-16-a.H(i,3,2)*22,(a.H(i,2,8)-.5)*56],{flat:true,rough:.9})}},
planet:{sky:['#05061a','#171a4d','#4b2f8a'],light:{sky:0xaebcff,gnd:0x40306a,hem:1.4,rim:0x5ad0ff,pow:3.2},clouds:[],cam:{at:[0,3,0],d:150,el:.3,az:.4},make:async a=>{
 const C=[[.4,.7,.6,9],[-.7,.4,.55,7],[.75,-.1,.65,8],[-.1,-.45,.9,8],[-.4,.9,.0,6]];const f=(x,y,z)=>{const r=hypot(x,y,z)||1;let d=r-22+a.F(x*.09,y*.09,z*.09)*3;for(const [p,q,s,w] of C){const e=hypot(x/r-p/hypot(p,q,s),y/r-q/hypot(p,q,s),z/r-s/hypot(p,q,s))*22;d+=e<w?3*(1-(e/w)**2):e<w+3?-1.3*(1-abs(e-w-1.5)/1.5):0}return d*.7};
 const m=a.land(f,[-30,30],96,(x,y,z)=>{const n=a.F(x*.13,y*.13,z*.13);return n>.12?'#ff8f6b':n>-.1?'#d8607e':'#8d4a9c'});
 const on=async(k,la,lo,h,sp=0)=>{const n=new a.T.Vector3(sin(lo)*cos(la),sin(la),cos(lo)*cos(la));const rc=new a.T.Raycaster(n.clone().multiplyScalar(60),n.clone().negate());const hit=rc.intersectObject(m)[0];const g=new a.T.Group();g.position.copy(hit.point);g.quaternion.setFromUnitVectors(new a.T.Vector3(0,1,0),n);a.world.add(g);await a.put(k,0,0,h,{y:-.3,r:sp,parent:g})};
 await on('n/rocket',1.4,.4,14);await on('x/hangar_roundGlass',.75,.0,4.6,.3);await on('x/hangar_largeA',.7,1.25,4,.6);await on('x/satelliteDish_large',.95,-.9,10,.5);await on('n/crystal',.05,-.6,8);await on('n/crystal',.25,1.4,12);await on('n/crystal',.4,-1.3,9);await on('n/alien_big',.35,.45,9,.1);await on('n/blob_alien',-.15,.9,6);await on('x/rover',.5,-.45,5,.6);await on('n/astronaut',.62,.62,5);await on('x/rock_crystalsLargeA',-.4,.1,9);await on('x/machine_generatorLarge',1.0,2.6,7);await on('x/gate_complex',1.05,.95,9,.5);
 for(const [i,c] of ['#ffd9a0','#c08cff','#7fd4ff'].entries()){const g=a.prim(new a.T.RingGeometry(31+i*4.4,34.4+i*4.4,120),c,[0,0,0],{rot:[PI/2-.32,.22,0],a:.72,rough:.7});g.material.side=2}
 for(let i=0;i<34;i++){const q=i*.61;const p=new a.T.Vector3(cos(q)*(33+i%4*3.6),0,sin(q)*(33+i%4*3.6)).applyEuler(new a.T.Euler(-.32,.22,0));a.prim(new a.T.IcosahedronGeometry(.6+a.H(i,2,1)*1.3),'#c9b6e8',p.toArray(),{flat:true,rough:.9})}
 for(let i=0;i<120;i++)a.glow([(a.H(i,1,1)-.5)*190,(a.H(i,2,1)-.5)*190,-110],'#dfe6ff',1.5+a.H(i,3,3)*3,.9);await a.put('x/craft_racer',30,24,9,{y:20,wide:true,r:-2,rz:.3})}},
pirate:{sky:['#2fa8e8','#9be8f5','#fff3cf'],cam:{at:[0,-6,0],d:158,el:.46,az:.3},make:async a=>{
 const f=(x,y,z)=>{const an=Math.atan2(x,z),r=hypot(x,z);const h=5*sin(an*1.5+1)**2;let d=hypot((r-27)*.95,(y+4)*(y>-4?1.25-h*.08:.55))-(9.5+2*sin(an*3));if(z>10&&abs(x)<6)d=max(d,6-abs(x)+.0);let b=slab(x,y,z,0,-10,0,30,26,.9);return sm(d,b,4)*.8+a.F(x*.14,y*.14,z*.14)*2};
 a.land(f,[-50,50],100,(x,y,z,n)=>n>.55?(y>3.5?'#6cc24a':y>-5?'#ffe2a0':'#e2bd78'):['#b98a5c','#9c7049','#cf9f6c'][abs(floor(y/2.7))%3]);
 a.prim(new a.T.CylinderGeometry(25,25,.6,60),'#2fd6e6',[0,-3.6,0],{a:.72,rough:.08});a.tube([[0,-3.4,24],[0,-3.4,32],[0,-5,37],[0,-14,39],[0,-44,40]],2.6,'#6fe6f2',{a:.85,rough:.1});
 await a.put('h/skull',0,-3,20,{y:-6,r:.1,tint:'#fff0cc'});a.lamp([0,2,9],0xffc040,500,22);await a.put('d/chest_gold',-3.4,12,4,{y:-3});await a.put('d/coin_stack_large',3,12,4,{y:-3});
 // корабель
 const w=new a.T.Group();w.position.set(-13,-2,12);w.rotation.set(.12,.8,.22);a.world.add(w);const add=(g,c,p,r)=>{const m=new a.T.Mesh(g,new a.T.MeshStandardMaterial({color:c,roughness:.8,side:2}));m.position.set(...p);if(r)m.rotation.set(...r);m.castShadow=m.receiveShadow=true;w.add(m)};
 for(let l=0;l<7;l++){const s=new a.T.Shape();const L=8.6+l*.55,W=1.6+sqrt(l)*1.15;s.moveTo(-L,W*.8);s.quadraticCurveTo(0,W*1.35,L*1.18,0);s.quadraticCurveTo(0,-W*1.35,-L,-W*.8);s.closePath();if(l>3){const h=new a.T.Path();const k=.84;h.moveTo(-L*k,W*.8*k);h.quadraticCurveTo(0,W*1.35*k,L*1.18*k,0);h.quadraticCurveTo(0,-W*1.35*k,-L*k,-W*.8*k);h.closePath();s.holes.push(h)}add(new a.T.ExtrudeGeometry(s,{depth:.74,bevelEnabled:false}),['#8a5230','#74431f','#9c6238'][l%3],[0,l*.74,0],[-PI/2,0,0])}
 add(new a.T.BoxGeometry(5,2.6,6),'#7d4a28',[-8.4,6,0]);add(new a.T.BoxGeometry(5.6,.5,6.6),'#e8b04a',[-8.4,7.4,0]);for(const [x,h] of [[-4,17],[4,14]]){add(new a.T.CylinderGeometry(.28,.42,h,10),'#6b3f22',[x,3+h/2,0]);for(const [q,s] of [[.42,8.4],[.78,5.6]]){const g=new a.T.PlaneGeometry(s,h*.3,8,8),p=g.attributes.position;for(let i=0;i<p.count;i++)p.setZ(i,1.5*(1-(p.getY(i)/(h*.15))**2));g.computeVertexNormals();add(g,'#f6ead2',[x,3+h*q,0],[0,PI/2,0]);add(new a.T.CylinderGeometry(.16,.16,s+.8,8),'#6b3f22',[x,3+h*(q+.15),0],[PI/2,0,0])}}
 for(let i=0;i<20;i++){const q=i*.33+.35;await a.put('n/tree_palm',sin(q)*(27+a.H(i,1,2)*5),cos(q)*(27+a.H(i,1,2)*5),8+a.H(i,5,2)*6,{r:i*2,rz:(a.H(i,2,2)-.5)*.35})}
 await a.put('n/pirate',14,24,7,{r:.2});await a.put('n/skeleton_crew',20,20,6,{r:.4});for(const [x,z] of [[-22,22],[26,10],[8,28]])await a.put('n/crab',x,z,3.4,{r:.4});await a.put('k/building_tower_catapult_red',26,-8,14);await a.put('k/building_tavern_red',-25,-8,10,{r:1});for(const [x,z] of [[18,27],[-18,26],[24,16]])await a.put('d/barrel_small_stack',x,z,3.4,{r:x})}},
mushroom:{sky:['#123b4a','#2f8f8a','#c9f2b0'],light:{sky:0xc8fff0,gnd:0x3a5a5a,hem:1.8,rim:0x7dffe0},cloud:'#bfeee0',cam:{at:[0,8,0],d:186,el:.2,az:.35},make:async a=>{
 const M=[[0,28,-2,24,'#e0445a'],[-22,10,8,14,'#8a5be0'],[22,2,6,15,'#2fb3c9'],[4,-8,20,11,'#ffb03a'],[-10,40,-8,9,'#ff7ab8']];
 const stem=(x,y,z,m)=>{const t=min(1,max(0,(m[1]-y)/(m[1]+42)));const cx=m[0]*(1-t*t),cz=m[2]*(1-t*t);return max(hypot(x-cx,z-cz)-(m[3]*.17+t*3+max(0,2.4-(m[1]-y)*.4)),y-m[1]-2)*.8};
 const cap=(x,y,z,m)=>{const d=hypot(x-m[0],z-m[2]),h=m[3]*.5*sqrt(max(0,1-(d/m[3])**2));return max((y-m[1]-h*.75)*.8,m[1]-1.4-(d/m[3])*0-y,d-m[3])*.8};
 const f=(x,y,z)=>{let s=99;for(const m of M)s=sm(s,stem(x,y,z,m),3);s=sm(s,sph(x,y,z,0,-40,2,14,8,14)+a.F(x*.2,y*.2,z*.2)*4,4);for(const m of M)s=min(s,cap(x,y,z,m));return s};
 a.land(f,[-52,52],118,(x,y,z,n)=>{for(const m of M){const d=hypot(x-m[0],z-m[2]);if(d<m[3]+.6&&y>m[1]-1.7&&y<m[1]+m[3]*.45){if(n<-.5)return '#ffe9d0';const an=Math.atan2(z-m[2],x-m[0]);const c=a.H(floor((an+4)*(d/m[3])*2.6),floor(d/(m[3]*.27)),m[3]);return [...Array(11)].some((_,i)=>{const q=i*2.4+m[3],R=m[3]*sqrt(i/11)*.9;return hypot(x-m[0]-cos(q)*R,z-m[2]-sin(q)*R)<m[3]*(.07+.05*(i%3))})?'#fff6e6':m[4]}}return y<-32?'#4f8f5a':floor(y/4)%2?'#f4e3c4':'#ead5b0'});
 await a.put('n/mushroom_king',2,2,17,{r:.2,from:60});for(const [x,z,k,h] of [[-10,10,'k/building_home_A_green',7],[14,6,'k/building_home_B_green',8],[-15,-3,'k/building_tower_B_green',12],[-22,9,'k/building_watermill_green',9],[-28,12,'n/frog',4],[-15,14,'n/goblin',5],[22,6,'k/building_windmill_green',12],[14,11,'k/building_home_A_green',5],[29,11,'n/mushroom_imp',5],[4,20,'n/fox',6],[-1,24,'n/slime_green',4],[-10,-8,'n/blob_wizard',9]])await a.put(k,x,z,h,{r:.3,from:60});
 for(const m of M)for(let i=0;i<9;i++){const q=i*.7+m[3],x=m[0]+cos(q)*m[3]*.86,z=m[2]+sin(q)*m[3]*.86,l=3+a.H(i,m[3],1)*6;a.prim(new a.T.CylinderGeometry(.12,.12,l,5),'#8fcf8a',[x,m[1]-1.5-l/2,z]);a.prim(new a.T.SphereGeometry(.55,10,8),'#c8ffb0',[x,m[1]-1.5-l,z],{glow:1});a.glow([x,m[1]-1.5-l,z],'#8dffb0',4,.6)}}}
};
