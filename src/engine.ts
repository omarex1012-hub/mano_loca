const COL=['r','y','g','b'];
const CN={r:'Rojo',y:'Amarillo',g:'Verde',b:'Azul'};
const LIGHTS=['#ff4d6d','#3fd0ff','#b6ff3b','#ffb23f','#c77dff','#3dffb5','#ff7ae6','#fff04d'];
const CARD_KEYS=[
  ['w','Comodín','Multicolor: solo cambia el color'],
  ['plus2','+2','Dos por color'],
  ['plus4','+4','El siguiente roba 4'],
  ['plus6','+6','El siguiente roba 6'],
  ['plus10','+10','El siguiente roba 10'],
  ['plus99','+99','La bomba: roba 99 (rarísima)'],
  ['all','Saltar a todos','Vuelves a jugar tú'],
  ['dis','Descarte de color','Tiras todas tus cartas de ese color'],
  ['trade','Trueque','Cambias tu mano con quien elijas'],
  ['gift','Lluvia','Todos los demás roban 2'],
  ['shield','Escudo','Anula cualquier castigo'],
  ['rr','Ruleta rusa','Revólver o ruleta de color'],
  ['spy','Espía','Todos ven las cartas de un rival'],
  ['copy','Copia','Se vuelve la carta que quieras, menos el +99']
];
const ALLCARDS=()=>Object.fromEntries(CARD_KEYS.map(k=>[k[0],true]));
const BASE={mode:'normal',bots:'normal',jumpIn:true,catchLast:true,start:7,infinite:false,rarity:'rara',colorSp:true,cards:ALLCARDS(),stack:true,dodge:true,multi:true,r0:true,r7:true,drawUntil:true,cover:true,last:true,timerS:0,mercyMax:25,rrMode:'gun',rrN:5,challenge:true,numEnd:false,forcePlay:false,points:0};
const PRESETS={
  'Clásico':Object.assign({},BASE,{jumpIn:false,rarity:'normal',colorSp:false,cards:{w:true,plus2:true,plus4:true},stack:false,dodge:false,multi:false,r0:false,r7:false,drawUntil:false,mercyMax:0,points:500}),
  'Frenético':Object.assign({},BASE),
  'Caos total':Object.assign({},BASE,{start:10,infinite:true,rarity:'mucha',timerS:10,mercyMax:30,rrN:8,forcePlay:true}),
  'Ruleta rusa':Object.assign({},BASE,{mode:'rr',cards:{w:true,rr:true,shield:true,spy:true},rarity:'mucha',colorSp:true,rrMode:'gun',rrN:4,mercyMax:20,stack:false,dodge:false,challenge:false,r0:false,r7:false,drawUntil:false,points:0})
};
const PRESET_TXT={'Clásico':'Lo de siempre: +2, +4 y comodines. A 500 puntos.','Frenético':'Todas las cartas locas, raras de conseguir. Apilar, regla del 0 y del 7.','Caos total':'Muchas especiales, mazo infinito, 10 s por turno.','Ruleta rusa':'Ruletas por todos lados. Gana quien se vacíe; con 20 cartas quedas fuera.'};
const TOGGLES:[string,any[]][]=[
  ['Castigos',[['stack','Apilar castigos','Responde un castigo con otro igual o mayor y pásalo'],['dodge','Esquivar castigos','Un Salto o Reversa del color pasa el castigo'],['challenge','Desafiar el +4 multicolor','Si quien lo tiró tenía el color, roba él 4; si no, tú robas 6'],['mercyMax','Máximo de cartas por jugador','Quien llegue a este número queda eliminado. 0 = sin límite','num',[0,150]]]],
  ['Turnos',[['r0','Regla del 0','Todos pasan su mano en el sentido del juego'],['r7','Regla del 7','Cambias tu mano con quien elijas'],['drawUntil','Robar hasta poder jugar','Si no, robas solo una'],['forcePlay','Juega lo que robes','Si la carta robada se puede tirar, se tira sola'],['timerS','Tiempo por turno','Si se acaba, robas 1 y pierdes el turno','seg',[[0,'Sin límite'],[15,'15 s'],[10,'10 s'],[5,'5 s']]]]],
  ['Mano',[['multi','Tirar iguales','Al tirar un número, tiras todas tus cartas con ese número'],['last','Gritar ¡Última!','Si no lo pulsas antes de quedarte con 1 carta, robas 2'],['catchLast','Atrapar al que no gritó','Si alguien no grita ¡Última!, los demás tienen 4 s para atraparlo y que robe 2'],['jumpIn','Cortar','Si tienes una carta idéntica (mismo color y número) a la de la pila, tírala aunque no sea tu turno'],['numEnd','Terminar con número','Si tu última carta es especial, robas 2 y sigues'],['cover','Tapar cartas entre turnos','Con varias personas en un dispositivo']]],
  ['Partida',[['start','Cartas iniciales','Entre 3 y 20','num',[3,20]],['points','Duración','Gana quien llegue a los puntos sumando las cartas de los demás','seg',[[0,'1 ronda'],[200,'200 pts'],[500,'500 pts']]],['infinite','Mazo infinito','Nunca se acaba: cada carta robada sale al azar'],['rrMode','Ruleta rusa','','seg',[['gun','Revólver'],['color','Color']]],['rrN','Castigo de la bala','Cartas que roba quien recibe la bala','num',[1,30]],['bots','Bots','Qué tan bien juegan','seg',[['facil','Fácil'],['normal','Normal'],['dificil','Difícil']]]]]
];
function normalize(r){
  r=Object.assign({},BASE,r||{});r.cards=Object.assign({},r.cards||{});
  if(!r.v5){if(r.jumpIn==null)r.jumpIn=true;if(r.catchLast==null)r.catchLast=true;r.v5=true}
  if(!r.v4){if(Object.values(r.cards).filter(Boolean).length>6){if(r.cards.spy==null)r.cards.spy=true;if(r.cards.copy==null)r.cards.copy=true}r.v4=true}
  const cl=(v,a,b,d)=>{v=parseInt(v,10);return isNaN(v)?d:Math.max(a,Math.min(b,v))};
  r.start=cl(r.start,3,20,7);r.rrN=cl(r.rrN,1,30,5);r.mercyMax=cl(r.mercyMax,0,150,25);if(r.mercyMax>0&&r.mercyMax<r.start+3)r.mercyMax=r.start+3;
  if(!['facil','normal','dificil'].includes(r.bots))r.bots='normal';
  r.timer=r.timerS>0;r.mercy=r.mercyMax>0;r.plus2=!!r.cards.plus2;
  return r;
}
const ls={get(k:string):any{try{return JSON.parse(localStorage.getItem(k))}catch(e){return null}},set(k:string,v:any){try{localStorage.setItem(k,JSON.stringify(v))}catch(e){}}};
let R=normalize(ls.get('ml-rules3')||PRESETS['Frenético']);
let SEATS=ls.get('ml-seats')||[{name:'Jugador 1',bot:false},{name:'Jugador 2',bot:false},{name:'Bot Coco',bot:true}];
let S=null,timer=null,uid=0,draft=null,NET=null,ONL=null;
const $=(id:string)=>document.getElementById(id) as HTMLInputElement;
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const shuffle=a=>{for(let i=a.length-1;i>0;i--){const j=Math.random()*(i+1)|0;[a[i],a[j]]=[a[j],a[i]]}return a};
const dv=c=>({'+2':2,'+4':4,'+6':6,'+10':10,'+99':99}[c.v]||0);
const isWild=c=>c.c==null;
const label=c=>({skip:'Salto',rev:'Reversa',w:'Comodín',rr:'Ruleta rusa',all:'Saltar a todos',dis:'Descarte de color',trade:'Trueque',gift:'Lluvia',shield:'Escudo',spy:'Espía',copy:'Copia'}[c.v]||c.v)+(c.c?' '+CN[c.c]:'');
const sched=(f,ms)=>{clearTimeout(timer);if(NET&&NET.role==='guest')return;timer=setTimeout(f,ms)};

