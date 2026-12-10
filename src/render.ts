/* ---------- render ---------- */
const ICON={
  skip:'<circle cx="20" cy="20" r="13" fill="none" stroke="currentColor" stroke-width="5"/><path d="M11 29L29 11" stroke="currentColor" stroke-width="5" stroke-linecap="round"/>',
  rev:'<path d="M8 17a11 11 0 0 1 19-6" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round"/><path d="M29 4v9h-9" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/><path d="M32 23a11 11 0 0 1-19 6" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round"/><path d="M11 36v-9h9" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>',
  all:'<circle cx="20" cy="20" r="10" fill="none" stroke="currentColor" stroke-width="4.5"/><path d="M13 27L27 13" stroke="currentColor" stroke-width="4.5" stroke-linecap="round"/><circle cx="20" cy="20" r="17" fill="none" stroke="currentColor" stroke-width="2.5" stroke-dasharray="4 4"/>',
  dis:'<rect x="9" y="6" width="16" height="20" rx="3" fill="currentColor" opacity=".45" transform="rotate(-10 17 16)"/><rect x="14" y="9" width="16" height="20" rx="3" fill="currentColor"/><path d="M22 31v6M18 34l4 4 4-4" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>',
  trade:'<path d="M6 14h24M24 7l7 7-7 7" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/><path d="M34 27H10M16 20l-7 7 7 7" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>',
  gift:'<path d="M11 21a7 7 0 0 1 2-13.5A9 9 0 0 1 30 10a6 6 0 0 1 0 11z" fill="currentColor"/><path d="M13 26l-2 6M20 26l-2 8M27 26l-2 6" stroke="currentColor" stroke-width="3.5" stroke-linecap="round"/>',
  shield:'<path d="M20 4l13 5v9c0 9-6 15-13 18C13 33 7 27 7 18V9z" fill="currentColor"/><path d="M14 19l5 5 8-9" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>',
  rr:'<circle cx="20" cy="20" r="16" fill="currentColor"/>'+[0,1,2,3,4,5].map(k=>{const a=k*Math.PI/3;return `<circle cx="${(20+9.5*Math.sin(a)).toFixed(1)}" cy="${(20-9.5*Math.cos(a)).toFixed(1)}" r="3.8" fill="${k===0?'#ff4d4d':'#fff'}"/>`}).join('')+'<circle cx="20" cy="20" r="2.6" fill="#fff"/>',
  w:'<path d="M20 3l4.5 11.5L36 20l-11.5 4.5L20 37l-4.5-12.5L4 20l11.5-5.5z" fill="#fff"/>',
  spy:'<path d="M3 20c5-8 11-12 17-12s12 4 17 12c-5 8-11 12-17 12S8 28 3 20z" fill="currentColor"/><circle cx="20" cy="20" r="7" fill="#fff"/><circle cx="20" cy="20" r="3.5" fill="currentColor"/>',
  copy:'<rect x="5" y="9" width="17" height="24" rx="3" fill="none" stroke="#fff" stroke-width="3" stroke-dasharray="4 3"/><rect x="16" y="5" width="18" height="25" rx="3" fill="#fff"/><path d="M21.5 13.5a3.6 3.6 0 1 1 5 3.3c-1 .5-1.5 1.2-1.5 2.4" fill="none" stroke="#333" stroke-width="2.6" stroke-linecap="round"/><circle cx="25" cy="24" r="1.7" fill="#333"/>'
};
const CORNER={skip:'⊘',rev:'⇄',w:'★',all:'⊗',dis:'≡',trade:'⇆',gift:'☁',shield:'⛉',rr:'◉',spy:'◎',copy:'?'};
const DESC={skip:'El siguiente jugador pierde su turno.',rev:'Cambia el sentido del juego. Con 2 jugadores, vuelves a tirar.',w:'Cambia el color al que tú quieras.',
  '+2':'El siguiente roba 2 cartas, a menos que responda con otro castigo.','+4':'El siguiente roba 4. Si es multicolor, eliges el color.','+6':'El siguiente roba 6.','+10':'El siguiente roba 10.','+99':'La bomba: el siguiente roba 99 cartas.',
  all:'Saltas a todos y vuelves a tirar tú.',dis:'Tiras también todas tus cartas de ese color.',trade:'Cambias tu mano completa con quien elijas.',gift:'Todos los demás roban 2 cartas.',
  shield:'Anula cualquier castigo que te llegue.',rr:'Ruleta rusa: se juega el revólver o la ruleta de color.',spy:'Eliges a un rival y sus cartas se muestran a todos los jugadores.',copy:'Se vuelve la carta que quieras, en el color que quieras. Todas menos el +99.'};
