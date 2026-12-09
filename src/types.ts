/* Tipos compartidos del juego. Los archivos de src/ son scripts que comparten un mismo ámbito
   (tsc --outFile) y el build los envuelve en una función para no ensuciar window. */
type Color='r'|'y'|'g'|'b';
interface Card{id:number;c:Color|null;v:string;copy?:boolean}
interface Player{name:string;bot:boolean;peer:string|null;cid?:string;hand:Card[];out:boolean;said:boolean;wins:number;pts:number;lost?:boolean}
type Phase='play'|'cover'|'color'|'swap'|'roulette'|'wait'|'over'|'spy'|'peek'|'copy';
interface Roulette{mode:'gun'|'color';shooter?:number;bullet?:number;ch?:number;msg?:string;done?:boolean;spin?:boolean;victim?:number;cards?:Card[]}
interface GameState{
  gid:number;players:Player[];deck:Card[];pile:Card[];color:Color;dir:1|-1;turn:number;
  pending:number;pendMin:number;drew:boolean;phase:Phase;winner:number|null;wait:Card|null;rr:Roulette|null;log:string[];
  chal:{by:number;could:boolean}|null;peek:{by:number;target:number;cards?:Card[]|null}|null;
  catchable:{who:number;until:number}|null;lastBy?:number;
  gain:number;matchOver:boolean;tpl:Card[]|null;bag?:{c:Color|null;v:string}[]|null;deadline:number;
}
interface Rules{
  mode:'normal'|'rr';bots:'facil'|'normal'|'dificil';start:number;infinite:boolean;rarity:'rara'|'normal'|'mucha';colorSp:boolean;
  cards:Record<string,boolean>;stack:boolean;dodge:boolean;multi:boolean;r0:boolean;r7:boolean;drawUntil:boolean;cover:boolean;last:boolean;
  timerS:number;mercyMax:number;rrMode:'gun'|'color';rrN:number;challenge:boolean;numEnd:boolean;forcePlay:boolean;points:number;
  jumpIn:boolean;catchLast:boolean;timer?:boolean;mercy?:boolean;plus2?:boolean;v4?:boolean;v5?:boolean;
}
interface Seat{name:string;bot:boolean;peer?:string|null;cid?:string;lost?:boolean;host?:boolean;rtt?:number|null}
interface Action{a:string;id:number;c?:string;j:number;v?:string}
declare const Peer:any;
interface Window{claude?:any;ML_PEER_OPTS?:any;__ml?:any;__net?:any;__anim?:any;UnoGamepad?:any;webkitAudioContext?:any}
/* El juego arma la interfaz con plantillas y consulta el DOM por selectores conocidos: estas firmas
   devuelven elementos HTML (no Element genérico) para no llenar el código de conversiones. */
interface ParentNode{querySelector(selectors:string):HTMLInputElement|null;querySelectorAll(selectors:string):NodeListOf<HTMLInputElement>}
interface Document{querySelector(selectors:string):HTMLInputElement|null;querySelectorAll(selectors:string):NodeListOf<HTMLInputElement>}
interface EventTarget{closest?(selectors:string):HTMLInputElement|null;tagName?:string}
interface Element{closest(selectors:string):HTMLInputElement|null}
type Fx=Record<string,(...a:any[])=>void>;