function buildDeck(){
  const d=[];const add=(c,v)=>d.push({id:++uid,c,v});const on=k=>!!(R.cards&&R.cards[k]);
  const m={rara:.5,normal:1,mucha:2}[R.rarity]||1,q=n=>Math.max(1,Math.round(n*m));
  for(const c of COL){add(c,'0');for(let n=1;n<=9;n++){add(c,''+n);add(c,''+n)}
    for(let k=0;k<2;k++){add(c,'skip');add(c,'rev');if(on('plus2'))add(c,'+2')}}
  if(on('w'))for(let k=0;k<4;k++)add(null,'w');
  const MULTI=[['plus4','+4',4],['plus6','+6',2],['plus10','+10',1],['plus99','+99',1],['trade','trade',2],['gift','gift',2],['shield','shield',2],['rr','rr',2],['spy','spy',1],['copy','copy',1]];
  for(const [k,v,n] of MULTI)if(on(k))for(let j=0;j<(k==='plus99'?(m>1?2:1):q(n));j++)add(null,v);
  const COLR=[['all','all',4,1],['dis','dis',4,1],['plus4','+4',4,0],['plus6','+6',4,0],['plus10','+10',2,0],['trade','trade',4,0],['gift','gift',4,0],['shield','shield',4,0],['rr','rr',4,0],['spy','spy',4,0]];
  for(const [k,v,n,always] of COLR){
    if(!on(k)||(!always&&!R.colorSp))continue;
    const tot=Math.round(+n*m),o=Math.random()*4|0;for(let j=0;j<tot;j++)add(COL[(o+j)%4],v);
  }
  if(R.mode==='rr'){for(const c of COL)for(let k=0;k<3;k++)add(c,'rr');for(let k=0;k<4;k++)add(null,'rr')}
  return d;
}
/* reparto justo: cada quien recibe casi la misma cantidad de cartas fuertes y nadie empieza con +10 o +99 */
function power(c){return isWild(c)||dv(c)>=2||['trade','gift','shield','rr','spy','copy','all','dis'].includes(c.v)}
function fairDeal(players,deck){
  const need=players.length*R.start,pool=[],rest=[];
  for(const c of deck){if(pool.length<need&&c.v!=='+99'&&c.v!=='+10')pool.push(c);else rest.push(c)}
  const pw=shuffle(pool.filter(power)),nm=shuffle(pool.filter(c=>!power(c))),order=shuffle(players.slice());
  players.forEach(p=>p.hand=[]);
  const cap=Math.ceil(R.start*.45);let k=0;
  for(const c of pw){const p=order[k%order.length];if(p.hand.length<cap){p.hand.push(c);k++}else rest.push(c)}
  for(const p of players){while(p.hand.length<R.start&&nm.length)p.hand.push(nm.pop());while(p.hand.length<R.start&&rest.length)p.hand.push(rest.shift())}
  rest.push(...nm);
  return shuffle(rest);
}
function cardPts(c){if(/^\d$/.test(c.v))return +c.v;if(c.v==='+99')return 99;return isWild(c)?50:20}
function endRound(){
  const w=S.players[S.winner];w.wins++;
  const g=S.players.reduce((a,q)=>a+(q===w?0:q.out?50:q.hand.reduce((x,c)=>x+cardPts(c),0)),0);
  S.gain=g;w.pts=(w.pts||0)+g;S.matchOver=!R.points||w.pts>=R.points;S.phase='over';S.chal=null;
  log(R.points?`<b>${esc(w.name)}</b> suma ${g} puntos.`:`<b>${esc(w.name)}</b> se quedó sin cartas.`);
}
function newGame(keepWins){
  clearTimeout(timer);
  const old=S;
  const players=(NET&&NET.role==='host'?NET.seats:SEATS).map(s=>({name:s.name,bot:s.bot,peer:s.peer||null,hand:[],out:false,said:false,wins:keepWins&&old?(old.players.find(p=>p.name===s.name)||{}).wins||0:0,pts:keepWins&&old&&!old.matchOver?(old.players.find(p=>p.name===s.name)||{}).pts||0:0}));
  let deck=buildDeck();
  while(deck.length<players.length*R.start+30)deck=deck.concat(buildDeck());
  shuffle(deck);
  deck=fairDeal(players,deck);
  let i=deck.findIndex(c=>/^\d$/.test(c.v));
  const first=deck.splice(i,1)[0];
  S={gid:Math.random()*1e9|0,catchable:null,peek:null,chal:null,gain:0,matchOver:false,tpl:R.infinite?buildDeck():null,deadline:0,players,deck,pile:[first],color:first.c,dir:1,turn:Math.random()*players.length|0,pending:0,pendMin:0,drew:false,phase:'play',winner:null,wait:null,rr:null,log:[]};
  log(`Nueva ${R.points&&keepWins&&old&&!old.matchOver?'ronda':'partida'}. Empieza <b>${esc(cur().name)}</b>.`);
  begin();
}
function cur(){return S.players[S.turn]}
function alive(){return S.players.filter(p=>!p.out)}
function humans(){return alive().filter(p=>!p.bot).length}
function topCard(){return S.pile[S.pile.length-1]}
function nextAlive(t){const N=S.players.length;let k=0;do{t=(t+S.dir+N)%N}while(S.players[t].out&&++k<N);return t}
function log(m){S.log.unshift(m);S.log=S.log.slice(0,40)}
function canPlay(c){
  if(S.pending>0)return c.v==='copy'||(R.stack&&dv(c)>=S.pendMin)||c.v==='shield'||(R.dodge&&(c.v==='skip'||c.v==='rev')&&c.c===S.color);
  return isWild(c)||c.c===S.color||(!isWild(topCard())&&c.v===topCard().v);
}
function takeCard(){
  if(R.infinite&&S.tpl){if(!S.bag||!S.bag.length)S.bag=shuffle(S.tpl.map(t=>({c:t.c,v:t.v})));const t=S.bag.pop();return {id:++uid,c:t.c,v:t.v}}
  if(!S.deck.length){const t=S.pile.pop();S.deck=shuffle(S.pile);S.pile=[t];if(!S.deck.length)return null}
  return S.deck.pop();
}
function drawFor(i,n){
  const p=S.players[i];let got=0;
  for(let k=0;k<n;k++){const c=takeCard();if(!c)break;p.hand.push(c);got++}
  p.said=false;
  if(R.mercy&&!p.out&&p.hand.length>=R.mercyMax){
    p.out=true;if(!R.infinite)S.deck=shuffle(S.deck.concat(p.hand));p.hand=[];
    log(`<b>${esc(p.name)}</b> llegó a ${R.mercyMax} cartas y queda eliminado.`);
    const a=alive();if(a.length===1)S.winner=S.players.indexOf(a[0]);
  }
  return got;
}
function begin(){
  S.drew=false;S.rr=null;S.deadline=0;
  if(S.winner!=null){endRound();render();return}
  const p=cur();
  if(p.bot){S.phase='play';render();sched(botMove,900)}
  else if(!NET&&humans()>1&&R.cover!==false){S.phase='cover';render()}
  else{S.phase='play';arm();render()}
}
function arm(){S.deadline=R.timer?Date.now()+R.timerS*1000:0}
function timeUp(){
  const p=cur();log(`<b>${esc(p.name)}</b> se quedó sin tiempo.`);
  if(S.pending){doDraw();return}
  drawFor(S.turn,1);advance(1);
}
function tick(){
  if(S&&S.catchable&&!(NET&&NET.role==='guest')&&(Date.now()>S.catchable.until||S.players[S.catchable.who].hand.length!==1)){S.catchable=null;render()}
  if(!S||!S.deadline)return;
  const left=Math.max(0,Math.ceil((S.deadline-Date.now())/1000)),el=$('clock');
  if(el){el.textContent=left+' s';el.classList.toggle('pend',left<=3);if(left<=3&&left>0&&SND.lastLeft!==left)FX.tick();SND.lastLeft=left}
  if(!(NET&&NET.role==='guest')&&Date.now()>=S.deadline&&S.phase==='play'&&!cur().bot){S.deadline=0;timeUp()}
}
function advance(n){let t=S.turn;for(let k=0;k<n;k++)t=nextAlive(t);S.turn=t;begin();schedJump()}
/* Cortar: con una carta idéntica a la de arriba (mismo color y valor) puedes tirar fuera de tu turno */
function canJump(i:number,c:Card){
  const t=topCard();
  return !!(R.jumpIn&&S&&S.phase==='play'&&S.pending===0&&i>=0&&i!==S.turn&&S.players[i]&&!S.players[i].out&&t&&c&&!isWild(c)&&!isWild(t)&&c.c===t.c&&c.v===t.v&&!t.copy);
}
function jumpIn(i:number,id:number){
  const c=S.players[i].hand.find(x=>x.id===id);if(!c||!canJump(i,c))return false;
  clearTimeout(timer);S.turn=i;S.drew=false;S.phase='play';S.deadline=0;
  log(`¡<b>${esc(S.players[i].name)}</b> corta con ${label(c)}!`);
  play(id);return true;
}
let jumpT:any=0,catchT:any=0;
function schedJump(){
  clearTimeout(jumpT);if(!R.jumpIn||(NET&&NET.role==='guest')||!S||S.phase!=='play'||S.pending)return;
  const t=topCard(),odds={facil:.1,normal:.3,dificil:.65}[R.bots]||.3;
  const cands=S.players.map((p,i)=>({p,i})).filter(({p,i})=>p.bot&&i!==S.turn&&!p.out&&p.hand.some(c=>canJump(i,c)));
  if(!cands.length||Math.random()>odds)return;
  const {p,i}=cands[Math.random()*cands.length|0],gid=S.gid,tid=t.id;
  jumpT=setTimeout(()=>{if(!S||S.gid!==gid||!topCard()||topCard().id!==tid)return;const c=p.hand.find(x=>canJump(i,x));if(c){if(p.hand.length===2)p.said=Math.random()>.1;jumpIn(i,c.id)}},700+Math.random()*900);
}
/* Atrapar: si alguien se queda con 1 carta sin gritar ¡Última!, los demás tienen unos segundos para atraparlo */
function catchLast(by:number){
  const k=S.catchable;if(!k||Date.now()>k.until||by===k.who||!S.players[by]||S.players[by].out)return;
  const v=S.players[k.who];S.catchable=null;drawFor(k.who,2);
  log(`¡<b>${esc(S.players[by].name)}</b> atrapó a <b>${esc(v.name)}</b>! No gritó ¡Última! y roba 2.`);render();
}
function schedCatch(){
  clearTimeout(catchT);if(NET&&NET.role==='guest')return;
  const k=S.catchable;if(!k)return;const odds={facil:.35,normal:.7,dificil:.95}[R.bots]||.7;
  const bots=S.players.map((p,i)=>i).filter(i=>i!==k.who&&S.players[i].bot&&!S.players[i].out);
  if(!bots.length||Math.random()>odds)return;
  const by=bots[Math.random()*bots.length|0];
  catchT=setTimeout(()=>{if(S&&S.catchable&&S.catchable.who===k.who)catchLast(by)},1200+Math.random()*(R.bots==='dificil'?900:2000));
}