function desc(c){
  if(/^\d$/.test(c.v))return `Número ${c.v}. Tíralo sobre ${c.c?CN[c.c]:'su color'} o sobre otro ${c.v}.`+(c.v==='7'&&R.r7?' Regla del 7: cambias tu mano con quien elijas.':'')+(c.v==='0'&&R.r0?' Regla del 0: todos pasan su mano.':'');
  return (DESC[c.v]||'')+(c.copy?' (Es una Copia.)':'')+(isWild(c)?' Multicolor: se tira sobre cualquier carta.':c.c?` Solo sobre ${CN[c.c]} o sobre otra igual.`:'');
}
function rarity(c){if(c.v==='+99')return 'leg';if(isWild(c)&&c.v!=='w')return 'epic';if(['+4','+6','+10','trade','gift','shield','rr','spy'].includes(c.v))return 'rare';return ''}
function cardHTML(c,cls='',attr=''){
  if(!c)return '';
  const wild=isWild(c),rar=rarity(c),num=/^\d$/.test(c.v);
  const face=CORNER[c.v]||c.v;
  let inner;
  if(num)inner=`<b class="num ${c.v==='6'||c.v==='9'?'ul':''}">${c.v}</b>`;
  else if(dv(c))inner=`<b class="num pl ${c.v==='+99'?'xl':c.v.length>2?'l':''}">${c.v}</b>`;
  else inner=`<svg viewBox="0 0 40 40" aria-hidden="true">${ICON[c.v]||''}</svg>`;
  const col=wild?(c.v==='+99'?'c-x':'c-k'):'c-'+c.c;
  return `<button class="card ${col} ${rar?'r-'+rar:''} ${num?'':'sp'} ${c.copy?'cp':''} ${cls}" ${attr} aria-label="${label(c)}" data-tip="${esc(label(c)+'|'+desc(c))}"><i class="tl">${face}</i><span class="plate"><span class="pi">${inner}</span></span><i class="br">${face}</i>${rar?'<i class="gem"></i>':''}</button>`;
}
function viewer(){
  if(NET){if(NET.role==='host')return S.players.findIndex(p=>p.peer==='host');return NET.me==null?-1:NET.me}
  const hs=S.players.map((p,i)=>i).filter(i=>!S.players[i].bot);
  if(hs.length===1)return hs[0];
  if(!cur().bot&&S.phase!=='cover')return S.turn;
  return -1;
}
let SORT=ls.get('ml-sort')||'color',HELP=false,HIST=false,EMO=false,PREVH=null;
let LOGTOP='',OVTOP='',OV_HOLD=0,OV_T=0;
function renderLog(){
  const el=$('log');if(!el)return;
  const changed=setHTML(el,S.log.slice(0,3).map((m,k)=>`<div style="opacity:${1-k*.3}">${m}</div>`).join(''));
  if(changed&&S.log[0]!==LOGTOP&&LOGTOP&&!ANIM.reduce){const f=el.firstElementChild as HTMLElement;if(f)f.animate([{transform:'translateY(10px)',opacity:0},{transform:'none',opacity:1}],{duration:280,easing:'cubic-bezier(.22,1,.36,1)'})}
  LOGTOP=S.log[0]||'';
}
/* Mano de cada rival en abanico frente a su asiento: un reverso por carta, en vivo.
   Con la Espía, la mano espiada se voltea para todos. */
