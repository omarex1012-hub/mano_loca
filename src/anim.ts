/* ---------- animaciones (Web Animations API + partículas en canvas; se disparan comparando el estado en render) ---------- */
const ANIM:{prev:any;reduce:boolean;drag:any;eatClick:boolean;hoverPile:boolean;tilt?:HTMLElement|null}={prev:null,reduce:false,drag:null,eatClick:false,hoverPile:false};
try{const mq=matchMedia('(prefers-reduced-motion: reduce)');ANIM.reduce=mq.matches;mq.addEventListener&&mq.addEventListener('change',e=>ANIM.reduce=e.matches)}catch(e){}
const EASE={out:'cubic-bezier(.22,1,.36,1)',back:'cubic-bezier(.34,1.56,.64,1)',inout:'cubic-bezier(.65,0,.35,1)'};
const INK={r:'#ff5d5d',y:'#f7b32b',g:'#12b5a5',b:'#7b5cff'};
const inkOf=c=>INK[c]||'#ffd166';
/* sonidos de las animaciones (se suman a FX) */
Object.assign(FX,{
  whoosh(d=.35,up){noise(d,{f:up?900:1400,q:.6,v:.16,k:1.1});const c=SND.ctx;if(!c||!SND.on)return;},
  deal(k){noise(.05,{f:2600+k*40,v:.12,w:k*.075});tone(900+k*25,.04,{type:'triangle',v:.03,w:k*.075})},
  pick(){tone(520,.08,{type:'triangle',v:.08,to:780});noise(.05,{f:4200,v:.08})},
  drop(){tone(300,.12,{type:'triangle',v:.1,to:160});noise(.08,{f:1500,v:.15})},
  hover(){tone(1320,.03,{type:'sine',v:.025})},
  sparkle(n=6){for(let k=0;k<n;k++)tone(2200+Math.random()*2400,.06,{type:'sine',v:.03,w:k*.035+Math.random()*.02})},
  boom(){tone(80,.5,{v:.35,to:35});noise(.6,{ft:'lowpass',f:700,v:.4,k:1.3})},
  color(c){const m={r:72,y:76,g:79,b:83}[c]||76;tone(mf(m),.35,{type:'sine',v:.1});tone(mf(m+12),.5,{type:'sine',v:.05,w:.06});noise(.25,{f:5000,v:.05})},
  swoosh(){noise(.45,{f:700,q:.5,v:.18,k:1});tone(200,.4,{type:'sine',v:.05,to:500})},
  rise(n){const k=Math.min(n,20);tone(220+k*30,.18,{type:'sawtooth',v:.05,to:320+k*40,lp:1800})},
  uno(){tone(988,.12,{type:'square',v:.06,lp:3000});tone(1319,.22,{type:'square',v:.06,lp:3000,w:.1})},
  out(){tone(160,.7,{type:'sawtooth',v:.08,to:50,lp:900});noise(.5,{ft:'lowpass',f:400,v:.25})},
  firework(k){const w=k*.32;noise(.15,{f:600,v:.12,w});noise(.5,{ft:'highpass',f:5000,v:.08,w:w+.18,k:1.6});tone(90,.25,{v:.15,to:40,w:w+.16})}
});
/* motor de partículas en canvas: solo corre mientras hay partículas vivas */
const PFX={cv:null,cx:null,ps:[],run:false,dpr:1,
  init(){if(this.cv)return true;const lay=$('fly');if(!lay)return false;
    const cv=document.createElement('canvas');cv.id='pfx';lay.appendChild(cv);this.cv=cv;this.cx=cv.getContext('2d');this.size();
    addEventListener('resize',()=>this.size());return !!this.cx},
  size(){if(!this.cv)return;this.dpr=Math.min(2,devicePixelRatio||1);this.cv.width=innerWidth*this.dpr;this.cv.height=innerHeight*this.dpr},
  add(p){if(ANIM.reduce||!this.init())return;if(this.ps.length>600)this.ps.splice(0,100);this.ps.push(p);if(!this.run){this.run=true;this.t=performance.now();requestAnimationFrame(t=>this.loop(t))}},
  loop(now){
    const dt=Math.min(.05,(now-this.t)/1000);this.t=now;const c=this.cx,d=this.dpr;c.setTransform(d,0,0,d,0,0);c.clearRect(0,0,innerWidth,innerHeight);
    c.globalCompositeOperation='lighter';
    this.ps=this.ps.filter(p=>{
      if(p.delay>0){p.delay-=dt;return true}
      p.age+=dt;if(p.age>=p.life)return false;const k=p.age/p.life;
      p.vx*=1-p.drag*dt;p.vy=p.vy*(1-p.drag*dt)+p.g*dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.rot+=p.vr*dt;
      const a=(1-k)**1.4;c.globalAlpha=a;
      if(p.kind==='ring'){c.globalCompositeOperation='source-over';c.strokeStyle=p.c;c.lineWidth=p.w*(1-k)+1;c.beginPath();c.arc(p.x,p.y,p.r0+(p.r1-p.r0)*(1-(1-k)**3),0,Math.PI*2);c.stroke();c.globalCompositeOperation='lighter'}
      else if(p.kind==='conf'){c.globalCompositeOperation='source-over';c.save();c.translate(p.x,p.y);c.rotate(p.rot);c.scale(1,Math.cos(p.age*9+p.ph));c.fillStyle=p.c;c.fillRect(-p.s/2,-p.s*.35,p.s,p.s*.7);c.restore();c.globalCompositeOperation='lighter'}
      else{const s=p.s*(1-k*.6);const gr=c.createRadialGradient(p.x,p.y,0,p.x,p.y,s*2.2);gr.addColorStop(0,'#fff');gr.addColorStop(.25,p.c);gr.addColorStop(1,'transparent');c.fillStyle=gr;c.beginPath();c.arc(p.x,p.y,s*2.2,0,Math.PI*2);c.fill()}
      return true});
    c.globalAlpha=1;c.globalCompositeOperation='source-over';
    if(this.ps.length)requestAnimationFrame(t=>this.loop(t));else{this.run=false;c.clearRect(0,0,innerWidth,innerHeight)}
  },
  P(o){return Object.assign({x:0,y:0,vx:0,vy:0,g:0,drag:1.5,life:.8,age:0,s:4,c:'#fff',rot:0,vr:0,delay:0,kind:'dot',ph:Math.random()*6},o)},
  burst(x,y,o:any={}){const n=o.n||24,cs=o.colors||['#fff'];for(let i=0;i<n;i++){const a=Math.random()*Math.PI*2,v=(o.speed||260)*(.35+Math.random()*.75);
    this.add(this.P({x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-(o.up||0),g:o.g==null?380:o.g,life:(o.life||.8)*(.6+Math.random()*.6),s:(o.s||3.5)*(.6+Math.random()*.8),c:cs[i%cs.length],delay:o.delay||0,kind:o.kind||'dot',vr:(Math.random()-.5)*14}))}},
  ring(x,y,c,o:any={}){this.add(this.P({kind:'ring',x,y,c,r0:o.r0||10,r1:o.r1||160,w:o.w||8,life:o.life||.7,drag:0,delay:o.delay||0}))},
  trail(a,b,dur,c,delay=0){const n=Math.max(6,dur/28|0);for(let i=0;i<n;i++){const t=i/n,e=1-(1-t)**3,arc=Math.sin(Math.PI*e)*-60;
    this.add(this.P({x:a.x+(b.x-a.x)*e+(Math.random()-.5)*8,y:a.y+(b.y-a.y)*e+arc+(Math.random()-.5)*8,s:2.6+Math.random()*2,c,life:.45,g:-20,drag:3,delay:delay/1000+t*dur/1000}))}},
  confetti(n=140){for(let i=0;i<n;i++)this.add(this.P({kind:'conf',x:Math.random()*innerWidth,y:-20-Math.random()*innerHeight*.4,vx:(Math.random()-.5)*80,vy:60+Math.random()*120,g:120,drag:.6,life:3.5+Math.random()*1.5,s:7+Math.random()*6,c:Object.values(INK).concat('#fff')[i%5],vr:(Math.random()-.5)*8}))},
  fireworks(n=4){const cs=Object.values(INK);for(let k=0;k<n;k++){const x=innerWidth*(.2+Math.random()*.6),y=innerHeight*(.15+Math.random()*.3),c=cs[k%4];
    this.burst(x,y,{n:46,speed:340,g:160,life:1.3,s:3.2,colors:[c,'#fff',c],delay:k*.32});this.ring(x,y,c,{r1:120,delay:k*.32,life:.6});FX.firework(k)}}
};
const mid=r=>({x:r.left+r.width/2,y:r.top+r.height/2});
/* vuelo con arco: de un rectángulo de origen hasta la posición real del elemento */
function flyFrom(el,from,o:any={}){
  if(!el||!from||!el.animate)return;
  const to=el.getBoundingClientRect();if(!to.width)return;
  const a=mid(from),b=mid(to),dx=a.x-b.x,dy=a.y-b.y,s=Math.max(.25,Math.min(2.5,(from.width||to.width)/to.width)),s0=o.s0||s;
  const end=o.end||el.style.transform||'none',lift=o.lift==null?Math.min(90,Math.hypot(dx,dy)*.25):o.lift,r0=o.r0||0;
  el.style.animation='none';el.style.willChange='transform';
  const an=el.animate([
    {transform:`translate(${dx}px,${dy}px) scale(${s0}) rotate(${r0}deg)`,opacity:o.o0==null?1:o.o0},
    {transform:`translate(${dx*.45}px,${dy*.45-lift}px) scale(${(s0+1)/2*1.12}) rotate(${r0*.4}deg)`,opacity:1,offset:.45},
    {transform:end,opacity:1}],{duration:o.d||480,delay:o.delay||0,easing:o.ease||EASE.out,fill:'backwards'});
  an.onfinish=()=>{el.style.willChange=''};
  if(o.trail)PFX.trail(a,b,o.d||480,o.trail,o.delay||0);
  if(o.land){setTimeout(()=>{PFX.burst(b.x,b.y,{n:14,speed:170,g:200,life:.5,colors:[o.land,'#fff']});el.animate([{scale:1},{scale:1.08},{scale:1}],{duration:220,easing:EASE.back})},(o.d||480)+(o.delay||0)-30)}
  return an;
}
function ghost(html,from,to,o:any={}){
  const lay=$('fly');if(!lay||!from||!to)return;
  const w=document.createElement('div');w.innerHTML=html;const el=w.firstElementChild as HTMLElement;if(!el)return;
  const cw=Math.min(o.cw||56,Math.max(30,to.width||56));
  el.style.cssText+=`;position:fixed;--cw:${cw}px;left:${mid(to).x-cw/2}px;top:${mid(to).y-cw*.74}px;margin:0;pointer-events:none;will-change:transform`;
  lay.appendChild(el);
  const a=mid(from),b=mid(el.getBoundingClientRect()),dx=a.x-b.x,dy=a.y-b.y,lift=Math.min(80,Math.hypot(dx,dy)*.22);
  const an=el.animate([{transform:`translate(${dx}px,${dy}px) rotate(${o.r0||-20}deg) scale(.85)`,opacity:0},{opacity:1,offset:.12},
    {transform:`translate(${dx*.45}px,${dy*.45-lift}px) rotate(${(o.r0||-20)*.3}deg) scale(.9)`,offset:.5},
    {transform:`translate(0,0) rotate(${o.r1||0}deg) scale(${o.s1||.55})`,opacity:o.o1==null?0:o.o1}],
    {duration:o.d||560,delay:o.delay||0,easing:EASE.inout,fill:'both'});
  an.onfinish=()=>el.remove();an.oncancel=()=>el.remove();
}
function bump(el,k=1.25,d=380){if(el&&el.animate)el.animate([{scale:1},{scale:k},{scale:1}],{duration:d,easing:EASE.back})}
function banner(text,color){
  const lay=$('fly');if(!lay)return;const el=document.createElement('div');el.className='banner';el.textContent=text;
  if(color)el.style.setProperty('--bc',color);lay.appendChild(el);
  const an=el.animate([{transform:'translate(-50%,-30px) scale(.6) rotate(-6deg)',opacity:0},{transform:'translate(-50%,0) scale(1.08) rotate(1deg)',opacity:1,offset:.16},{transform:'translate(-50%,0) scale(1) rotate(0)',opacity:1,offset:.75},{transform:'translate(-50%,-16px) scale(.95)',opacity:0}],{duration:1500,easing:'ease-out'});
  an.onfinish=()=>el.remove();
}
function bubble(seat,text){
  if(!seat)return;const r=seat.getBoundingClientRect(),lay=$('fly');if(!lay)return;
  const el=document.createElement('div');el.className='bubble';el.textContent=text;el.style.left=mid(r).x+'px';el.style.top=(r.top-8)+'px';lay.appendChild(el);
  const an=el.animate([{transform:'translate(-50%,-100%) scale(.3)',opacity:0},{transform:'translate(-50%,-115%) scale(1.1)',opacity:1,offset:.15},{transform:'translate(-50%,-110%) scale(1)',opacity:1,offset:.8},{transform:'translate(-50%,-150%) scale(.9)',opacity:0}],{duration:1600,easing:'ease-out'});
  an.onfinish=()=>el.remove();
}
function fanOrSeat(i:number,seat:Element){
  const f=$('fans')&&$('fans').children[i] as HTMLElement;
  if(f&&f.lastElementChild){const r=f.lastElementChild.getBoundingClientRect();if(r.width)return r}
  return seat.getBoundingClientRect();
}
function animSnap(){
  if(!S||ANIM.reduce)return null;
  const r={hand:{},seats:[]};
  document.querySelectorAll('.hand .card[data-cid]').forEach(e=>r.hand[e.dataset.cid]=e.getBoundingClientRect());
  document.querySelectorAll('#seats .seat').forEach((e,i)=>r.seats[i]=fanOrSeat(i,e));
  return r;
}
function animAfter(snap){
  try{
    const vi=viewer(),t=topCard();
    const now={gid:S.gid,top:t&&t.id,color:S.color,dir:S.dir,turn:S.turn,phase:S.phase,pend:S.pending,lens:S.players.map(p=>p.hand.length),out:S.players.map(p=>!!p.out),n:S.players.length};
    const p=ANIM.prev;ANIM.prev=now;
    if(!p||!snap||ANIM.reduce||document.hidden)return;
    const seats=[...document.querySelectorAll('#seats .seat')],deck=$('deck'),deckR=deck&&deck.getBoundingClientRect();
    const seatR=i=>seats[i]&&fanOrSeat(i,seats[i]);
    const back='<span class="card back"></span>',sum=a=>a.reduce((x,y)=>x+y,0);
    if(now.gid!==p.gid||now.n!==p.n){ // barajar y repartir
      const dc=deck&&deck.querySelector('.card');
      if(dc)dc.animate([{transform:'none'},{transform:'translateX(-14px) rotate(-6deg)'},{transform:'translateX(12px) rotate(5deg)'},{transform:'translateX(-8px) rotate(-3deg)'},{transform:'none'}],{duration:520,easing:EASE.inout});
      const hc=[...document.querySelectorAll('.hand .card')];
      hc.forEach((el,k)=>{flyFrom(el,deckR,{delay:420+k*85,d:520,r0:-25,o0:0,lift:60});FX.deal(k+5)});
      let k=0;S.players.forEach((q,i)=>{if(i===vi)return;for(let j=0;j<Math.min(5,q.hand.length);j++){ghost(back,deckR,seatR(i),{delay:420+j*120+i*40,d:520});if(j===0)FX.deal(k++)}});
      return;
    }
    // la mano se reacomoda suave (FLIP) cuando cambia
    document.querySelectorAll('.hand .card[data-cid]').forEach(el=>{
      const o=snap.hand[el.dataset.cid];if(!o||el.classList.contains('new'))return;
      const n=el.getBoundingClientRect(),dx=o.left-n.left,dy=o.top-n.top;
      if(Math.abs(dx)>1||Math.abs(dy)>1)el.animate([{translate:`${dx}px ${dy}px`},{translate:'0 0'}],{duration:340,easing:EASE.out,composite:'add'});
    });
    // carta tirada: vuela con arco y estela hasta el descarte
    if(now.top!==p.top&&t){
      const el=document.querySelector('#discard .top'),mine=!!snap.hand[now.top];
      const from=snap.hand[now.top]||snap.seats[S.lastBy!=null?S.lastBy:p.turn];
      flyFrom(el,from,{d:mine?420:560,r0:mine?8:-35,s0:mine?1:.55,trail:inkOf(t.c),land:inkOf(t.c)});
      FX.whoosh(.3);
      const r=el&&el.getBoundingClientRect();
      if(r&&r.width){const c=mid(r),big=dv(t)>=4||t.v==='rr';
        setTimeout(()=>{
          if(big){PFX.burst(c.x,c.y,{n:dv(t)>=10?70:40,speed:dv(t)>=10?420:300,colors:['#ff5d5d','#ffd166','#fff'],life:.9});PFX.ring(c.x,c.y,'#ff5d5d',{r1:dv(t)>=10?260:170});FX.sparkle(8)}
          if(t.v==='shield'){PFX.ring(c.x,c.y,'#3fd0ff',{r1:140,w:12});PFX.ring(c.x,c.y,'#fff',{r1:90,delay:.1})}
          if(t.v==='skip'||t.v==='all'){const s=seatR(S.turn===p.turn?S.turn:(seats.length?(p.turn+S.dir+seats.length)%seats.length:0));if(t.v==='skip'&&s){const sc=mid(s);PFX.burst(sc.x,sc.y,{n:16,speed:150,g:0,colors:['#ff5d5d','#fff'],life:.6})}}
          if(t.v==='gift')seats.forEach((s,i)=>{if(i!==p.turn){const sc=mid(s.getBoundingClientRect());PFX.burst(sc.x,sc.y-30,{n:12,speed:90,g:300,up:120,colors:['#3fd0ff','#fff'],life:.9})}});
        },mine?380:520);
      }
    }
    // cartas robadas o castigos: del mazo a quien las recibe
    if(now.top===p.top&&sum(now.lens)>sum(p.lens)){
      now.lens.forEach((n,i)=>{const d=n-(p.lens[i]||0);if(d<=0)return;
        if(i===vi)document.querySelectorAll('.hand .card.new').forEach((el,k)=>flyFrom(el,deckR,{delay:k*85,d:500,r0:-18,s0:.8,lift:50}));
        else for(let k=0;k<Math.min(d,8);k++)ghost(back,deckR,seatR(i),{delay:k*75,d:520});
        if(d>=6){const s=seatR(i);if(s){const c=mid(s);setTimeout(()=>{PFX.burst(c.x,c.y,{n:30,speed:220,colors:['#ff5d5d','#ffd166'],life:.7});FX.boom()},420)}}
      });
    }else if(now.top===p.top&&sum(now.lens)===sum(p.lens)){ // trueque o regla del 0: las manos viajan
      const up=[],dn=[];now.lens.forEach((n,i)=>{const d=n-(p.lens[i]||0);if(d>0)up.push(i);if(d<0)dn.push(i)});
      if(up.length&&dn.length){FX.swoosh();
        const handR=$('dhand')&&$('dhand').getBoundingClientRect(),src=(i:number)=>i===vi&&handR&&handR.width?handR:seatR(i);
        dn.forEach((a,k)=>{const b=up[k%up.length];if(b===vi)return;for(let j=0;j<3;j++)ghost(back,src(a),seatR(b),{delay:j*90,d:640,r0:0,s1:.7})});
        if(up.includes(vi)){const from=dn.find(a=>a!==vi);document.querySelectorAll('#dhand .card.new').forEach((el,k)=>flyFrom(el,seatR(from),{delay:120+k*55,d:560,r0:-15,s0:.5,lift:60}))}}
    }
    now.lens.forEach((n,i)=>{if(n!==p.lens[i]&&seats[i])bump(seats[i].querySelector('.n'),1.45)});
    now.lens.forEach((n,i)=>{if(n===1&&p.lens[i]>1&&!now.out[i]){bubble(seats[i],'¡Última!');FX.uno()}});
    now.out.forEach((o,i)=>{if(o&&!p.out[i]&&seats[i]){const c=mid(seats[i].getBoundingClientRect());PFX.burst(c.x,c.y,{n:40,speed:200,g:500,colors:['#888','#bbb','#555'],life:1});FX.out();seats[i].animate([{rotate:'0deg'},{rotate:'-8deg'},{rotate:'6deg'},{rotate:'0deg'}],{duration:500})}});
    if(now.pend>p.pend&&now.pend>0){const pe=document.querySelector('#pend .pill');bump(pe,1.5,420);FX.rise(now.pend)}
    if(now.color!==p.color){
      const ring=$('ring'),rr=ring&&ring.getBoundingClientRect();
      if(rr){const c=mid(rr),col=inkOf(now.color);PFX.ring(c.x,c.y,col,{r0:30,r1:Math.min(rr.width,rr.height)*.7,w:10,life:.8});PFX.ring(c.x,c.y,col,{r0:20,r1:Math.min(rr.width,rr.height)*.45,w:5,life:.7,delay:.12});
        if(t&&isWild(t)){PFX.burst(c.x,c.y,{n:36,speed:260,g:0,drag:2,colors:[col,'#fff'],life:.8});FX.color(now.color)}}
    }
    if(now.dir!==p.dir){const a=document.querySelector('#arw svg');if(a&&a.animate)a.animate([{scale:1,rotate:'0deg'},{scale:1.15,rotate:`${now.dir>0?200:-200}deg`},{scale:1,rotate:`${now.dir>0?360:-360}deg`}],{duration:760,easing:EASE.inout,composite:'add'})}
    if(now.turn!==p.turn&&now.phase!=='over'){bump(seats[now.turn],1.12,450);if(vi===now.turn&&vi>=0&&!S.players[vi].bot)banner('¡Tu turno!',`var(--${now.color})`)}
    if(now.phase==='over'&&p.phase!=='over'&&S.winner!=null){
      const s=seats[S.winner];if(s){bump(s,1.35,700);const c=mid(s.getBoundingClientRect());PFX.burst(c.x,c.y,{n:50,speed:320,colors:Object.values(INK).concat('#fff'),life:1.1})}
      setTimeout(()=>PFX.fireworks(5),300);
    }
  }catch(e){}
}
// Inclinación 3D de la carta bajo el puntero
document.addEventListener('pointermove',e=>{
  if(ANIM.reduce||ANIM.drag||e.pointerType==='touch')return;
  const c=e.target.closest&&e.target.closest('.hand .card');
  if(ANIM.tilt&&ANIM.tilt!==c){ANIM.tilt.style.rotate='';ANIM.tilt=null}
  if(!c)return;
  if(ANIM.tilt!==c&&c.classList.contains('ok'))FX.hover();
  ANIM.tilt=c;const r=c.getBoundingClientRect(),x=(e.clientX-r.left)/r.width-.5,y=(e.clientY-r.top)/r.height-.5;
  c.style.rotate=`${-y} ${x} 0 ${Math.min(18,Math.hypot(x,y)*30).toFixed(1)}deg`;
},{passive:true});
// Arrastrar una carta a la pila para tirarla
document.addEventListener('pointerdown',e=>{
  const c=e.target.closest('.hand .card.ok[data-play]');if(!c||e.button>0)return;
  ANIM.drag={el:c,x:e.clientX,y:e.clientY,on:false,id:e.pointerId,lx:e.clientX};
});
document.addEventListener('pointermove',e=>{
  const d=ANIM.drag;if(!d||e.pointerId!==d.id)return;
  const dx=e.clientX-d.x,dy=e.clientY-d.y;
  if(!d.on&&Math.hypot(dx,dy)>12){d.on=true;d.el.classList.add('drag');d.el.style.rotate='';FX.pick();try{d.el.setPointerCapture(e.pointerId)}catch(_){}}
  if(d.on){e.preventDefault();const vx=e.clientX-d.lx;d.lx=e.clientX;d.tilt=(d.tilt||0)*.8+vx*.9;
    d.el.style.transform=`translate(${dx}px,${dy}px) rotate(${Math.max(-25,Math.min(25,d.tilt))}deg) scale(1.1)`;
    const pr=$('discard').getBoundingClientRect(),over=e.clientX>pr.left-30&&e.clientX<pr.right+30&&e.clientY>pr.top-30&&e.clientY<pr.bottom+30;
    if(over!==ANIM.hoverPile){ANIM.hoverPile=over;if(over)FX.hover()}
    $('discard').classList.toggle('drop',over)}
},{passive:false});
function endDrag(e){
  const d=ANIM.drag;if(!d||e.pointerId!==d.id)return;ANIM.drag=null;ANIM.hoverPile=false;
  const pile=$('discard'),over=pile&&pile.classList.contains('drop');if(pile)pile.classList.remove('drop');
  if(!d.on)return;
  ANIM.eatClick=true;setTimeout(()=>ANIM.eatClick=false,50);
  d.el.classList.remove('drag');
  if(over&&e.type==='pointerup'){d.el.click.call(d.el);return}
  FX.drop();
  const from=d.el.style.transform;d.el.style.transform='';
  if(d.el.animate)d.el.animate([{transform:from},{transform:''}],{duration:320,easing:EASE.back});
}
document.addEventListener('pointerup',endDrag);document.addEventListener('pointercancel',endDrag);
document.addEventListener('click',e=>{if(ANIM.eatClick&&e.isTrusted&&e.target.closest('.hand')){e.stopImmediatePropagation();e.preventDefault()}},true);
// Atajos de teclado: R robar, P pasar, U ¡Última!, O ordenar, 1-9 tirar la carta jugable número n
document.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.metaKey||e.altKey||/INPUT|SELECT|TEXTAREA/.test((e.target&&e.target.tagName)||''))return;
  if(document.querySelector('#ov .box'))return;
  const k=e.key.toLowerCase(),q=s=>{const b=document.querySelector(s);if(b&&!b.disabled){b.click();e.preventDefault()}};
  if(k==='r')q('.bar [data-act=draw]');else if(k==='p')q('.bar [data-act=pass]');else if(k==='u')q('.bar [data-act=last]');else if(k==='o')q('.bar [data-act=sort]');
  else if(/^[1-9]$/.test(k)){const ok=[...document.querySelectorAll('.hand .card.ok[data-play]')];const b=ok[+k-1];if(b){b.click();e.preventDefault()}}
});
window.__anim={PFX,FX};