function play(id){
  const i=S.turn,p=cur(),k=p.hand.findIndex(c=>c.id===id);if(k<0)return;
  const c=p.hand[k];if(!canPlay(c))return;
  p.hand.splice(k,1);S.lastBy=i;
  S.chal=R.challenge&&isWild(c)&&c.v==='+4'&&S.pending===0?{by:i,could:p.hand.some(x=>x.c===S.color)}:null;
  let extra=[];
  if(R.multi&&/^\d$/.test(c.v))extra=p.hand.filter(x=>x.v===c.v);
  if(c.v==='dis')extra=p.hand.filter(x=>x.c===c.c);
  p.hand=p.hand.filter(x=>!extra.includes(x));
  S.pile.push(...extra,c);
  if(R.infinite&&S.pile.length>40)S.pile.splice(0,S.pile.length-40);
  log(`<b>${esc(p.name)}</b> tira ${label(c)}${extra.length?` y ${extra.length} carta${extra.length>1?'s':''} más`:''}.`);
  if(p.hand.length===1&&R.last){
    if(p.said)log(`<b>${esc(p.name)}</b> grita ¡Última!`);
    else if(R.catchLast){S.catchable={who:i,until:Date.now()+4000};schedCatch()}
    else{drawFor(i,2);log(`<b>${esc(p.name)}</b> no gritó ¡Última! y roba 2.`)}
  }
  p.said=false;
  if(p.out){advance(1);return}
  if(p.hand.length===0&&R.numEnd&&!/^\d$/.test(c.v)){drawFor(i,2);log(`<b>${esc(p.name)}</b> no puede terminar con una especial y roba 2.`);if(p.out){advance(1);return}}
  if(p.hand.length===0){S.winner=i;endRound();render();return}
  if(c.v==='copy'){
    S.wait=c;
    if(p.bot){const b=botCopy(p);applyCopy(b.v,b.c)}else{S.phase='copy';COPYC=S.color;render()}
    return;
  }
  if(isWild(c)){
    if(p.bot){S.color=botColor(p);log(`Color elegido: ${CN[S.color]}.`);after(c)}
    else{S.phase='color';S.wait=c;render()}
  }else{S.color=c.c;after(c)}
}
function after(c){
  const v=c.v;
  if(dv(c)){S.pending+=dv(c);S.pendMin=dv(c);log(`¡Castigo acumulado: +${S.pending}!`);advance(1)}
  else if(v==='shield'){if(S.pending)log(`Escudo: se anula el castigo de +${S.pending}.`);S.pending=0;S.pendMin=0;advance(1)}
  else if(v==='all'){log(`<b>${esc(cur().name)}</b> salta a todos y vuelve a jugar.`);advance(0)}
  else if(v==='gift'){const me=S.turn;S.players.forEach((q,j)=>{if(j!==me&&!q.out)drawFor(j,2)});log('Lluvia: todos los demás roban 2.');advance(1)}
  else if(v==='skip'){log(`Pierde el turno <b>${esc(S.players[nextAlive(S.turn)].name)}</b>.`);advance(2)}
  else if(v==='rev'){S.dir*=-1;alive().length===2?advance(2):advance(1)}
  else if(((v==='7'&&R.r7)||v==='trade')&&alive().length>1){
    if(cur().bot){const o=alive().filter(p=>p!==cur()).sort((a,b)=>a.hand.length-b.hand.length)[0];swap(S.players.indexOf(o))}
    else{S.phase='swap';render()}
  }
  else if(v==='0'&&R.r0){rotate();advance(1)}
  else if(v==='spy'&&alive().length>1){
    if(cur().bot){const o=alive().filter(q=>q!==cur()).sort((a,b)=>a.hand.length-b.hand.length)[0];S.peek={by:S.turn,target:S.players.indexOf(o)};S.phase='peek';log(`<b>${esc(cur().name)}</b> muestra a todos las cartas de <b>${esc(o.name)}</b>.`);render();sched(()=>{if(S.phase==='peek'){S.peek=null;S.phase='play';advance(1)}},4500)}
    else{S.phase='spy';render()}
  }
  else if(v==='rr')roulette();
  else advance(1);
}
const COPY_OPTS=['0','1','2','3','4','5','6','7','8','9','skip','rev','+2','+4','+6','+10','all','dis','trade','gift','shield','rr','spy','w'];
const WILDV=new Set(['w','+4','+6','+10','trade','gift','shield','rr']);
let COPYC='r';
function copyOpts(){return COPY_OPTS.filter(v=>S.pending>0?(v==='shield'||(R.stack&&dv({v})>=S.pendMin)):true)}
function applyCopy(v,col){
  const c=S.wait;if(!c||!copyOpts().includes(v)||!COL.includes(col))return;
  const i=S.turn,p=cur();
  c.v=v;c.c=WILDV.has(v)?null:col;c.copy=true;S.wait=null;S.phase='play';S.color=col;
  log(`La Copia de <b>${esc(p.name)}</b> se vuelve ${label(c)}${c.c?'':' ('+CN[col]+')'}.`);
  let extra=[];
  if(v==='dis')extra=p.hand.filter(x=>x.c===col);
  else if(R.multi&&/^\d$/.test(v))extra=p.hand.filter(x=>x.v===v);
  if(extra.length){p.hand=p.hand.filter(x=>!extra.includes(x));S.pile.splice(S.pile.length-1,0,...extra);log(`<b>${esc(p.name)}</b> tira ${extra.length} carta${extra.length>1?'s':''} más.`)}
  if(p.hand.length===0){S.winner=i;endRound();render();return}
  after(c);
}
function botCopy(p){
  const col=botColor(p),opts=copyOpts(),nx=S.players[nextAlive(S.turn)],hard=R.bots==='dificil';
  let v;
  if(S.pending>0)v=opts.filter(x=>x!=='shield').sort((a,b)=>dv({v:a})-dv({v:b}))[0]||'shield';
  else if(nx.hand.length<=(hard?4:2))v=opts.includes('+4')?'+4':'skip';
  else v=hard&&opts.includes('trade')&&alive().some(q=>q!==p&&q.hand.length<p.hand.length-3)?'trade':'w';
  return {v,c:col};
}
function swap(j){
  const p=cur(),o=S.players[j];[p.hand,o.hand]=[o.hand,p.hand];p.said=o.said=false;
  log(`<b>${esc(p.name)}</b> cambia su mano con <b>${esc(o.name)}</b>.`);advance(1);
}
function rotate(){
  const idx=S.players.map((p,i)=>i).filter(i=>!S.players[i].out),m=idx.length,hands=idx.map(i=>S.players[i].hand);
  idx.forEach((pi,k)=>{S.players[idx[(k+S.dir+m)%m]].hand=hands[k];S.players[pi].said=false});
  log('Regla del 0: todos pasan su mano.');
}
function roulette(){
  if(R.rrMode==='gun'){
    S.rr={mode:'gun',shooter:nextAlive(S.turn),bullet:Math.random()*6|0,ch:0,msg:'',done:false};
    S.phase='roulette';render();if(S.players[S.rr.shooter].bot)sched(pull,1100);
  }else{
    const v=nextAlive(S.turn),got=[];let guard=0;
    while(guard++<300){
      const c=takeCard();if(!c)break;got.push(c);if(c.c===S.color)break;
    }
    S.players[v].hand.push(...got);drawFor(v,0);
    log(`Ruleta de color: <b>${esc(S.players[v].name)}</b> voltea ${got.length} cartas y pierde el turno.`);
    S.rr={mode:'color',victim:v,cards:got};S.phase='roulette';render();sched(endRR,2600);
  }
}
function pull(){
  const r=S.rr;if(!r||r.mode!=='gun'||r.done)return;
  const p=S.players[r.shooter];
  if(r.ch===r.bullet){
    r.done=true;r.msg=`¡BANG! ${esc(p.name)} roba ${R.rrN}.`;drawFor(r.shooter,R.rrN);
    log(`Ruleta rusa: <b>${esc(p.name)}</b> recibe la bala y roba ${R.rrN}.`);render();sched(endRR,1900);
  }else{
    r.ch++;r.msg=`Clic. ${esc(p.name)} se salva.`;r.shooter=nextAlive(r.shooter);r.spin=true;render();r.spin=false;
    if(S.players[r.shooter].bot)sched(pull,1100);
  }
}
function endRR(){
  const r=S.rr;if(!r)return;clearTimeout(timer);S.rr=null;S.phase='play';
  if(S.winner!=null){begin();return}
  if(r.mode==='color'&&!S.players[r.victim].out)advance(2);else advance(1);
}
function doDraw(){
  const i=S.turn,p=cur();
  S.chal=null;
  if(S.pending>0){
    const n=S.pending;S.pending=0;S.pendMin=0;drawFor(i,n);
    log(`<b>${esc(p.name)}</b> se come ${n} cartas.`);advance(1);return;
  }
  if(S.drew)return;
  let g=0;
  if(R.drawUntil){do{if(!drawFor(i,1))break;g++}while(!p.out&&!canPlay(p.hand[p.hand.length-1])&&g<10)}
  else g=drawFor(i,1);
  S.drew=true;
  log(`<b>${esc(p.name)}</b> roba ${g} carta${g===1?'':'s'}.`);
  if(p.out){advance(1);return}
  if(R.forcePlay){const l=p.hand[p.hand.length-1];if(l&&canPlay(l)){log(`<b>${esc(p.name)}</b> tira lo que robó.`);if(p.bot&&p.hand.length===2)p.said=Math.random()>.15;play(l.id);return}}
  if(!p.hand.some(canPlay)){S.phase='wait';log(`<b>${esc(p.name)}</b> no puede jugar y pasa.`);render();sched(()=>advance(1),1000);return}
  render();
  if(p.bot)sched(botMove,800);
}
function challenge(){
  const ch=S.chal;if(!ch||S.pending!==4)return;
  const me=S.turn,by=+ch.by;S.chal=null;
  if(ch.could){S.pending=0;S.pendMin=0;drawFor(by,4);log(`¡Desafío ganado! <b>${esc(S.players[by].name)}</b> tenía el color y roba 4.`);
    if(S.winner!=null){begin();return}render();if(cur().bot)sched(botMove,800)}
  else{S.pending=0;S.pendMin=0;drawFor(me,6);log(`Desafío perdido: <b>${esc(cur().name)}</b> roba 6.`);advance(1)}
}
function botColor(p){
  const n={r:0,y:0,g:0,b:0};p.hand.forEach(c=>c.c&&n[c.c]++);
  return COL.slice().sort((a,b)=>n[b]-n[a]||Math.random()-.5)[0];
}
function botMove(){
  if(S.phase!=='play'||!cur().bot)return;
  const p=cur();
  if(R.challenge&&S.chal&&S.pending===4&&+S.chal.by!==S.turn&&Math.random()<.3){challenge();return}
  const ok=p.hand.filter(canPlay);
  if(!ok.length){if(S.drew)advance(1);else doDraw();return}
  const nx=S.players[nextAlive(S.turn)];
  const lvl=R.bots,lead=Math.min(...alive().filter(q=>q!==p).map(q=>q.hand.length));
  const score=lvl==='facil'?()=>Math.random():c=>(isWild(c)?(lvl==='dificil'?-9:-5):0)+(c.c===S.color?2:0)+((dv(c)||c.v==='skip')&&nx.hand.length<=3?8:0)+(dv(c)===99?-3:0)+(c.v==='7'&&R.r7?1:0)
    +(lvl==='dificil'?((dv(c)||c.v==='skip')&&lead<=2?6:0)+(c.c&&p.hand.filter(x=>x.c===c.c).length>2?2:0)+(/^\d$/.test(c.v)?+c.v/9:0):0)+Math.random()*(lvl==='dificil'?.5:1);
  const c=ok.sort((a,b)=>score(b)-score(a))[0];
  if(p.hand.length===2)p.said=Math.random()>(lvl==='facil'?.4:lvl==='dificil'?.02:.15);
  play(c.id);
}

