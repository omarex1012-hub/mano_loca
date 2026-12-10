function shake(){const r=$('ring');if(!r)return;r.classList.remove('shake');void r.offsetWidth;r.classList.add('shake')}
function resume(){
  if(!S){newGame(false);return}
  render();
  if(S.phase==='play'&&cur().bot)sched(botMove,900);
  else if(S.phase==='wait')sched(()=>advance(1),800);
  else if(S.phase==='roulette'&&S.rr){if(S.rr.mode==='color'||S.rr.done)sched(endRR,1500);else if(S.players[S.rr.shooter].bot)sched(pull,1100)}
}
setInterval(tick,250);
function resumePeek(){if(S&&S.phase==='peek'&&S.peek&&S.players[S.peek.by]&&S.players[S.peek.by].bot)sched(()=>{if(S.phase==='peek'){S.peek=null;S.phase='play';advance(1)}},1500)}
/* Vigilante: si un bot debía moverse y nada cambió en 6 s (un temporizador perdido), se retoma la partida. */
let WD_SIG='',WD_T=Date.now();
function watchdog(){
  if(!S||S.phase==='over'||(NET&&NET.role==='guest'))return;
  const r=S.rr,sig=[S.gid,S.phase,S.turn,S.pile.length,S.players.map(p=>p.hand.length).join('.'),r?r.ch+'|'+r.done+'|'+r.shooter:'',S.peek?1:0].join(',');
  if(sig!==WD_SIG){WD_SIG=sig;WD_T=Date.now();return}
  if(Date.now()-WD_T<6000)return;
  const pk=S.phase==='peek'&&S.peek&&S.players[S.peek.by]&&S.players[S.peek.by].bot;
  const auto=(S.phase==='play'&&cur().bot)||S.phase==='wait'||(S.phase==='roulette'&&r&&(r.mode==='color'||r.done||S.players[r.shooter].bot))||pk;
  if(!auto)return;
  WD_T=Date.now();console.warn('[ml] watchdog: retomando',sig);if(pk)resumePeek();else resume();
}
setInterval(watchdog,1000);

function start(d){
  if(d&&d.S&&d.S.players){S=d.S;R=Object.assign(R,d.R||{});uid=Math.max(0,...S.deck.concat(S.pile,...S.players.map(p=>p.hand)).map(c=>c.id))}
  resume();
}
window.claude?.hot?.snapshot?.(()=>({S,R}));
window.claude?.hot?.ready?window.claude.hot.ready(start):start(window.claude?.hot?.data??{});
syncBtns();
netBoot();
window.__ml={get S(){return S},play,doDraw,advance,botMove,pull,endRR,canPlay,cur};

