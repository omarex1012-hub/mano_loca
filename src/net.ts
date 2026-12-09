/* ---------- en línea (PeerJS / WebRTC, el anfitrión corre el motor) ---------- */
const NET_PREFIX='manoloca-sala-';
const NET_ICE:{iceServers:RTCIceServer[]}={iceServers:[{urls:'stun:stun.l.google.com:19302'},{urls:'stun:stun.cloudflare.com:3478'}]};
let netLast=0,netQueued=false;
function netName(){return (ls.get('ml-name')||'').slice(0,16)}
function netCode(){const A='ABCDEFGHJKLMNPQRSTUVWXYZ23456789';let s='';for(let k=0;k<5;k++)s+=A[Math.random()*A.length|0];return s}
function netLink(){return location.protocol.startsWith('http')?location.origin+location.pathname+'?sala='+NET.code:''}
const NET_TURN_SECRET='openrelayprojectsecret',NET_TURN_HOST='staticauth.openrelay.metered.ca';
let NET_CID=null;try{NET_CID=localStorage.getItem('ml-cid')||Math.random().toString(36).slice(2,12);localStorage.setItem('ml-cid',NET_CID)}catch(e){NET_CID=Math.random().toString(36).slice(2,12)}
const NET_SS={get(k){try{return JSON.parse(sessionStorage.getItem(k))}catch(e){return null}},set(k,v){try{v==null?sessionStorage.removeItem(k):sessionStorage.setItem(k,JSON.stringify(v))}catch(e){}}};
/* servidores TURN de respaldo para cuando la conexión directa no pasa (datos móviles, redes cerradas) */
async function netIce(){
  const ice={iceServers:NET_ICE.iceServers.slice()};
  try{
    const user=Math.floor(Date.now()/1000+86400)+':manoloca',enc=new TextEncoder();
    const key=await crypto.subtle.importKey('raw',enc.encode(NET_TURN_SECRET),{name:'HMAC',hash:'SHA-1'},false,['sign']);
    const sig=new Uint8Array(await crypto.subtle.sign('HMAC',key,enc.encode(user)));
    const cred=btoa(String.fromCharCode(...sig));
    ice.iceServers.push({urls:['turn:'+NET_TURN_HOST+':80','turn:'+NET_TURN_HOST+':80?transport=tcp','turn:'+NET_TURN_HOST+':443','turns:'+NET_TURN_HOST+':443?transport=tcp'],username:user,credential:cred});
  }catch(e){}
  return ice;
}
async function netPeer(id?:string){
  if(typeof Peer==='undefined')throw new Error('nolib');
  const o=Object.assign({config:await netIce(),debug:0},window.ML_PEER_OPTS||{});
  if(window.ML_PEER_OPTS&&window.ML_PEER_OPTS.config)o.config=window.ML_PEER_OPTS.config;
  return id?new Peer(id,o):new Peer(o);
}
function netFail(msg){
  try{NET&&NET.peer&&NET.peer.destroy()}catch(e){}
  if(NET&&NET.role==='guest')NET_SS.set('ml-room',null);
  NET=null;ONL={open:true,view:'menu',err:msg};if(S)render();else renderOv();
}
function netErr(e){
  const t=e&&e.type;
  if(e&&e.message==='nolib')return 'No se pudo cargar la conexión en línea. Revisa tu internet o abre el juego desde su página web.';
  if(t==='peer-unavailable')return 'No existe una sala con ese código, o el anfitrión ya cerró.';
  if(t==='unavailable-id')return 'Ese código de sala ya está en uso. Intenta de nuevo.';
  if(t==='browser-incompatible'||t==='webrtc')return 'Este navegador o esta vista no permite jugar en línea. Abre el juego desde su página web.';
  return 'Se perdió la conexión ('+(t||'error')+'). Intenta de nuevo.';
}
async function netHost(name:string,restore?:any,tries=0){
  const code=restore?restore.code:netCode();let peer;
  ONL={open:true,view:'wait',msg:restore?'Recuperando tu sala '+code+'…':''};renderOv();
  try{peer=await netPeer(NET_PREFIX+code)}catch(e){netFail(netErr(e));return}
  clearTimeout(timer);
  NET={role:'host',code,peer,conns:new Map(),seats:restore?restore.seats:[{name,bot:false,peer:'host',cid:NET_CID}],playing:!!(restore&&restore.playing),name};
  if(restore&&restore.S){S=restore.S;R=normalize(restore.R);S.players.forEach(p=>{if(p.peer&&p.peer!=='host'){p.bot=true;p.lost=true}});NET.seats.forEach(x=>{if(x.peer!=='host'&&!x.bot)x.bot=true,x.lost=true});uid=Math.max(uid,...S.deck.concat(S.pile,...S.players.map(p=>p.hand)).map(c=>+c.id||0))}
  peer.on('open',()=>{ONL.view='lobby';if(restore&&S&&NET.playing){ONL.open=false;render();resume()}else renderOv();netLobby();netSave()});
  peer.on('error',e=>{if(e.type==='peer-unavailable')return;
    if(e.type==='unavailable-id'&&restore&&tries<6){try{peer.destroy()}catch(_){}NET=null;setTimeout(()=>netHost(name,restore,tries+1),2500);return}
    if(!NET||!NET.ready)netFail(netErr(e));else console.warn(e)});
  peer.on('disconnected',()=>{try{peer.reconnect()}catch(e){}});
  peer.on('connection',conn=>{
    conn.on('open',()=>{NET.ready=true;netJoin(conn)});
    conn.seen=Date.now();
    conn.on('data',m=>{conn.seen=Date.now();netHostData(conn,m)});
    conn.on('close',()=>netLeave(conn.peer));
    conn.on('error',()=>netLeave(conn.peer));
  });
  NET.ready=false;peer.on('open',()=>{NET&&(NET.ready=true)});
  const me=NET;me.hb=setInterval(()=>{
    if(NET!==me){clearInterval(me.hb);return}
    for(const [id,c] of NET.conns){if(Date.now()-(c.seen||0)>9000){try{c.close()}catch(e){}netLeave(id)}else if(c.open)try{c.send({t:'ping',ts:Date.now()})}catch(e){}}
    if(++me.beat%3===0)netLobby();
  },2000);me.beat=0;
}
function netUnique(name:string,id?:string){
  let n=String(name||'').trim().slice(0,16)||'Amigo',k=2;const base=n;
  const taken=x=>NET.seats.some(s=>s.name===x&&s.peer!==id)||(S&&NET.playing&&S.players.some(p=>p.name===x&&p.peer!==id&&!p.lost));
  while(taken(n))n=base.slice(0,13)+' '+(k++);
  return n;
}
function netJoin(conn){
  const id=conn.peer,md=conn.metadata||{},want=String(md.name||'').trim().slice(0,16),cid=String(md.cid||'').slice(0,20);
  NET.conns.set(id,conn);conn.seen=Date.now();
  // ¿vuelve alguien que se había caído? (mismo dispositivo o mismo nombre)
  const seat=NET.seats.find(x=>x.peer!=='host'&&((cid&&x.cid===cid)||(x.name===want&&x.peer&&!NET.conns.has(x.peer))));
  const old=seat&&seat.peer;
  const back=NET.playing&&S?S.players.find(p=>p.peer!=='host'&&((old&&p.peer===old)||(cid&&p.cid===cid)||(p.lost&&p.name===want))):null;
  if(seat||back){
    if(old&&old!==id&&NET.conns.has(old)){const oc=NET.conns.get(old);NET.conns.delete(old);try{oc.close()}catch(e){}}
    if(seat){seat.peer=id;seat.bot=false;seat.lost=false;seat.cid=cid||seat.cid}
    if(back){const was=back.bot;back.peer=id;back.bot=false;back.lost=false;back.cid=cid||back.cid;if(was){log(`<b>${esc(back.name)}</b> volvió a la partida.`);clearTimeout(timer);resume()}}
  }else if(NET.seats.length<8){
    NET.seats.push({name:netUnique(want,id),bot:false,peer:id,cid});
  }else{conn.send({t:'full'});setTimeout(()=>conn.close(),300);return}
  netLobby();
  if(NET.playing&&S)render();
  netSave();
}
function netLeave(id){
  if(!NET||NET.role!=='host'||!NET.conns.has(id))return;
  NET.conns.delete(id);
  const i=NET.seats.findIndex(s=>s.peer===id);
  if(NET.playing&&S){
    const p=S.players.find(q=>q.peer===id);
    if(p&&!p.out&&!p.bot){p.bot=true;p.lost=true;log(`<b>${esc(p.name)}</b> se desconectó. Lo juega un bot hasta que vuelva.`);netBotTakeover()}
    if(i>=0){NET.seats[i].bot=true}
  }else if(i>=0)NET.seats.splice(i,1);
  netLobby();if(S)render();
}
function netBotTakeover(){
  const p=cur();if(!p.bot)return;
  if(S.phase==='color'){S.color=botColor(p);S.phase='play';const c=S.wait;S.wait=null;log(`Color elegido: ${CN[S.color]}.`);after(c)}
  else if(S.phase==='swap'){const o=alive().filter(q=>q!==p).sort((a,b)=>a.hand.length-b.hand.length)[0];S.phase='play';swap(S.players.indexOf(o))}
  else if(S.phase==='spy'||S.phase==='peek'){S.peek=null;S.phase='play';advance(1)}
  else if(S.phase==='copy'){const b=botCopy(p);applyCopy(b.v,b.c)}
  else resume();
}
function netRename(id,v){
  const seat=NET.seats.find(x=>x.peer===id);if(!seat)return;
  const n=netUnique(v,id),p=S&&NET.playing?S.players.find(q=>q.peer===id):null;
  if(p&&S.players.some(q=>q!==p&&q.name===n))return;
  if(p){log(`<b>${esc(p.name)}</b> ahora se llama <b>${esc(n)}</b>.`);p.name=n}
  seat.name=n;netLobby();if(S&&NET.playing)render();
}
function netHostData(conn,m){
  if(!m||typeof m!=='object'||!S)return;
  if(m.t==='pong'&&+m.ts){conn.rtt=Math.max(0,Date.now()-+m.ts);return}
  if(m.t==='emote'){const who=S.players.findIndex(p=>p.peer===conn.peer);if(who>=0)emoteShow(who,+m.i,true);return}
  if(m.t==='name'&&typeof m.name==='string'){netRename(conn.peer,m.name.trim().slice(0,16));return}
  if(m.t==='act'&&m.d&&GAME_ACTS.has(m.d.a)){
    const who=S.players.findIndex(p=>p.peer===conn.peer&&!p.bot);if(who<0)return;
    const d={a:m.d.a,id:+m.d.id||0,c:String(m.d.c||''),j:+m.d.j||0,v:String(m.d.v||'').slice(0,6)};
    act(d,who);
  }
}
function netLobby(){
  if(!NET||NET.role!=='host')return;
  const seats=NET.seats.map(s=>{const c=s.peer&&NET.conns.get(s.peer);return {name:s.name,bot:!!s.bot,host:s.peer==='host',lost:!!s.lost,rtt:c&&c.rtt!=null?c.rtt:null}});
  for(const c of NET.conns.values())if(c.open)c.send({t:'lobby',seats,code:NET.code,playing:NET.playing});
  if(ONL&&ONL.open)renderOv();
}
function netView(id){
  const me=S.players.findIndex(p=>p.peer===id);
  const s=Object.assign({},S,{tpl:null,bag:null,deck:new Array(S.deck.length).fill(0)});
  s.players=S.players.map((p,i)=>Object.assign({},p,{peer:null,cid:null,hand:i===me?p.hand:new Array(p.hand.length).fill(0)}));
  s.peek=S.peek?{by:S.peek.by,target:S.peek.target,cards:S.peek.by===me&&me>=0?S.players[S.peek.target].hand:null}:null;
  s.rr=S.rr?Object.assign({},S.rr):null;if(s.rr&&s.rr.mode==='gun'&&!s.rr.done)s.rr.bullet=-1;
  s.chal=S.chal?{by:S.chal.by}:null;
  return {t:'state',S:s,R,me,at:Date.now()};
}
let netSaveT=0;
function netSave(){
  if(!NET||NET.role!=='host')return;
  clearTimeout(netSaveT);netSaveT=setTimeout(()=>{if(!NET||NET.role!=='host')return;NET_SS.set('ml-host',{code:NET.code,name:NET.name,seats:NET.seats.map(x=>Object.assign({},x)),playing:NET.playing,S:NET.playing?S:null,R,at:Date.now()})},400);
}
function netBcast(){
  if(!NET||NET.role!=='host'||!NET.playing||!S)return;
  netSave();
  for(const [id,c] of NET.conns)if(c.open){try{c.send(JSON.parse(JSON.stringify(netView(id))))}catch(e){}}
}
function netSend(m){if(NET&&NET.conn&&NET.conn.open)NET.conn.send(m)}
function netRetry(name,code,tries,why){
  const me=NET;try{me&&me.peer&&me.peer.destroy()}catch(e){}
  if(tries>=8){netFail(why);return}
  NET={role:'guest',code,me:null,seats:[],playing:false,retrying:true};
  ONL={open:true,view:'wait',msg:'Se cortó la conexión. Reconectando… (intento '+(tries+1)+' de 8)'};renderOv();
  setTimeout(()=>{if(NET&&NET.retrying&&NET.code===code)netGuest(name,code,tries+1)},Math.min(6000,1200+tries*700));
}
async function netGuest(name,code,tries=0){
  code=String(code||'').toUpperCase().replace(/[^A-Z0-9]/g,'').slice(0,5);
  if(code.length!==5){ONL.err='El código tiene 5 letras o números.';renderOv();return}
  if(!tries)ONL={open:true,view:'wait',msg:''};renderOv();
  let peer;try{peer=await netPeer()}catch(e){netFail(netErr(e));return}
  if(tries&&!(NET&&NET.retrying&&NET.code===code)){try{peer.destroy()}catch(e){}return}
  clearTimeout(timer);
  const keep=S&&NET&&NET.retrying;
  NET={role:'guest',code,peer,me:null,seats:[],playing:false,conn:null,name,got:false};
  if(!keep&&!tries)ONL={open:true,view:'wait',msg:''};
  NET_SS.set('ml-room',{code,name});
  peer.on('error',e=>{if(!NET||NET.peer!==peer)return;if(NET.joined||tries){netRetry(name,code,tries,netErr(e))}else netFail(netErr(e))});
  peer.on('open',()=>{
    const conn=peer.connect(NET_PREFIX+code,{reliable:true,metadata:{name,cid:NET_CID}});NET.conn=conn;
    const to=setTimeout(()=>{if(NET&&NET.peer===peer&&!NET.joined){tries?netRetry(name,code,tries,'No se pudo volver a la sala.'):netFail('No se pudo conectar con la sala. Revisa el código o pide al anfitrión que la vuelva a abrir.')}},15000);
    conn.on('open',()=>{NET.joined=true;clearTimeout(to);ONL.view='lobby';ONL.msg='';if(tries&&S)ONL.open=false;renderOv()});
    NET.seen=Date.now();
    conn.on('data',m=>{if(NET)NET.seen=Date.now();netGuestData(m)});
    const me=NET;me.hb=setInterval(()=>{
      if(NET!==me){clearInterval(me.hb);return}
      if(NET.joined&&Date.now()-NET.seen>10000){clearInterval(me.hb);netRetry(name,code,0,'Se perdió la conexión con el anfitrión.');return}
      netSend({t:'ping'});
    },2000);
    conn.on('close',()=>{if(NET&&NET.role==='guest'&&NET.conn===conn&&!NET.kicked){clearInterval(me.hb);netRetry(name,code,0,'Se cerró la sala o se cayó la conexión con el anfitrión.')}});
  });
}
function netGuestData(m){
  if(!m||typeof m!=='object'||!NET)return;
  if(m.t==='full'){NET.kicked=true;netFail('La sala está llena (8 jugadores).');return}
  if(m.t==='ping'){netSend({t:'pong',ts:+m.ts||0});return}
  if(m.t==='emote'){emoteShow(+m.p,+m.i,false);return}
  if(m.t==='lobby'){NET.seats=Array.isArray(m.seats)?m.seats.map(x=>({name:String(x.name||''),bot:!!x.bot,host:!!x.host,lost:!!x.lost,rtt:x.rtt==null?null:+x.rtt||0})):[];NET.playing=!!m.playing;if(ONL&&ONL.open)renderOv();return}
  if(m.t==='state'&&m.S&&Array.isArray(m.S.players)){
    const first=!NET.playing||!S||!NET.got;
    netClean(m.S);S=m.S;R=normalize(Object.assign({},R,m.R||{}));NET.me=typeof m.me==='number'&&m.me>=0?m.me:null;NET.playing=true;NET.got=true;
    const off=Date.now()-(+m.at||Date.now());if(S.deadline)S.deadline+=off;if(S.catchable)S.catchable.until+=off;
    if(first&&ONL)ONL.open=false;
    draft=null;render();
  }
}
const CARD_V=/^(\d|skip|rev|\+2|\+4|\+6|\+10|\+99|w|rr|all|dis|trade|gift|shield|spy|copy)$/;
function netClean(s){
  const card=c=>{if(!c||typeof c!=='object')return 0;c.c=COL.includes(c.c)?c.c:null;c.v=CARD_V.test(String(c.v))?String(c.v):'w';c.id=+c.id||0;c.copy=!!c.copy;return c};
  const txt=m=>String(m).replace(/<(?!\/?b>)[^>]*>/g,'');
  s.players.forEach(p=>{p.name=String(p.name||'');p.hand=Array.isArray(p.hand)?p.hand.map(card):[];p.wins=+p.wins||0});
  s.pile=Array.isArray(s.pile)?s.pile.map(card):[];s.deck=Array.isArray(s.deck)?s.deck:[];
  s.color=COL.includes(s.color)?s.color:'r';s.log=Array.isArray(s.log)?s.log.map(txt):[];
  s.pending=+s.pending||0;s.turn=+s.turn||0;s.dir=s.dir<0?-1:1;
  if(s.wait)s.wait=card(s.wait);
  s.gid=+s.gid||0;s.gain=+s.gain||0;s.matchOver=!!s.matchOver;s.players.forEach(p=>p.pts=+p.pts||0);
  s.chal=s.chal&&typeof s.chal==='object'?{by:+s.chal.by||0,could:false}:null;
  s.lastBy=+s.lastBy||0;
  s.catchable=s.catchable&&typeof s.catchable==='object'?{who:+s.catchable.who||0,until:+s.catchable.until||0}:null;
  s.peek=s.peek&&typeof s.peek==='object'?{by:+s.peek.by||0,target:+s.peek.target||0,cards:Array.isArray(s.peek.cards)?s.peek.cards.map(card):null}:null;
  if(!['play','cover','color','swap','roulette','wait','over','spy','peek','copy'].includes(s.phase))s.phase='wait';
  if(s.rr){s.rr.msg=txt(s.rr.msg||'');if(Array.isArray(s.rr.cards))s.rr.cards=s.rr.cards.map(card);s.rr.ch=+s.rr.ch||0;s.rr.bullet=+s.rr.bullet||0}
}
function netLeaveRoom(){
  try{NET&&NET.peer&&NET.peer.destroy()}catch(e){}
  NET_SS.set('ml-room',null);NET_SS.set('ml-host',null);
  const was=NET&&NET.role;NET=null;ONL={open:true,view:'menu',started:true,err:''};draft=null;
  if(was==='guest'||!S)newGame(false);else{S.players.forEach(p=>{if(p.peer&&p.peer!=='host')p.bot=true});render();resume()}
}
function onlineHTML(){
  const o=ONL;
  if(!NET){
    return `<div class="box" data-gp-modal><h2 class="win" style="font-size:clamp(48px,12vw,80px)">Mano <span style="color:var(--ink)">Loca</span></h2><p>Juega con tus amigos, cada quien desde su teléfono o computadora.</p>
    ${o.err?`<p class="err">${esc(o.err)}</p>`:''}
    <label for="netname" style="display:block;text-align:left;font-weight:800;margin-bottom:4px">Tu nombre</label>
    <div class="join" style="grid-template-columns:1fr"><input id="netname" maxlength="16" placeholder="Escribe tu nombre" value="${esc(o.name||netName())}"></div>
    <div class="row" style="margin-top:10px"><button class="btn hot" data-act="nethost" data-gp-item>Crear sala en línea</button></div>
    <p style="margin:18px 0 4px">¿Te pasaron un código? Entra a su partida:</p>
    <div class="join"><input id="netcode" maxlength="5" placeholder="Código" aria-label="Código de sala" autocomplete="off" value="${esc(o.code||'')}"><button class="btn hot" data-act="netjoin" data-gp-item>Entrar</button></div>
    <p style="margin:18px 0 6px">O juega en este dispositivo, pasándolo de mano en mano o contra bots:</p>
    <div class="row"><button class="btn" data-act="netlocal" data-gp-item>${o.started?'Seguir jugando aquí':'Jugar en este dispositivo'}</button></div>
    ${(()=>{const st=ls.get('ml-stats')||{};return st.played?`<p class="stats">En este dispositivo: ${+st.played||0} partida${st.played==1?'':'s'} jugada${st.played==1?'':'s'}, ${+st.won||0} ganada${st.won==1?'':'s'}.</p>`:''})()}</div>`;
  }
  if(o.view==='wait')return `<div class="box" data-gp-modal><h2>Conectando…</h2><p>${esc(o.msg||'Un momento.')}</p><div class="foot"><button class="btn" data-act="netquit" data-gp-action="cancel">Cancelar</button></div></div>`;
  const host=NET.role==='host',seats=NET.seats;
  const list=seats.map((s,i)=>`<div><span class="lamp lit" style="--l:${LIGHTS[i%8]}"></span><b>${esc(s.name)}</b><small>${s.host||s.peer==='host'?'anfitrión':s.lost?'desconectado, juega un bot':s.bot?'bot':'en línea'}${s.rtt!=null?` · <span class="ping">${s.rtt} ms</span>`:''}</small>${host&&s.peer!=='host'&&(s.bot||!NET.playing)?`<button class="btn" data-act="netrm" data-i="${i}">Quitar</button>`:''}</div>`).join('');
  const link=host?netLink():'';
  return `<div class="box" data-gp-modal><h2>Sala</h2><p>${host?'Comparte este código con tus amigos:':'Estás en la sala'}</p><div class="code">${esc(NET.code)}</div>
  ${link?`<p style="margin-bottom:8px;overflow-wrap:anywhere">o esta liga: <b>${esc(link)}</b></p><div class="row" style="margin-bottom:6px"><button class="btn" data-act="netcopy">${o.copied?'¡Copiada!':'Copiar liga'}</button></div>`:''}
  <div class="lob">${list}</div>
  <div class="join"><input id="netrename" maxlength="16" placeholder="Cambiar mi nombre" aria-label="Cambiar mi nombre" value="${esc(netName())}"><button class="btn" data-act="netrename">Cambiar nombre</button></div>
  ${host?`<div class="row"><button class="btn" data-act="netbot" ${seats.length>=8?'disabled':''}>Añadir bot</button><button class="btn" data-act="setup">Reglas</button><button class="btn hot" data-act="netstart" ${seats.length<2?'disabled':''}>${NET.playing?'Nueva partida':'Empezar'}</button></div>
  ${NET.playing?'<p style="margin-top:12px;font-size:14px">Quien entre a mitad de partida juega desde la siguiente.</p>':''}`
  :`<p>${NET.playing?'Hay una partida en curso; entras en la siguiente.':'Esperando a que el anfitrión empiece…'}</p>`}
  <div class="foot">${NET.playing?'<button class="btn" data-act="netclose">Volver a la mesa</button>':''}<button class="btn warn" data-act="netquit">Salir de la sala</button></div></div>`;
}
function netClick(a,b){
  const nm=()=>{const el=$('netname');const v=(el?el.value:'').trim().slice(0,16);if(v)ls.set('ml-name',v);return v};
  if(a==='online'){ONL=Object.assign(ONL||{},{open:true,view:NET?'lobby':'menu',err:'',started:true});renderOv()}
  else if(a==='netclose'){ONL.open=false;if(S)render();else renderOv()}
  else if(a==='netlocal'){nm();ONL.open=false;ONL.started=true;ONL.err='';if(S)render();else newGame(false)}
  else if(a==='netrename'&&NET){const v=(($('netrename')||{}).value||'').trim().slice(0,16);if(!v)return;ls.set('ml-name',v);
    if(NET.role==='guest')netSend({t:'name',name:v});else netRename('host',v)}
  else if(a==='nethost'){const n=nm();if(!n){ONL.err='Escribe tu nombre.';renderOv();return}NET_SS.set('ml-host',null);netHost(n)}
  else if(a==='netjoin'){const n=nm(),c=($('netcode')||{}).value;ONL.name=n;ONL.code=c;if(!n){ONL.err='Escribe tu nombre.';renderOv();return}netGuest(n,c)}
  else if(a==='netquit')netLeaveRoom();
  else if(a==='netbot'&&NET&&NET.role==='host'&&NET.seats.length<8){const names=['Coco','Pepe','Lulú','Toño','Mimi','Chato','Nena'];NET.seats.push({name:netUnique('Bot '+names[NET.seats.length%names.length]),bot:true,peer:null});netLobby();netSave()}
  else if(a==='netrm'&&NET&&NET.role==='host'){const s=NET.seats[+b.dataset.i];if(!s||s.peer==='host')return;NET.seats.splice(+b.dataset.i,1);if(s.peer){const c=NET.conns.get(s.peer);NET.conns.delete(s.peer);try{c.close()}catch(e){}}netLobby()}
  else if(a==='netstart'&&NET&&NET.role==='host'&&NET.seats.length>=2){NET.seats=NET.seats.filter(s=>(s.bot&&!s.lost)||s.peer==='host'||NET.conns.has(s.peer));NET.playing=true;ONL.open=false;draft=null;newGame(false);netLobby()}
  else if(a==='netcopy'){const l=netLink();const ok=()=>{ONL.copied=true;renderOv()};try{navigator.clipboard.writeText(l).then(ok,()=>{})}catch(e){}}
}
function netBoot(){
  const upd=()=>{const b=$('onl');if(b)b.textContent=NET?'Sala '+NET.code:'Inicio';
    document.querySelectorAll('header [data-act=setup],header [data-act=again]').forEach(x=>x.disabled=!!(NET&&NET.role==='guest'))};
  setInterval(upd,500);
  let code='';try{const m=/[?&]sala=([A-Za-z0-9]{5})/.exec(location.search);if(m)code=m[1].toUpperCase()}catch(e){}
  ONL={open:true,view:'menu',code,err:''};renderOv();
  const h=NET_SS.get('ml-host'),g=NET_SS.get('ml-room');
  if(h&&h.code&&Date.now()-(+h.at||0)<30*60e3){setTimeout(()=>netHost(h.name||netName()||'Anfitrión',h),300)}
  else if(g&&g.code&&g.name){ONL={open:true,view:'wait',msg:'Volviendo a la sala '+g.code+'…'};renderOv();setTimeout(()=>netGuest(g.name,g.code),300)}
}
window.__net={get NET(){return NET},get ONL(){return ONL}};

