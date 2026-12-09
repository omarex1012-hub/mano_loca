/* ---------- sonido (Web Audio, sintetizado) ---------- */
const SND:{ctx:AudioContext|null;out:GainNode|null;mus:GainNode|null;on:boolean;music:boolean;prev:any;next:number;bar:number;iv:any;lastLeft?:number}={ctx:null,out:null,mus:null,on:ls.get('ml-snd')!==false,music:ls.get('ml-mus')!==false,prev:null,next:0,bar:0,iv:null};
function audio(){
  if(SND.ctx)return SND.ctx;
  try{const A=window.AudioContext||window.webkitAudioContext;if(!A)return null;
    const c=new A(),comp=c.createDynamicsCompressor();comp.connect(c.destination);
    SND.out=c.createGain();SND.out.gain.value=.55;SND.out.connect(comp);
    SND.mus=c.createGain();SND.mus.gain.value=0;SND.mus.connect(comp);SND.ctx=c;
  }catch(e){return null}
  return SND.ctx;
}
document.addEventListener('pointerdown',()=>{const c=audio();if(c&&c.state==='suspended')c.resume();musicSync()},{passive:true});
const mf=m=>440*2**((m-69)/12);
function tone(f,d,o:any={}){
  const c=SND.ctx;if(!c||!SND.on&&!o.mus)return;
  const t=(o.at||c.currentTime)+(o.w||0),g=c.createGain(),osc=c.createOscillator();
  osc.type=o.type||'sine';osc.frequency.setValueAtTime(f,t);if(o.to)osc.frequency.exponentialRampToValueAtTime(o.to,t+d);
  const v=o.v||.2,a=o.a||.005;g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(v,t+a);g.gain.exponentialRampToValueAtTime(.0001,t+d);
  let n:AudioNode=osc;if(o.lp){const f2=c.createBiquadFilter();f2.type='lowpass';f2.frequency.value=o.lp;osc.connect(f2);n=f2}
  n.connect(g);g.connect(o.mus?SND.mus:SND.out);osc.start(t);osc.stop(t+d+.05);
}
function noise(d,o:any={}){
  const c=SND.ctx;if(!c||!SND.on&&!o.mus)return;
  const t=(o.at||c.currentTime)+(o.w||0),len=Math.max(1,c.sampleRate*d|0),b=c.createBuffer(1,len,c.sampleRate),x=b.getChannelData(0);
  for(let i=0;i<len;i++)x[i]=(Math.random()*2-1)*(1-i/len)**(o.k||2);
  const s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();s.buffer=b;f.type=o.ft||'bandpass';f.frequency.value=o.f||2500;f.Q.value=o.q||.8;
  g.gain.value=o.v||.25;s.connect(f);f.connect(g);g.connect(o.mus?SND.mus:SND.out);s.start(t);
}
const FX:Fx={
  card(){noise(.11,{f:3200,v:.3});tone(320,.08,{type:'triangle',v:.12,to:140})},
  draw(n){for(let k=0;k<Math.min(n,8);k++)noise(.07,{f:1800+k*120,v:.18,w:k*.06})},
  shuffle(){for(let k=0;k<16;k++)noise(.05,{f:2400+Math.random()*1500,v:.14,w:k*.045})},
  turn(){tone(784,.22,{type:'sine',v:.16});tone(1175,.35,{type:'sine',v:.14,w:.11})},
  penalty(n){const big=n>=10;tone(big?220:330,big?.7:.35,{type:'sawtooth',v:.12,to:big?45:110,lp:1600});if(big){tone(70,.6,{v:.4,to:30});noise(.5,{ft:'lowpass',f:500,v:.35})}if(n>=99){tone(110,1.3,{type:'square',v:.08,to:30,lp:900,w:.25});noise(1.1,{ft:'lowpass',f:300,v:.5,w:.2,k:1.2})}},
  eat(n){FX.draw(n);tone(200,.5,{type:'triangle',v:.12,to:90,w:.1})},
  rev(){tone(300,.14,{type:'square',v:.07,to:700,lp:2200});tone(700,.14,{type:'square',v:.07,to:300,lp:2200,w:.14})},
  skip(){tone(240,.09,{type:'square',v:.1,lp:1500});tone(180,.12,{type:'square',v:.1,lp:1500,w:.1})},
  wild(){[0,4,7,11,14].forEach((s,k)=>tone(mf(76+s),.4,{type:'triangle',v:.08,w:k*.05}))},
  shield(){tone(523,.5,{type:'sine',v:.14});tone(784,.6,{type:'sine',v:.1,w:.04});noise(.3,{f:6000,v:.08})},
  click(){noise(.03,{ft:'highpass',f:3000,v:.4});tone(1200,.03,{type:'square',v:.06})},
  bang(){noise(.9,{ft:'lowpass',f:900,v:.9,k:1.4});tone(90,.6,{v:.5,to:28})},
  win(){[60,64,67,72,76,79,84].forEach((m,k)=>tone(mf(m),.5,{type:'triangle',v:.12,w:k*.09}));[72,76,79].forEach(m=>tone(mf(m),1.4,{type:'sine',v:.08,w:.7}))},
  lose(){[67,63,60,55].forEach((m,k)=>tone(mf(m),.45,{type:'triangle',v:.1,w:k*.18}))},
  last(){tone(660,.16,{type:'square',v:.08,lp:2500});tone(880,.3,{type:'square',v:.08,lp:2500,w:.16})},
  tick(){tone(1400,.05,{type:'square',v:.05})}
};
function vib(p){try{navigator.vibrate&&navigator.vibrate(p)}catch(e){}}
/* música de ambiente: lounge suave en La menor */
const PROG=[[45,57,60,64,67,71],[38,53,57,60,64],[43,53,59,64,69],[36,55,59,62,64]];
function musicBar(t){
  const c=SND.ctx,ch=PROG[SND.bar%4],B=60/92,tense=S&&(S.pending>=6||S.players.some(p=>!p.out&&p.hand.length===1));
  ch.slice(1).forEach(m=>{tone(mf(m),B*4.1,{mus:1,at:t,type:'triangle',v:.035,a:.5,lp:1300});tone(mf(m)*1.004,B*4.1,{mus:1,at:t,type:'sine',v:.025,a:.6})});
  tone(mf(ch[0]),B*1.6,{mus:1,at:t,type:'sine',v:.16,a:.02});tone(mf(ch[0]+7),B*1.2,{mus:1,at:t+B*2,type:'sine',v:.12,a:.02});
  for(let k=0;k<(tense?16:8);k++)noise(.05,{mus:1,at:t+k*B*(tense?.25:.5),ft:'highpass',f:7000,v:k%2?.03:.05});
  const pent=[69,72,74,76,79,81];for(let k=0;k<4;k++)if(Math.random()<(tense?.6:.35))tone(mf(pent[Math.random()*6|0]),B*.9,{mus:1,at:t+k*B+B*.5*(Math.random()<.5?1:0),type:'sine',v:.045,a:.01});
  SND.bar++;return B*4;
}
function musicSync(){
  const c=SND.ctx;if(!c)return;
  SND.mus.gain.setTargetAtTime(SND.music?.6:0,c.currentTime,.4);
  if(SND.music&&!SND.iv){SND.next=c.currentTime+.1;SND.iv=setInterval(()=>{if(!SND.music||c.state!=='running')return;while(SND.next<c.currentTime+1.2)SND.next+=musicBar(SND.next)},300)}
}
function fxText(t,cls=''){const e=$('fx');if(!e)return;e.className='';void e.offsetWidth;e.className='go '+cls;e.textContent=t}
function sfx(){
  try{
    const t=topCard(),vi=viewer(),cnt=S.players.reduce((a,p)=>a+p.hand.length,0);
    const now={gid:S.gid,top:t&&t.id,pend:S.pending,cnt,turn:S.turn,phase:S.phase,ch:S.rr?S.rr.ch:-1,done:!!(S.rr&&S.rr.done),mine:vi>=0?S.players[vi].hand.length:0};
    const p=SND.prev;SND.prev=now;if(!p)return;
    if(now.gid!==p.gid){FX.shuffle();return}
    if(now.top!==p.top&&t){
      const v=t.v;
      if(dv(t)){FX.card();FX.penalty(dv(t));fxText('+'+now.pend,dv(t)>=10?'big':'');if(dv(t)>=10)shake()}
      else if(v==='rev'){FX.card();FX.rev();fxText('⇄')}
      else if(v==='skip'||v==='all'){FX.card();FX.skip();fxText(v==='all'?'¡Todos!':'⊘')}
      else if(v==='shield'){FX.card();FX.shield();fxText('Escudo')}
      else if(isWild(t)){FX.card();FX.wild()}
      else FX.card();
    }
    if(now.cnt>p.cnt&&now.top===p.top){const n=now.cnt-p.cnt;p.pend&&!now.pend?FX.eat(n):FX.draw(n);if(vi>=0&&now.mine>p.mine+3)vib(120)}
    if(now.ch>p.ch&&now.ch>0&&!now.done)FX.click();
    if(now.done&&!p.done){FX.bang();vib([60,40,200]);shake()}
    if(now.phase==='over'&&p.phase!=='over'){(vi<0||vi===S.winner)?FX.win():FX.lose()}
    else if(now.phase==='play'&&vi===S.turn&&vi>=0&&!S.players[vi].bot&&(p.turn!==now.turn||p.phase!=='play'))FX.turn();
  }catch(e){}
}
