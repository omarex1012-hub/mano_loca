/* ---------- frases rápidas, descripción de cartas y estadísticas ---------- */
const PHRASES=['¡Toma!','Jajaja','¡Nooo!','Ups','¡Rápido!','Buena jugada','GG'];
let emoLast=0;
function emote(i){
  if(!S||!(i>=0&&i<PHRASES.length)||Date.now()-emoLast<1500)return;emoLast=Date.now();EMO=false;
  if(NET&&NET.role==='guest')netSend({t:'emote',i});
  else emoteShow(NET?viewer():Math.max(0,viewer()<0?S.turn:viewer()),i,true);
  render();
}
function emoteShow(p,i,relay){
  if(!S||!S.players[p]||!(i>=0&&i<PHRASES.length))return;
  const seat=document.querySelectorAll('#seats .seat')[p];
  if(seat&&!ANIM.reduce)bubble(seat,PHRASES[i]);else if(seat)bump(seat,1.1);
  tone(mf(76+i*2),.12,{type:'triangle',v:.07});tone(mf(83+i*2),.18,{type:'triangle',v:.05,w:.08});
  log(`<b>${esc(S.players[p].name)}</b>: ${esc(PHRASES[i])}`);$('log')&&($('log').innerHTML=S.log.slice(0,3).map((m,k)=>`<div style="opacity:${1-k*.3}">${m}</div>`).join(''));
  if(relay&&NET&&NET.role==='host')for(const c of NET.conns.values())if(c.open)try{c.send({t:'emote',p,i})}catch(e){}
}
/* descripción arriba de la carta: mouse, foco de teclado o mando, y dejar presionado en el teléfono */
const TIP={el:null,lp:0,shownByPress:false};
function tipShow(card){
  const t=$('tip');if(!t||!card||!card.dataset.tip)return;
  const [n,d]=card.dataset.tip.split('|');
  const st=card.classList.contains('ok')?'Puedes tirarla ahora.':card.classList.contains('no')?'Ahora no se puede tirar.':'';
  t.innerHTML=`<b></b><span></span>${st?'<i></i>':''}`;t.querySelector('b').textContent=n;t.querySelector('span').textContent=d||'';if(st)t.querySelector('i').textContent=st;
  const m=/c-([rygb])/.exec(card.className);t.style.setProperty('--tc',m?inkOf(m[1]):'#ffd166');
  const r=card.getBoundingClientRect(),w=Math.min(280,innerWidth*.86);
  t.style.left=Math.max(w/2+6,Math.min(innerWidth-w/2-6,r.left+r.width/2))+'px';
  t.style.top=Math.max(t.offsetHeight+8,r.top-8)+'px';
  t.classList.add('on');TIP.el=card;
}
function tipHide(){const t=$('tip');if(t)t.classList.remove('on');TIP.el=null}
document.addEventListener('pointerover',e=>{if(e.pointerType==='touch'||ANIM.drag&&ANIM.drag.on)return;const c=e.target.closest&&e.target.closest('.card[data-tip]');if(c&&c!==TIP.el)tipShow(c);else if(!c&&TIP.el&&!TIP.shownByPress)tipHide()});
document.addEventListener('focusin',e=>{const c=e.target.closest&&e.target.closest('.card[data-tip]');if(c)tipShow(c)});
document.addEventListener('focusout',()=>{if(!TIP.shownByPress)tipHide()});
document.addEventListener('pointerdown',e=>{
  clearTimeout(TIP.lp);if(TIP.shownByPress){TIP.shownByPress=false;tipHide()}
  if(e.pointerType!=='touch')return;const c=e.target.closest&&e.target.closest('.card[data-tip]');if(!c)return;
  TIP.lp=setTimeout(()=>{if(ANIM.drag&&ANIM.drag.on)return;tipShow(c);TIP.shownByPress=true;vib(15)},450);
},{passive:true});
document.addEventListener('pointerup',()=>{clearTimeout(TIP.lp);if(TIP.shownByPress){ANIM.eatClick=true;setTimeout(()=>{ANIM.eatClick=false},60)}},true);
document.addEventListener('pointermove',e=>{if(ANIM.drag&&ANIM.drag.on){clearTimeout(TIP.lp);if(TIP.el)tipHide()}},{passive:true});
new MutationObserver(()=>{const g=document.querySelector('.card.gp-focus');if(g)tipShow(g);else if(TIP.el&&!TIP.el.isConnected)tipHide()}).observe(document.body,{subtree:true,attributes:true,attributeFilter:['class'],childList:true});
/* estadísticas de este dispositivo */
let statGid=null;
function statTrack(){
  try{
    if(!S||S.phase!=='over'||statGid===S.gid+':'+S.winner)return;statGid=S.gid+':'+S.winner;
    if(R.points&&!S.matchOver)return;
    const vi=viewer(),me=vi>=0?vi:(S.players.filter(p=>!p.bot).length===1?S.players.findIndex(p=>!p.bot):-1);if(me<0)return;
    const st=ls.get('ml-stats')||{played:0,won:0};st.played=(+st.played||0)+1;if(S.winner===me)st.won=(+st.won||0)+1;ls.set('ml-stats',st);
  }catch(e){}
}

