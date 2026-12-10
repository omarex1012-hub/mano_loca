/* Pequeño reconciliador del DOM: reutiliza los elementos que ya existen (por clave) en vez de
   volver a crearlos en cada render. Así una carta que ya está en tu mano es el mismo elemento
   de principio a fin: se mueve y cambia de estado, pero no desaparece y reaparece. */
interface Keyed{key:string;html:string}
function setHTML(el:HTMLElement,html:string):boolean{
  if(!el||el.dataset.h===html)return false;
  el.innerHTML=html;el.dataset.h=html;return true;
}
function syncAttrs(dst:HTMLElement,src:HTMLElement){
  for(const a of Array.from(dst.attributes))if(a.name!=='data-k'&&a.name!=='data-h'&&!src.hasAttribute(a.name))dst.removeAttribute(a.name);
  for(const a of Array.from(src.attributes))if(dst.getAttribute(a.name)!==a.value)dst.setAttribute(a.name,a.value);
}
function patchKeyed(box:HTMLElement,items:Keyed[]){
  const old=new Map<string,HTMLElement>(),tmp=document.createElement('div');
  for(const el of Array.from(box.children) as HTMLElement[]){const k=el.dataset.k;if(k!=null&&!old.has(k))old.set(k,el);else el.remove()}
  items.forEach((it,i)=>{
    let el=old.get(it.key);
    if(el){
      old.delete(it.key);
      if(el.dataset.h!==it.html){tmp.innerHTML=it.html;const n=tmp.firstElementChild as HTMLElement;if(n){if(n.innerHTML!==el.innerHTML)el.innerHTML=n.innerHTML;syncAttrs(el,n)}}
    }else{tmp.innerHTML=it.html;el=tmp.firstElementChild as HTMLElement;if(!el)return}
    el.dataset.k=it.key;el.dataset.h=it.html;
    if(box.children[i]!==el)box.insertBefore(el,box.children[i]||null);
  });
  old.forEach(el=>el.remove());
}
/* Ventanas (color, ruleta, menú...) que entran y salen con transición en vez de aparecer de golpe. */
function showOverlay(h:string,k:string){
  const ov=$('ov');if(ov.dataset.h===h)return;
  // primero se ve la carta caer en la mesa; después se abre su ventana (ruleta, color, espía...)
  const wait=OV_HOLD-Date.now();
  if(h&&!ov.dataset.h&&wait>0){clearTimeout(OV_T);OV_T=setTimeout(()=>renderOv(),wait) as any;return}
  const was=ov.dataset.h||'',calm=ANIM.reduce;ov.dataset.h=h;
  if(!h){
    if(!was||calm){ov.className='';ov.innerHTML='';return}
    const box=ov.querySelector('.box');
    if(box)box.animate([{transform:'none',opacity:1},{transform:'translateY(12px) scale(.95)',opacity:0}],{duration:170,easing:'ease-in',fill:'forwards'});
    ov.animate([{opacity:1},{opacity:0}],{duration:190,easing:'ease-in'}).onfinish=()=>{if(!ov.dataset.h){ov.className='';ov.innerHTML=''}};
    return;
  }
  const same=ov.dataset.k===k,st=ov.scrollTop;
  ov.className='ov';ov.innerHTML=h;ov.dataset.k=k;if(same)ov.scrollTop=st;
  if(calm)return;
  const box=ov.querySelector('.box');
  if(!was){ov.animate([{opacity:0},{opacity:1}],{duration:200,easing:'ease-out'});if(box)box.animate([{transform:'translateY(22px) scale(.92)',opacity:0},{transform:'none',opacity:1}],{duration:320,easing:EASE.back})}
  else if(!same||was.slice(0,80)!==h.slice(0,80)){if(box)box.animate([{transform:'scale(.97)',opacity:.5},{transform:'none',opacity:1}],{duration:200,easing:EASE.out})}
}
