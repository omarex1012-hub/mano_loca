// Compila src/*.ts con TypeScript y arma un solo index.html (lo que sirve GitHub Pages y el artifact de Claude).
import {execSync} from 'node:child_process';
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
const tsc=process.env.TSC||'npx tsc';
execSync(`${tsc} -p tsconfig.json`,{stdio:'inherit'});
execSync(`${tsc} -p tsconfig.gamepad.json`,{stdio:"inherit"});
const game=readFileSync('build/game.js','utf8').replace(/<\/script/gi,'<\\/script');
const pad=readFileSync('build/gamepad.js','utf8').replace(/<\/script/gi,'<\\/script');
const css=readFileSync('src/styles.css','utf8');
const html=readFileSync('src/index.html','utf8')
  .replace('<!--STYLE-->',()=>`<style>\n${css}</style>`)
  .replace('<!--SCRIPT-->',()=>`<script>\n/* Generado desde src/*.ts con build.mjs. No editar a mano. */\n(()=>{\n${game}\n})();\n</script>\n<script>\n${pad}\n</script>`);
mkdirSync('build',{recursive:true});
writeFileSync('clasico/index.html',html);
console.log('clasico/index.html',html.length,'bytes');
