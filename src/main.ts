function shake(){const r=$('ring');if(!r)return;r.classList.remove('shake');void r.offsetWidth;r.classList.add('shake')}
function resume(){
  if(!S){newGame(false);return}
  render();
  if(S.phase==='play'&&cur().bot)sched(botMove,900);
  else if(S.phase==='wait')sched(()=>advance(1),800);
  else if(S.phase==='roulette'&&S.rr){if(S.rr.mode==='color'||S.rr.done)sched(endRR,1500);else if(S.players[S.rr.shooter].bot)sched(pull,1100)}
}
setInterval(tick,250);
function start(d){
  if(d&&d.S&&d.S.players){S=d.S;R=Object.assign(R,d.R||{});uid=Math.max(0,...S.deck.concat(S.pile,...S.players.map(p=>p.hand)).map(c=>c.id))}
  resume();
}
window.claude?.hot?.snapshot?.(()=>({S,R}));
window.claude?.hot?.ready?window.claude.hot.ready(start):start(window.claude?.hot?.data??{});
syncBtns();
netBoot();
window.__ml={get S(){return S},play,doDraw,advance,botMove,pull,endRR,canPlay,cur};