function renderFans(vi:number,base:number,N:number){
  const box=$('fans');if(!box)return;
  const rev=S.phase==='peek'&&S.peek?S.peek.target:-1;
  while(box.children.length>N)box.lastElementChild.remove();
  S.players.forEach((q,i)=>{
    let f=box.children[i] as HTMLElement;
    if(!f){f=document.createElement('div');box.appendChild(f)}
    const a=(90+(i-base)*360/N)*Math.PI/180,x=Math.cos(a),y=Math.sin(a);
    const hide=i===vi||q.out;
    const n=hide?0:q.hand.length,show=Math.min(n,16);
    f.className='fan '+(y>.35?'up':'down')+(rev===i?' open':'');
    f.style.cssText=`--x:${x.toFixed(3)};--y:${y.toFixed(3)};--n:${Math.max(1,show-1)};--tilt:${(x*-14).toFixed(1)}deg`;
    const peekCards=rev===i&&S.peek?(Array.isArray(S.peek.cards)?S.peek.cards:q.hand):null;
    patchKeyed(f,peekCards?peekCards.map(c=>({key:'c'+c.id,html:cardHTML(c,'','tabindex="-1"')})):
      Array.from({length:show},(_,k)=>({key:'b'+k,html:`<span class="card back" style="--k:${k}"></span>`})));
  });
}
function render(){
  const snap=animSnap();
  const p=cur(),vi=viewer(),mine=vi===S.turn&&S.phase==='play'&&!p.bot;
  sfx();
  const N=S.players.length,hs=S.players.map((q,i)=>i).filter(i=>!S.players[i].bot),base=NET?Math.max(0,vi):hs.length===1?hs[0]:0;
  patchKeyed($('seats'),S.players.map((q,i)=>{const a=(90+(i-base)*360/N)*Math.PI/180;return {key:'p'+i,html:`<div class="seat ${i===S.turn&&S.phase!=='over'?'on':''} ${q.out?'out':''} ${q.hand.length===1&&!q.out?'one':''}" style="--x:${Math.cos(a).toFixed(3)};--y:${Math.sin(a).toFixed(3)};--l:${LIGHTS[i%8]}" title="${esc(q.name)}${q.bot?' (bot)':''}"><span class="lamp av">${q.bot?'🤖':esc((q.name.trim()[0]||'?').toUpperCase())}</span><span class="nm">${esc(q.name)}</span><span class="n">${q.hand.length}</span>${q.hand.length===1&&!q.out?'<span class="tag">¡Última!</span>':''}${R.points?`<span class="tag">${+q.pts||0}</span>`:q.wins?`<span class="tag">${'★'.repeat(Math.min(q.wins,3))}</span>`:''}</div>`}}));
  renderFans(vi,base,N);
  $('ring').style.setProperty('--cc',`var(--${S.color})`);
  $('arw').className='arw'+(S.dir<0?' ccw':'');
  $('arw').title='Color '+CN[S.color]+', sentido '+(S.dir>0?'horario':'antihorario');
  ['a1','a2'].forEach(id=>{const e=$(id);e.setAttribute('stroke',`var(--${S.color})`);e.setAttribute('d',S.dir>0?(id==='a1'?'M9.4 32.4A44 44 0 0 1 86 25':'M90.6 67.6A44 44 0 0 1 14 75'):(id==='a1'?'M90.6 32.4A44 44 0 0 0 14 25':'M9.4 67.6A44 44 0 0 0 86 75'))});
  setHTML($('deck'),`<span class="card back"></span><span class="cnt" title="Cartas en el mazo">${R.infinite?'∞':S.deck.length}</span>`);
  $('deck').disabled=!mine||(S.drew&&!S.pending);
  $('deck').classList.toggle('glow',mine&&!S.drew&&!p.hand.some(canPlay));
  patchKeyed($('discard'),S.pile.slice(-3).map((c,k,a)=>({key:'c'+c.id,html:cardHTML(c,k===a.length-1?'top':'',`tabindex="-1" style="transform:rotate(${(c.id*37%30)-15}deg)"`)})));
  setHTML($('pend'),S.pending?`<span class="pill pend">+${S.pending}</span>`:'');
  renderLog();
  let bar='',emo='',handItems:Keyed[]=[],many=false;
  if(vi>=0){
    const me=S.players[vi],ord=c=>/^\d$/.test(c.v)?+c.v:dv(c)?20+dv(c):isWild(c)?200:15;
    const hand=me.hand.slice().sort(SORT==='num'?(a,b)=>ord(a)-ord(b)||(a.c||'z').localeCompare(b.c||'z'):(a,b)=>(a.c||'z').localeCompare(b.c||'z')||ord(a)-ord(b));
    const ids=new Set(me.hand.map(c=>c.id)),fresh=PREVH&&PREVH.vi===vi?PREVH.ids:null;PREVH={vi,ids};
    const drawLbl=S.pending&&mine?`Robar ${S.pending}`:'Robar';
    const canChal=mine&&R.challenge&&S.chal&&S.pending===4&&+S.chal.by!==S.turn;
    const left=me.hand.length;
    bar=`<div class="bar"><div class="who"><span class="lamp ${mine?'lit':''}" style="--l:${LIGHTS[vi%8]}"></span><span class="wn">${esc(me.name)}${me.out?' (eliminado)':''}</span><span class="left ${left===1?'hot':''}" title="Cartas que te faltan por tirar"><b>${left}</b><small>${left===1?'carta<br>por tirar':'cartas<br>por tirar'}</small></span>${R.points?`<span class="left"><b>${+me.pts||0}</b><small>de ${R.points}<br>puntos</small></span>`:''}</div>${mine&&S.deadline?'<span class="pill" id="clock"></span>':''}
      <button class="btn ${S.pending&&mine?'warn':''}" data-act="draw" data-gp-action="draw" ${mine&&(!S.drew||S.pending)?'':'disabled'}>${drawLbl}</button>
      ${canChal?'<button class="btn hot" data-act="chal">Desafiar</button>':''}
      <button class="btn" data-act="pass" data-gp-action="pass" ${mine&&S.drew&&!S.pending?'':'disabled'}>Pasar</button>
      ${R.last?`<button class="btn ${me.said||(S.catchable&&S.catchable.who===vi)?'hot':''}" data-act="last" data-gp-action="uno" ${(mine&&me.hand.length===2)||(S.catchable&&S.catchable.who===vi)?'':'disabled'}>¡Última!</button>`:''}
      ${S.catchable&&S.catchable.who!==vi&&S.players[S.catchable.who]?`<button class="btn catch" data-act="catch">¡Atrapar a ${esc(S.players[S.catchable.who].name)}!</button>`:''}
      <button class="btn ico" data-act="emo" title="Frases" aria-label="Frases" aria-expanded="${EMO}"><svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true"><path d="M4 5h16v11H9l-5 4z" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linejoin="round"/></svg></button>
      <button class="btn ico" data-act="sort" title="Ordenar por ${SORT==='num'?'color':'número'}" aria-label="Cambiar orden">${SORT==='num'?'123':'●●'}</button></div>`;
    emo=EMO?`<div class="emo">${PHRASES.map((t,i)=>`<button class="btn" data-act="say" data-i="${i}">${t}</button>`).join('')}</div>`:'';
    many=hand.length>14;
    handItems=hand.map(c=>{const jump=!mine&&canJump(vi,c),ok=mine?canPlay(c):jump;
      return {key:'h'+c.id,html:cardHTML(c,(mine||jump?(ok?'ok':'no'):'')+(jump?' jump':'')+(fresh&&!fresh.has(c.id)?' new':''),(ok||mine?`data-play="${c.id}" data-gp-card`:'tabindex="-1"')+` data-cid="${c.id}"`)}});
  }else{PREVH=null;bar='<div style="min-height:120px"></div>'}
  const dk=$('dock');if(!$('dbar'))dk.innerHTML='<div id="dbar"></div><div id="demo"></div><div id="dhand" class="hand"></div>';
  setHTML($('dbar'),bar);setHTML($('demo'),emo);
  $('dhand').className='hand'+(many?' many':'');patchKeyed($('dhand'),handItems);
  {const t=topCard(),tid=t?S.gid+':'+t.id:'';if(OVTOP&&tid!==OVTOP&&!ANIM.reduce)OV_HOLD=Date.now()+620;OVTOP=tid}
  renderOv();
  animAfter(snap);
  statTrack();
  if(TIP.el&&!TIP.el.isConnected)tipHide();
  netBcast();
}
function confetti(){let s='';for(let k=0;k<70;k++)s+=`<i style="left:${Math.random()*100}%;background:${['var(--r)','var(--y)','var(--g)','var(--b)','#fff'][k%5]};animation-delay:${(Math.random()*1.5).toFixed(2)}s;animation-duration:${(2.4+Math.random()*2).toFixed(2)}s;transform:rotate(${Math.random()*360|0}deg)"></i>`;return `<div class="confetti" aria-hidden="true">${s}</div>`}
function helpHTML(){
  const show=[[{c:'r',v:'7'},'Número','Tíralo sobre su mismo color o sobre el mismo número. Con la regla del 7 cambias tu mano y con la del 0 todos la pasan.'],
    [{c:'g',v:'skip'},'Salto','El siguiente pierde el turno.'],[{c:'b',v:'rev'},'Reversa','Cambia el sentido del juego.'],
    ...CARD_KEYS.filter(k=>R.cards&&R.cards[k[0]]).map(k=>[{c:['w','plus99','copy'].includes(k[0])?null:(R.colorSp||k[0]==='plus2'||k[0]==='all'||k[0]==='dis')?'y':null,v:{plus2:'+2',plus4:'+4',plus6:'+6',plus10:'+10',plus99:'+99'}[k[0]]||k[0]},k[1],k[2]])];
  return `<div class="box help" data-gp-modal><h2>Las cartas</h2><p>Las cartas multicolor se tiran sobre cualquier carta. Las de color, solo sobre su color o sobre una carta igual. Las que tienen un rombo brillante son raras. Pasa el mouse sobre una carta, o déjala presionada en el teléfono, para ver qué hace.</p>
  <p>Puedes arrastrar una carta hasta la pila para tirarla. Con teclado: <b>1</b> a <b>9</b> tiran la carta jugable de ese lugar, <b>R</b> roba, <b>P</b> pasa, <b>U</b> grita ¡Última! y <b>O</b> ordena tu mano.</p>
  <div class="hl">${show.map(([c,n,d])=>`<div>${cardHTML(c,'','tabindex="-1"')}<span><b>${n}</b>${esc(d)}</span></div>`).join('')}</div>
  <div class="foot"><button class="btn hot" data-act="helpx" data-gp-action="cancel">Entendido</button></div></div>`;
}
function renderOv(){
  let h='';const p=cur();
  const notMe=k=>NET&&viewer()!==k;
  if(S.phase==='color'&&notMe(S.turn))h=`<div class="box"><h2>Eligiendo color…</h2><p><b>${esc(p.name)}</b> está eligiendo el color.</p></div>`;
  else if(S.phase==='swap'&&notMe(S.turn))h=`<div class="box"><h2>Cambio de mano</h2><p><b>${esc(p.name)}</b> está eligiendo con quién cambiar.</p></div>`;
  else if(S.phase==='spy'&&notMe(S.turn))h=`<div class="box"><h2>Espía</h2><p><b>${esc(p.name)}</b> está eligiendo a quién espiar.</p></div>`;
  else if(S.phase==='copy'&&notMe(S.turn))h=`<div class="box"><h2>Copia</h2><p><b>${esc(p.name)}</b> está eligiendo en qué carta convertirla.</p></div>`;
  else if(S.phase==='spy')h=`<div class="box" data-gp-modal><h2>Espía</h2><p>¿A quién le volteas las cartas? Todos las verán.</p><div class="row">${S.players.map((q,j)=>j===S.turn||q.out?'':`<button class="btn" data-act="spyp" data-j="${j}" data-gp-item>${esc(q.name)} · ${q.hand.length} cartas</button>`).join('')}</div></div>`;
  else if(S.phase==='peek'&&S.peek){const tg=S.players[S.peek.target]||{name:'',hand:[]},cards=Array.isArray(S.peek.cards)?S.peek.cards:tg.hand;
    h=`<div class="box" data-gp-modal><h2>Cartas de ${esc(tg.name)}</h2><p><b>${esc((S.players[S.peek.by]||{name:''}).name)}</b> las voltea: todos las están viendo.</p><div class="peek">${cards.map((c,k)=>c&&c.v?cardHTML(c,'',`tabindex="-1" style="--k:${k}"`):'').join('')}</div>${viewer()===S.peek.by&&!(S.players[S.peek.by]||{}).bot?'<button class="btn hot" data-act="peekok" data-gp-item>Listo</button>':'<p style="opacity:.7">Esperando a que siga el juego…</p>'}</div>`}
  else if(S.phase==='copy'){const opts=copyOpts();
    h=`<div class="box" data-gp-modal><h2>Copia</h2><p>Elige el color y luego la carta en la que se convierte.</p><div class="row">${COL.map(c=>`<button class="sw ${COPYC===c?'sel':''}" style="--c:var(--${c})" data-act="copyc" data-c="${c}" data-gp-item aria-pressed="${COPYC===c}">${CN[c]}</button>`).join('')}</div>
    <div class="cpick">${opts.map(v=>cardHTML({c:WILDV.has(v)?null:COPYC,v},'',`data-act="copy" data-v="${v}" data-c="${COPYC}" data-gp-item`)).join('')}</div></div>`}
  else if(S.phase==='cover')h=`<div class="box" data-gp-modal><span class="lamp lit big" style="--l:${LIGHTS[S.turn%8]}"></span><h2>${esc(p.name)}</h2><p>Pasa el dispositivo. Los demás, no miren.</p>${S.pending?`<p><b style="color:var(--r)">Te llega un castigo de +${S.pending}.</b></p>`:''}<button class="btn hot" data-act="reveal" data-gp-item>Ver mis cartas</button><p style="margin:14px 0 0;font-size:14px">¿Cada quien en su teléfono? <button class="btn" data-act="online" style="min-height:36px;padding:4px 12px">Jugar en línea</button></p></div>`;
  else if(S.phase==='color')h=`<div class="box" data-gp-modal><h2>Elige color</h2><p>${label(S.wait)}</p><div class="row">${COL.map(c=>`<button class="sw" style="--c:var(--${c})" data-act="color" data-c="${c}" data-gp-item>${CN[c]}</button>`).join('')}</div></div>`;
  else if(S.phase==='swap')h=`<div class="box" data-gp-modal><h2>Cambiar mano</h2><p>¿Con quién cambias tu mano?</p><div class="row">${S.players.map((q,j)=>j===S.turn||q.out?'':`<button class="btn" data-act="swap" data-j="${j}" data-gp-item>${esc(q.name)} · ${q.hand.length} cartas</button>`).join('')}</div></div>`;
  else if(S.phase==='roulette'&&S.rr){
    const r=S.rr;
    if(r.mode==='gun'){
      const sh=S.players[r.shooter];
      h=`<div class="box" data-gp-modal><h2>Ruleta rusa</h2><p>Una bala en seis recámaras. Quien la reciba roba ${R.rrN}.</p>
      <svg class="drum ${r.spin?'spin':''}" viewBox="0 0 200 200" aria-hidden="true"><circle cx="100" cy="100" r="92" fill="#3d3d44" stroke="#c9c2b0" stroke-width="6"/><circle cx="100" cy="100" r="80" fill="#55555e"/>${[0,1,2,3,4,5].map(k=>{const a=k*Math.PI/3;const used=k<r.ch;return `<circle cx="${100+52*Math.sin(a)}" cy="${100-52*Math.cos(a)}" r="22" fill="${r.done&&k===r.ch?'#ff5d5d':used?'#2a2a2f':'#111'}" stroke="${k===r.ch?'#ffd166':'#777'}" stroke-width="${k===r.ch?5:2}"/>`}).join('')}<circle cx="100" cy="100" r="14" fill="#c9c2b0"/></svg>
      ${r.done?`<div class="bang">¡BANG!</div><p>${r.msg}</p>`:`<p>${r.msg?r.msg+' ':''}Le toca a <b>${esc(sh.name)}</b>.</p>${sh.bot?'<p>El bot aprieta…</p>':notMe(r.shooter)?`<p>Esperando a que ${esc(sh.name)} apriete…</p>`:'<button class="btn warn" data-act="pull" data-gp-item>Apretar el gatillo</button>'}`}</div>`;
    }else h=`<div class="box" data-gp-modal><h2>Ruleta de color</h2><p><b>${esc(S.players[r.victim].name)}</b> voltea hasta encontrar ${CN[S.color]}: ${r.cards.length} cartas.</p><div class="mini">${r.cards.map(c=>cardHTML(c,'','tabindex="-1"')).join('')}</div><button class="btn hot" data-act="rrok" data-gp-item>Seguir</button></div>`;
  }
  else if(S.phase==='over'){
    const w=S.players[S.winner],pts=!!R.points,fin=!pts||S.matchOver;
    const title=pts?(fin?`¡${esc(w.name)} gana la partida!`:`${esc(w.name)} gana la ronda`):`¡${esc(w.name)} gana!`;
    const rows=S.players.slice().sort((a,b)=>pts?(+b.pts||0)-(+a.pts||0):b.wins-a.wins).map(q=>`<div><span class="lamp lit" style="--l:${LIGHTS[S.players.indexOf(q)%8]}"></span><b>${esc(q.name)}</b><span>${pts?`${+q.pts||0} / ${R.points} pts`:`${q.wins} victoria${q.wins===1?'':'s'}`}${q.out?' · eliminado':` · ${q.hand.length} cartas`}</span></div>`).join('');
    h=`${fin?confetti():''}<div class="box" data-gp-modal><div class="win">${title}</div>${pts?`<p>+${+S.gain||0} puntos por las cartas de los demás</p>`:''}<div class="score">${rows}</div>${NET&&NET.role==='guest'?'<p>Esperando a que el anfitrión siga…</p>':`<div class="row"><button class="btn hot" data-act="again" data-gp-item>${pts&&!fin?'Siguiente ronda':'Revancha'}</button><button class="btn" data-act="setup" data-gp-item>Cambiar mesa y reglas</button></div>`}</div>`;
  }
  if(HIST)h=`<div class="box" data-gp-modal><h2>Historial</h2><div class="hist">${S.log.map(m=>`<div>${m}</div>`).join('')||'<div>Sin jugadas todavía.</div>'}</div><button class="btn hot" data-act="histx" data-gp-action="cancel">Cerrar</button></div>`;
  if(ONL&&ONL.open)h=onlineHTML();
  if(HELP)h=helpHTML();
  if(draft)h=setupHTML();
  showOverlay(h,draft?'setup':HELP?'help':HIST?'hist':'');
}
function setupHTML(){
  const r=draft.R,seg=(k,opts)=>`<div class="seg" role="group">${opts.map(([v,t])=>`<button class="${r[k]===v?'on':''}" data-act="seg" data-k="${k}" data-v="${v}" aria-pressed="${r[k]===v}">${t}</button>`).join('')}</div>`;
  const tog=(k,n,d)=>`<button class="tog ${r[k]?'on':''}" data-act="tog" data-k="${k}" aria-pressed="${!!r[k]}"><span><b>${n}</b>${d?`<small>${d}</small>`:''}</span><i></i></button>`;
  const sample=k=>({c:['w','plus99','copy'].includes(k)?null:'r',v:{plus2:'+2',plus4:'+4',plus6:'+6',plus10:'+10',plus99:'+99'}[k]||k});
  const canon=x=>{x=normalize(x);return JSON.stringify(Object.keys(x).sort().map(k=>k==='cards'?CARD_KEYS.map(c=>!!x.cards[c[0]]):[k,x[k]]))};
  const mode=Object.keys(PRESETS).find(k=>canon(PRESETS[k])===canon(r));
  return `<div class="box setup" data-gp-modal><h2>Mesa y reglas</h2>
  ${NET?'<p>Los jugadores se manejan en la sala en línea.</p>':`<h3>Jugadores (${draft.seats.length})</h3>
  ${draft.seats.map((s,i)=>`<div class="pl"><span class="lamp lit" style="--l:${LIGHTS[i%8]}"></span><input id="pn${i}" data-seat="${i}" value="${esc(s.name)}" maxlength="16" aria-label="Nombre"><select id="pb${i}" data-seatbot="${i}" aria-label="Tipo"><option value="0" ${s.bot?'':'selected'}>Persona</option><option value="1" ${s.bot?'selected':''}>Bot</option></select><button class="btn" data-act="rm" data-i="${i}" ${draft.seats.length<=2?'disabled':''} aria-label="Quitar">Quitar</button></div>`).join('')}
  <button class="btn" data-act="addp" ${draft.seats.length>=8?'disabled':''}>Añadir jugador</button>`}
  <h3>Modo de juego</h3><div class="modes">${Object.keys(PRESETS).map(k=>`<button class="mode ${mode===k?'on':''}" data-act="preset" data-k="${k}"><b>${k}</b><small>${PRESET_TXT[k]}</small></button>`).join('')}</div>
  ${mode?'':'<p class="cust">Modo personalizado</p>'}
  <h3>Cartas en el mazo</h3><p class="hint">Toca una carta para quitarla o ponerla.</p>
  <div class="chips">${CARD_KEYS.map(([k,n])=>`<button class="chip ${r.cards[k]?'on':''}" data-act="tcard" data-k="${k}" aria-pressed="${!!r.cards[k]}">${cardHTML(sample(k),'','tabindex="-1" aria-hidden="true"').replace('<button','<span').replace(/<\/button>$/,'</span>')}<span>${n}</span></button>`).join('')}</div>
  <div class="opt"><span><b>Cartas especiales</b><small>Cuántas hay en el mazo</small></span>${seg('rarity',[['rara','Pocas'],['normal','Normales'],['mucha','Muchas']])}</div>
  ${tog('colorSp','Especiales también de color','Además de las multicolor, salen +4, Trueque, Escudo y demás de un solo color')}
  ${TOGGLES.map(([g,list])=>`<h3>${g}</h3><div class="togs">${list.map(([k,n,d,t,o])=>t==='seg'?`<div class="opt"><span><b>${n}</b>${d?`<small>${d}</small>`:''}</span>${seg(k,o)}</div>`:t==='num'?`<div class="opt"><label for="num_${k}"><b>${n}</b>${d?`<small>${d}</small>`:''}</label><span class="numwrap"><input type="number" class="numin" id="num_${k}" data-num="${k}" min="${o[0]}" max="${o[1]}" inputmode="numeric" value="${+r[k]||0}"></span></div>`:tog(k,n,d)).join('')}</div>`).join('')}
  <div class="foot"><button class="btn" data-act="cancel" data-gp-action="cancel">Cancelar</button><button class="btn hot" data-act="deal">Repartir</button></div></div>`;
}
function readDraft(){
  document.querySelectorAll('[data-seat]').forEach(el=>{draft.seats[+el.dataset.seat].name=el.value.trim()||'Jugador '+(+el.dataset.seat+1)});
  document.querySelectorAll('[data-seatbot]').forEach(el=>{draft.seats[+el.dataset.seatbot].bot=el.value==='1'});
  document.querySelectorAll('[data-num]').forEach(el=>{const v=parseInt(el.value,10);if(!isNaN(v))draft.R[el.dataset.num]=v});
  draft.R=normalize(draft.R);
}
const GAME_ACTS=new Set(['play','draw','pass','last','color','swap','pull','rrok','chal','copy','spyp','peekok','catch']);
const UI_ACTS=new Set(['snd','mus','help','helpx','sort','hist','histx','emo']);
document.addEventListener('click',e=>{
  const b=e.target.closest('[data-act],[data-play]');if(!b||b.disabled)return;
  const a=b.dataset.play?'play':b.dataset.act;
  if(a.startsWith('net')||a==='online'){netClick(a,b);return}
  if(UI_ACTS.has(a)){ui(a);return}
  if(a==='copyc'){if(COL.includes(b.dataset.c)){COPYC=b.dataset.c;renderOv()}return}
  if(a==='say'){emote(+b.dataset.i);return}
  if(!S)return;
  const d={a,id:+b.dataset.play||0,c:b.dataset.c,j:+b.dataset.j||0,v:b.dataset.v};
  if(NET&&NET.role==='guest'){if(GAME_ACTS.has(a))netSend({t:'act',d});return}
  if(NET&&GAME_ACTS.has(a)){act(d,viewer());return}
  const vi=viewer();
  act(d,(a==='play'&&vi>=0&&vi!==S.turn)||a==='catch'?vi:null,b);
});
function ui(a){
  if(a==='snd'){SND.on=!SND.on;ls.set('ml-snd',SND.on);audio();FX.card()}
  else if(a==='mus'){SND.music=!SND.music;ls.set('ml-mus',SND.music);audio();musicSync()}
  else if(a==='help'){HELP=true;renderOv();return}
  else if(a==='helpx'){HELP=false;renderOv();return}
  else if(a==='sort'){SORT=SORT==='num'?'color':'num';ls.set('ml-sort',SORT);if(S)render()}
  else if(a==='hist'){HIST=true;renderOv();return}
  else if(a==='histx'){HIST=false;renderOv();return}
  else if(a==='emo'){EMO=!EMO;if(S)render();return}
  syncBtns();
}
function syncBtns(){const a=$('bsnd'),b=$('bmus');if(a)a.setAttribute('aria-pressed',String(SND.on));if(b)b.setAttribute('aria-pressed',String(SND.music))}
function act(d:Action,who:number|null,b?:HTMLElement){
  const a=d.a,human=!cur().bot,turnOk=who==null||who===S.turn;
  if(a==='catch'){if(who!=null&&who>=0)catchLast(who);return}
  if(a==='last'&&S.catchable&&(who==null||who===S.catchable.who)&&(who!=null||S.catchable.who===S.turn||S.catchable.who===viewer())){
    const k=S.catchable;S.catchable=null;S.players[k.who].said=false;log(`<b>${esc(S.players[k.who].name)}</b> gritó ¡Última! a tiempo.`);FX.last();render();return}
  if(a==='play'&&who!=null&&who!==S.turn){jumpIn(who,d.id);return}
  if(GAME_ACTS.has(a)&&a!=='pull'&&a!=='rrok'&&!turnOk)return;
  if(a==='play'){if(S.phase==='play'&&human)play(d.id);return}
  if(a==='setup'){draft={R:normalize(JSON.parse(JSON.stringify(R))),seats:SEATS.map(s=>Object.assign({},s))};renderOv()}
  else if(a==='cancel'){draft=null;renderOv()}
  else if(a==='addp'){readDraft();draft.seats.push({name:'Jugador '+(draft.seats.length+1),bot:false});renderOv()}
  else if(a==='rm'&&b){readDraft();draft.seats.splice(+b.dataset.i,1);renderOv()}
  else if(a==='preset'&&b){readDraft();draft.R=normalize(JSON.parse(JSON.stringify(PRESETS[b.dataset.k])));renderOv()}
  else if(a==='tog'&&b&&draft){readDraft();draft.R[b.dataset.k]=!draft.R[b.dataset.k];draft.R=normalize(draft.R);renderOv()}
  else if(a==='tcard'&&b&&draft){readDraft();const k=b.dataset.k;draft.R.cards[k]=!draft.R.cards[k];draft.R=normalize(draft.R);renderOv()}
  else if(a==='seg'&&b&&draft){readDraft();const k=b.dataset.k,v=b.dataset.v;draft.R[k]=/^\d+$/.test(v)?+v:v;draft.R=normalize(draft.R);renderOv()}
  else if(a==='deal'){readDraft();R=normalize(draft.R);ls.set('ml-rules3',R);if(!NET){const names=new Set();draft.seats.forEach((s,i)=>{while(names.has(s.name))s.name+=' '+(i+1);names.add(s.name)});SEATS=draft.seats;ls.set('ml-seats',SEATS)}draft=null;if(NET&&ONL)ONL.open=false;newGame(false)}
  else if(a==='again'){draft=null;if(ONL)ONL.open=false;newGame(true)}
  else if(a==='reveal'&&S.phase==='cover'){S.phase='play';arm();render()}
  else if(a==='draw'&&S.phase==='play'&&human)doDraw();
  else if(a==='pass'&&S.phase==='play'&&human&&S.drew)advance(1);
  else if(a==='last'&&human){cur().said=!cur().said;if(cur().said)FX.last();render()}
  else if(a==='chal'&&S.phase==='play'&&human)challenge();
  else if(a==='color'&&S.phase==='color'&&COL.includes(d.c)){S.color=d.c;S.phase='play';const c=S.wait;S.wait=null;log(`Color elegido: ${CN[S.color]}.`);after(c)}
  else if(a==='swap'&&S.phase==='swap'&&S.players[d.j]&&d.j!==S.turn&&!S.players[d.j].out){S.phase='play';swap(d.j)}
  else if(a==='pull'&&S.phase==='roulette'&&S.rr&&(who==null||who===S.rr.shooter))pull();
  else if(a==='rrok'&&S.phase==='roulette')endRR();
  else if(a==='copy'&&S.phase==='copy'&&human)applyCopy(String(d.v||''),String(d.c||''));
  else if(a==='spyp'&&S.phase==='spy'&&human&&S.players[d.j]&&d.j!==S.turn&&!S.players[d.j].out){S.peek={by:S.turn,target:d.j};S.phase='peek';log(`<b>${esc(cur().name)}</b> muestra a todos las cartas de <b>${esc(S.players[d.j].name)}</b>.`);render()}
  else if(a==='peekok'&&S.phase==='peek'){S.peek=null;S.phase='play';advance(1)}
}
