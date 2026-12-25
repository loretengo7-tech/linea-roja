// Arma las paginas de Pepper&Carrot (David Revoy, CC BY 4.0) con sus globos: node tools/historietas.js CARPETA ep01 ep02...
// CARPETA/pc/epNN = copia de github.com/Deevad/peppercarrot_epNN_translation ; LAVI y FOND = rutas a sus tipografias ; deja CARPETA/pcr/*.png
const {chromium}=require('playwright'),fs=require('fs'),path=require('path');
(async()=>{const S=process.argv[2],eps=process.argv.slice(3);const b=await chromium.launch();const p=await b.newPage({deviceScaleFactor:1});
await p.route('**',r=>r.request().url().startsWith('file:')||r.request().url().startsWith('data:')?r.continue():r.abort());
for(const e of eps){const d=`${S}/pc/${e}/es`;for(const f of fs.readdirSync(d).filter(x=>/P\d\d\.svg$/.test(x)).sort()){
 let s=fs.readFileSync(`${d}/${f}`,'utf8').replace(/<script[\s\S]*?<\/script>/g,'');const w=+/\bwidth="([\d.]+)/.exec(s)[1],h=+/\bheight="([\d.]+)/.exec(s)[1];
 const W=1100,H=Math.round(h*W/w);
 const html=`<html><head><style>${['Lavi'].map(n=>`@font-face{font-family:Lavi;src:url("file://${process.env.LAVI}")}@font-face{font-family:Fondamento;src:url("file://${process.env.FOND}")}`)}body{margin:0;background:#fff}svg{display:block;width:${W}px;height:${H}px}</style></head><body>${s.slice(s.indexOf('<svg'))}</body></html>`;
 const t=`${d}/_r.html`;fs.writeFileSync(t,html);await p.setViewportSize({width:W,height:H});await p.goto('file://'+t);
 await p.evaluate(([w,h])=>{const sv=document.querySelector('svg');if(!sv.getAttribute('viewBox'))sv.setAttribute('viewBox',`0 0 ${w} ${h}`);
  const NS='http://www.w3.org/2000/svg';
  for(const fr of [...document.querySelectorAll('flowroot,flowRoot')]){const R=fr.querySelector('rect');if(!R)continue;const g=a=>parseFloat(R.getAttribute(a)||0);
   const fo=document.createElementNS(NS,'foreignObject');const x=g('x'),y=g('y'),ww=g('width');fo.setAttribute('x',x);fo.setAttribute('y',y);fo.setAttribute('width',ww);fo.setAttribute('height',Math.max(g('height'),4000));fo.style.overflow='visible';if(fr.getAttribute('transform'))fo.setAttribute('transform',fr.getAttribute('transform'));
   const con=(st)=>{let c=st||'';const m=/(?:^|;)\s*fill:([^;]+)/.exec(c);if(m)c+=`;color:${m[1]}`;const st2=/(?:^|;)\s*stroke:([^;]+)/.exec(c),sw=/stroke-width:([^;]+)/.exec(c);if(st2&&st2[1].trim()!='none')c+=`;-webkit-text-stroke:${sw?sw[1]:'1px'} ${st2[1]};paint-order:stroke`;c=c.replace(/line-height:\s*([\d.]+)%/g,(m,a)=>'line-height:'+a/100);return c.replace(/text-anchor:[^;]+/,'')};
   const mk=(n,tag)=>{const o=document.createElement(tag);o.setAttribute('style',con(n.getAttribute&&n.getAttribute('style')));if(tag=='div'){o.style.display='block';o.style.margin='0';o.style.minHeight='1em'}for(const k of n.childNodes){if(k.nodeType==3)o.appendChild(document.createTextNode(k.data));else if(/flowspan/i.test(k.tagName))o.appendChild(mk(k,'span'))}return o};
   const box=document.createElement('div');box.setAttribute('style',con(fr.getAttribute('style')));for(const k of fr.children)if(/flowpara/i.test(k.tagName))box.appendChild(mk(k,'div'));
   fo.appendChild(box);fr.parentNode.replaceChild(fo,fr)}},[w,h]);
 await p.waitForFunction(()=>document.fonts.status=='loaded');await p.waitForTimeout(250);const o=`${S}/pcr/${e}_${/P(\d\d)\.svg/.exec(f)[1]}.png`;await p.screenshot({path:o});console.log(o,W,H)}}
await b.close()})();
