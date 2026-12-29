// Direction D: soft light on a dark ground, on every page. One small canvas lies behind the page and the browser stretches it.
// It is not marked opaque and nothing is blended with it, so the page under and over it is always drawn in full. It is
// drawn at most 60 times a second, not at all while the tab is hidden, and once when the system asks for less motion.
const $=s=>document.querySelector(s),calm=matchMedia('(prefers-reduced-motion: reduce)').matches;
const FS=`precision highp float;uniform vec2 R,M;uniform float T,F;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void main(){vec2 u=gl_FragCoord.xy/R,q0=vec2(R.x/R.y,1.),p=(u-.5)*q0,m=(M-.5)*q0;float t=T*.045,d=length(p-m);
vec2 q=vec2(n(p*1.1+vec2(t,-t*.6)),n(p*1.1+vec2(-t*.5,t*.8)+7.3)),w=vec2(n(p*1.5+q*1.9+t),n(p*1.3-q*1.6-t*.7+3.1));
float a=(p.x*.9+p.y*1.5)*2.1+w.x*6.2+q.y*2.6+T*.07+.55*exp(-d*d*7.),y=pow(.5+.5*sin(a),3.2)*(.72+.28*sin(a*.37+1.));
vec3 s=.5+.5*cos(6.28318*((sin(a)*.5+.5)*1.15+p.x*.3-p.y*.12+t*1.4+vec3(0.,.333,.667)));s=mix(s,s*s*(3.-2.*s),.6);
float open=smoothstep(.36,.8,u.y)*(1.-.62*smoothstep(.84,.97,u.y)),room=mix(.17,mix(.2,.95,open),F);
vec3 c=vec3(.028)+s*smoothstep(.03,.3,y)*(.3+y*.55)*room;gl_FragColor=vec4(clamp(c+(h(gl_FragCoord.xy+fract(T))-.5)*.012,0.,1.),1.);}`;
let FL=null,F=1,Ft=1,mx=.7,my=.6,mX=.7,mY=.6,dn=0;
function field(){let bad=0;const cv=document.createElement('canvas');cv.className='field';cv.setAttribute('aria-hidden','true');const g=cv.getContext('webgl',{alpha:true,antialias:false,depth:false,stencil:false});if(!g)return;
 const pr=g.createProgram(),sh=(t,x)=>{const o=g.createShader(t);g.shaderSource(o,x);g.compileShader(o);if(!g.getShaderParameter(o,g.COMPILE_STATUS)){bad=1;console.error(g.getShaderInfoLog(o))}g.attachShader(pr,o)};sh(g.VERTEX_SHADER,'attribute vec2 a;void main(){gl_Position=vec4(a,0,1);}');sh(g.FRAGMENT_SHADER,FS);if(bad)return;g.bindAttribLocation(pr,0,'a');g.linkProgram(pr);g.useProgram(pr);
 g.bindBuffer(g.ARRAY_BUFFER,g.createBuffer());g.bufferData(g.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),g.STATIC_DRAW);g.enableVertexAttribArray(0);g.vertexAttribPointer(0,2,g.FLOAT,false,0,0);const [R,M,T,U]='RMTF'.split('').map(n=>g.getUniformLocation(pr,n));let lost=0;
 // The header shows the same light: a copy of the top of the picture lies under its buttons and hides the text that scrolls by.
 const hd=$('header'),top=document.createElement('canvas'),c=top.getContext('2d');let k=1,fade=null;top.className='roof';top.setAttribute('aria-hidden','true');
 const size=()=>{const w=Math.min(640,innerWidth),h=Math.round(w*(innerHeight+160)/innerWidth);if(cv.width!==w||cv.height!==h){cv.width=w;cv.height=h}g.viewport(0,0,w,h);k=w/innerWidth;const e=Math.round((hd.offsetHeight+14)*k);if(top.width!==w||top.height!==e||!fade){top.width=w;top.height=e;fade=c.createLinearGradient(0,e-14*k,0,e);fade.addColorStop(0,'rgba(0,0,0,0)');fade.addColorStop(1,'#000')}},paint=t=>{if(lost)return;g.uniform2f(R,cv.width,cv.height);g.uniform2f(M,mX,1-mY);g.uniform1f(T,calm?40:(performance.timeOrigin+(film?film:t)-rest)/1000%7200);g.uniform1f(U,F);g.drawArrays(g.TRIANGLES,0,3);c.globalCompositeOperation='copy';c.drawImage(cv,0,Math.round(80*k),top.width,top.height,0,0,top.width,top.height);c.globalCompositeOperation='destination-out';c.fillStyle=fade;c.fillRect(0,0,top.width,top.height)};
 cv.addEventListener('webglcontextlost',()=>{lost=1;cv.remove();top.remove();document.documentElement.classList.remove('lit')});size();addEventListener('resize',()=>{size();paint(performance.now())});document.body.append(cv);hd.prepend(top);document.documentElement.classList.add('lit');new ResizeObserver(()=>{size();paint(performance.now())}).observe(hd);FL={paint,g}}
// Everything below follows a damped copy of the scroll position: no thresholds, no timers.
const lin=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)},cl=x=>Math.min(1,Math.max(0,x)),ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*x*(x*(x*6-15)+10)};
let last=0,Y=0,wheelTo=null,wheelY=0,G=null;
function measure(){const top=e=>e.getBoundingClientRect().top+scrollY,s=$('.story');G=null;if(!s)return;const g=$('.gap'),e=$('.end');G={h:innerHeight,s:top(s),sh:s.offsetHeight-innerHeight,g:top(g),e:top(e),pass:[...document.querySelectorAll('.topicsD h2,.topicsD a,.keepD h2,.keepD p,.artD h2,.artD a')].map(e=>[e,top(e)]),t:top($('.topicsD')),k:top($('.keepD')),H:$('.hero0').offsetHeight,rgb:$('.hero0 .rgb'),intro:$('.intro'),bar:$('.bar i'),sc:[...document.querySelectorAll('.sc')].map(x=>({x,v:x.querySelectorAll('.val span')}))}}
// Examples run on their own clock. The scroll position only says which one is due, so no position is empty.
let cur=0,fill=0;const slideAt=i=>G.s+G.sh*(i+.5)/G.sc.length;
const put=(e,k,v)=>{const m=e._s||(e._s={});if(m[k]!==v){m[k]=v;e.style.setProperty(k,v)}};
function scene(dt=0){if(!G){Ft=0;return}const {h,sc}=G,N=sc.length,all=(Y-G.s)/G.sh*N,out=ss(.06,.8,Y/G.H),go=(v,to,sec)=>calm?to:v<to?Math.min(to,v+dt/sec):Math.max(to,v-dt/sec),due=Math.min(N-1,Math.max(0,Math.floor((scrollY-G.s)/G.sh*N))),shown=scrollY>G.s-h*.5;cur=J&&J.i!==undefined?J.i:due;
 put(G.intro,'opacity',(1-ss(.1,.55,Y/G.H)).toFixed(4));put(G.rgb,'opacity',(1-ss(.45,.95,Y/G.H)).toFixed(4));
 const other=i=>Math.max(...sc.map((c,j)=>j===i?0:c.o||0));
 sc.forEach((c,i)=>{const {x,v}=c,on=shown&&cur===i,room=calm||other(i)<.15;c.o=c.o||0;c.k=c.k||0;if(!on)c.o=go(c.o,0,.28);else if(room)c.o=go(c.o,1,.5);
  if(c.o<=0){c.k=0;put(x,'visibility','hidden');return}if(c.o>=1||c.k>0)c.k=go(c.k,1,1.7);const o=ss(0,1,c.o);put(x,'visibility','visible');put(x,'opacity',o.toFixed(4));put(x,'transform',`translate3d(0,${((1-o)*(on?26:-20)).toFixed(2)}px,0)`);
  const k=cl((c.k-.3)/.7),A=1-ss(0,.62,k),C=ss(.3,1,k);[[v[0],A,-1],[v[1],C,1]].forEach(([e,q,d])=>{put(e,'opacity',q.toFixed(4));put(e,'transform',`translate3d(0,${((1-q)*d*.16).toFixed(4)}em,0)`);})});
 fill+=((shown?(cur+1)/N:0)-fill)*(calm?1:1-Math.exp(-5*dt));put(G.bar,'transform',`translateX(${((fill-1)*100).toFixed(3)}%)`);
 for(const [e,top] of G.pass){const a=top-scrollY<78;if(a!==e._a){e._a=a;e.classList.toggle('gone',a)}}
 Ft=1-.55*ss(.2,1,Y/G.H)-.45*ss(N-.2,N+.4,all)+ss(G.g-h*.6,G.g,Y)-ss(G.g+h*.2,G.g+h*.8,Y)+ss(G.e-h*.4,G.e+h*.3,Y);
 if(!calm&&Y<G.H){const k=(1-dn)**3;put(G.rgb,'--x',(.007+k*.42+out*.13).toFixed(4)+'em');put(G.rgb,'--y',(.003+k*-.1-out*.03).toFixed(4)+'em')}}
// One line per row of tabs: it slides to the chosen tab while the spectrum runs through it.
const was=(()=>{try{return JSON.parse(sessionStorage.getItem('line'))||{}}catch(e){return{}}})();function glide(box,key,on,first){if(!box)return;let g=box.querySelector('.glide');if(!g){g=document.createElement('i');g.className='glide run';g.setAttribute('aria-hidden','true');box.append(g)}const put=p=>{g.style.width=p.w+'px';g.style.transform=`translate(${p.x}px,${p.y}px)`;g.style.opacity=p.o},n=on?{x:on.offsetLeft,y:on.offsetTop+on.offsetHeight-3,w:on.offsetWidth,o:1}:{...(was[key]||{x:0,y:0,w:0}),o:0};if(first){g.style.transition='none';put(was[key]||{...n,w:0});g.offsetWidth;g.style.transition=''}put(n);was[key]=n;try{sessionStorage.setItem('line',JSON.stringify({nav:was.nav}))}catch(e){}}
function glides(first){const n=$('header nav'),t=$('.topics');const on=n&&n.querySelector('.on');if(on&&first)n.scrollLeft=on.offsetLeft-60;glide(n,'nav',on,first);if(t)glide(t,document.body.dataset.p,t.querySelector('.on'),first)}
// While a film plays the light stands: the browser puts the film on a layer of its own, and a picture that changes under it
// flashed there. The clock of the light stands too, so it goes on from the same place.
let film=0,rest=0;for(const n of ['play','pause','ended','emptied'])document.addEventListener(n,()=>{const on=[...document.querySelectorAll('video')].some(v=>!v.paused&&!v.ended),t=performance.now();if(on&&!film)film=t;else if(!on&&film){rest+=t-film;film=0}},true);
let drawn=0,awake=1e4;const wake=()=>{awake=performance.now()+3500};addEventListener('scroll',wake,{passive:true});addEventListener('resize',wake);
function tick(t){requestAnimationFrame(tick);if(document.hidden){last=t;return}const dt=Math.min(.25,(t-last)/1000),ease=r=>calm?1:1-Math.exp(-r*dt);last=t;
 if(J){if(Math.abs(scrollY-J.y)>4)J=null;else{const u=cl((t-J.t)/J.ms);J.y=J.from+(J.to-J.from)*ss(0,1,u);scrollTo({top:J.y,behavior:'instant'});if(u>=1)J=null}}
 else if(wheelTo!==null){if(Math.abs(scrollY-wheelY)>3)wheelTo=null;else{const n=wheelY+(wheelTo-wheelY)*ease(7);wheelY=Math.abs(wheelTo-n)<.4?wheelTo:n;scrollTo({top:wheelY,behavior:'instant'});if(wheelY===wheelTo)wheelTo=null}}
 Y+=(scrollY-Y)*ease(9);if(Math.abs(scrollY-Y)<.05)Y=scrollY;dn=Math.min(1,dn+dt/2.4);if(!film){mX+=(mx-mX)*ease(2);mY+=(my-mY)*ease(2)}if(t<awake)scene(dt);
 F+=(Ft-F)*ease(3);if(FL&&!film&&t-drawn>15&&!(calm&&FL.done===Ft)){drawn=t;FL.paint(t);FL.done=Ft}}
// One notch of the wheel is one step: first screen, each example, the topics. Long blocks scroll freely, empty stretches are crossed at once.
let J=null,lock=0;function jump(to,ms,wait,i){wheelTo=null;const now=performance.now();wake();J={from:scrollY,y:scrollY,to:Math.round(to),t:now,ms,i};lock=now+wait}
function step(d,px){const h=G.h,N=G.sc.length,max=document.documentElement.scrollHeight-innerHeight,y=J?J.to:wheelTo===null?scrollY:wheelTo,T=G.t,gs=Math.max(T,G.g-h*.8),K=G.k,es=Math.max(K,G.e-h*.85),free=to=>{if(wheelTo===null||J)wheelY=scrollY;J=null;wheelTo=to},long=to=>jump(to,1000,620);if(performance.now()<lock)return;
 if(d>0){if(y<G.s-2)return jump(slideAt(0),1000,620,0);for(let i=0;i<N;i++)if(slideAt(i)>y+3)return jump(slideAt(i),420,260,i);if(y<T-3)return long(T);if(y<gs-3)return free(Math.min(gs,y+px));if(y<K-3)return long(K);if(y<es-3)return free(Math.min(es,y+px));if(y<max-3)long(max);return}
 if(y>es+3)return long(es);if(y>K+3)return free(Math.max(K,y-px));if(y>gs+3)return long(gs);if(y>T+3)return free(Math.max(T,y-px));if(y>slideAt(N-1)+3)return jump(slideAt(N-1),1000,620,N-1);for(let i=N-1;i>=0;i--)if(slideAt(i)<y-3)return jump(slideAt(i),420,260,i);if(y>3)long(0)}
function wheel(e){if($('dialog[open]'))return;const dy=e.deltaMode===1?e.deltaY*33:e.deltaY;if(calm||!G||e.ctrlKey||e.shiftKey||e.deltaMode>1||Math.abs(dy)<60||e.deltaX)return;e.preventDefault();step(Math.sign(dy),Math.abs(dy))}
function keys(e){if($('dialog[open]')||calm||!G||e.altKey||e.ctrlKey||e.metaKey||/INPUT|TEXTAREA/.test(e.target.tagName))return;const d={ArrowDown:1,PageDown:1,ArrowUp:-1,PageUp:-1}[e.key];if(!d)return;e.preventDefault();step(d,e.key[0]==='P'?G.h*.8:120)}
// The line moves at once, the old rows fade out, the new ones fade in. The page keeps its size.
let pick=0,topic='',q='';const box=()=>$('#list')||$('#alist');
function show(){const w=q.trim().toLowerCase().split(/\s+/).filter(Boolean);let n=0;box().querySelectorAll('[data-t]').forEach(r=>{if(r.dataset.s===undefined)r.dataset.s=(r.textContent+' '+(r.dataset.w||'')).toLowerCase();const on=(!topic||r.dataset.t===topic)&&w.every(x=>r.dataset.s.includes(x));r.hidden=!on;n+=on});box().classList.add('now');box().querySelectorAll('.w').forEach(x=>{x.hidden=!x.querySelector('[data-t]:not([hidden])');x.open=!x.hidden&&!!(topic||w.length)});setTimeout(()=>box().classList.remove('now'),60);const no=$('.none');if(no)no.hidden=n>0}
function choose(b,quick){const id=++pick;topic=b.dataset.k;b.parentNode.querySelectorAll('button').forEach(x=>{x.classList.toggle('on',x===b);x.setAttribute('aria-pressed',x===b)});glides();if(document.body.dataset.p==='changes')history.replaceState(history.state,'',topic?'#'+topic:location.pathname);if(calm||quick)return show();
 box().animate([{opacity:getComputedStyle(box()).opacity},{opacity:0}],{duration:170,easing:'ease-in',fill:'forwards'}).finished.then(()=>{if(id!==pick)return;show();box().getAnimations().forEach(x=>x.cancel());box().animate([{opacity:0},{opacity:1}],{duration:380,easing:'ease-out'})},()=>{})}
function tabs(e){const b=e.target.closest('.topics button');if(b&&!b.classList.contains('on'))choose(b)}
function mountD(p,again){if(!FL&&!$('.field')){field();requestAnimationFrame(tick);addEventListener('wheel',wheel,{passive:false});addEventListener('keydown',keys);addEventListener('resize',()=>{measure();glides()});document.addEventListener('click',tabs);document.fonts&&document.fonts.ready.then(()=>{measure();glides()});addEventListener('pointermove',e=>{mx=e.clientX/innerWidth;my=e.clientY/innerHeight},{passive:true})}
 dn=0;wheelTo=J=null;cur=fill=0;glides(!again);measure();Y=p==='home'?scrollY:0;requestAnimationFrame(()=>{measure();Y=scrollY;scene();F=Ft});
 if(!calm){const io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}}),{rootMargin:'0px 0px -6% 0px'});document.querySelectorAll('.topicsD a,.keepD p,.artD a').forEach(e=>{e.classList.add('rise');io.observe(e)})}}

const byHash=()=>{const b=document.querySelector(`.topics button[data-k="${CSS.escape(location.hash.slice(1))}"]`);if(b)choose(b,true)};
document.documentElement.classList.remove('nojs');
// one page, one address: /index.html is shown as /
if(/\/index\.html$/.test(location.pathname)&&location.protocol!=='file:')history.replaceState(history.state,'',location.pathname.slice(0,-10)+location.search+location.hash);
addEventListener('hashchange',()=>{if(box())byHash()});
// Everything that belongs to one page. It runs for the first page and again after every change of the page.
const wide=matchMedia('(min-width:1100px)'),fold=()=>{const m=$('.sm');if(m)m.open=wide.matches};wide.addEventListener('change',fold);
function mount(again){pick++;topic=q='';
 if(box()){byHash();const f=$('#q');if(f)f.addEventListener('input',()=>{q=f.value;show()})}
 document.querySelectorAll('[data-copy]').forEach(b=>b.addEventListener('click',()=>navigator.clipboard.writeText(b.dataset.copy).then(()=>{const t=b.textContent;b.textContent=b.dataset.done;setTimeout(()=>b.textContent=t,1600)})));
 // old addresses of the documentation page
 const old=$('#moved');if(old&&location.hash){const to=JSON.parse(old.dataset.map)[location.hash.slice(1)];if(to){location.replace(to);return}}
 mountD(document.body.dataset.p,again);
 // the documentation menu: folded on a narrow window, scrolled to the open page on a wide one
 const sd=$('.side');if(sd){fold();const on=sd.querySelector('a.on');if(on&&wide.matches){const y=on.offsetTop-sd.offsetTop;if(y>sd.clientHeight*.7)sd.scrollTop=y-sd.clientHeight/2}}}
mount();
// a link to a part of the page opens the widgets around it
function reveal(){const e=location.hash.length>1&&document.getElementById(decodeURIComponent(location.hash.slice(1)));if(!e||e.id==='main')return;let d=e.closest('details');if(!d)return;for(;d;d=d.parentElement.closest('details')){d.classList.add('now');d.open=true}e.scrollIntoView();}
addEventListener('hashchange',reveal);document.addEventListener('click',e=>{const a=e.target.closest('a[href*="#"]');if(a&&a.href===location.href)setTimeout(reveal)});reveal();
// Search over the whole site. The list of pages is fetched when the search is opened for the first time.
const fb=$('.find');if(fb&&window.HTMLDialogElement){let D=null,at=0,box=null,inp,ul;const el=(t,c,x)=>{const e=document.createElement(t);if(c)e.className=c;if(x)e.textContent=x;return e},load=()=>{if(src!==fb.dataset.src){src=fb.dataset.src;D=null}return D||(D=fetch(fb.dataset.src).then(r=>{if(!r.ok)throw r.status;return r.json()}).then(L=>L.map(r=>({r,t:r[0].toLowerCase(),d:r[1].toLowerCase()}))).catch(e=>{D=null;return[]}))};let src=fb.dataset.src,lang=document.documentElement.lang;addEventListener('newpage',()=>{if(lang!==document.documentElement.lang){lang=document.documentElement.lang;if(box)box.remove();box=null}});
 const mark=i=>{const A=ul.querySelectorAll('a');if(!A.length)return;at=(i+A.length)%A.length;A.forEach((a,k)=>{a.classList.toggle('at',k===at);a.setAttribute('aria-selected',k===at)});A[at].scrollIntoView({block:'nearest'});inp.setAttribute('aria-activedescendant',A[at].id)};
 // the whole word in the title first, then the beginning of a word, then the line under the title, then the text of the page
 const run=async()=>{const L=await load(),q=inp.value.trim().toLowerCase(),w=q.split(/\s+/).filter(Boolean);ul.textContent='';ul.scrollTop=0;inp.removeAttribute('aria-activedescendant');box.querySelector('p').hidden=true;const row=(r,i)=>{const a=el('a');a.href=fb.dataset.root+r[2];a.id='r'+i;a.setAttribute('role','option');a.tabIndex=-1;a.append(el('b','',r[0]),el('em','',r[3]),el('span','',r[1]));const li=el('li');li.setAttribute('role','presentation');li.append(a);ul.append(li)};
  const hint=from=>{const h=el('li','hl',fb.dataset.hl);h.setAttribute('role','presentation');ul.append(h);JSON.parse(fb.dataset.hint).map(u=>L.find(o=>o.r[2]===u)).filter(Boolean).forEach((o,i)=>row(o.r,from+i))};if(!w.length){hint(0);return mark(0)}
  const N=L.map(o=>{let n=0;for(const x of w){const i=o.t.indexOf(x),p=i<0?0:i===0||/[^\p{L}\d]/u.test(o.t[i-1])?60:30,v=p||(o.d.includes(x)?12:(' '+o.r[4]+' ').includes(' '+x+' ')?8:o.r[4].includes(x)?4:0);if(!v)return[0,o];n+=v}return[n+(o.t===q?100:o.t.startsWith(q)?40:0),o]}).filter(x=>x[0]).sort((a,b)=>b[0]-a[0]).slice(0,30);
  N.forEach(([,o],i)=>row(o.r,i));box.querySelector('p').hidden=N.length>0;if(!N.length)hint(0);mark(0)};
 const show=()=>{if(!box){box=el('dialog','sb');box.setAttribute('aria-label',fb.getAttribute('aria-label'));inp=el('input');inp.type='search';inp.placeholder=fb.dataset.ph;inp.autocomplete='off';for(const [k,v] of Object.entries({role:'combobox','aria-expanded':'true','aria-controls':'found','aria-label':fb.getAttribute('aria-label')}))inp.setAttribute(k,v);ul=el('ul');ul.id='found';ul.setAttribute('role','listbox');const no=el('p','',fb.dataset.none);no.hidden=true;box.append(inp,no,ul);document.body.append(box);inp.addEventListener('input',run);
   box.addEventListener('keydown',e=>{const d={ArrowDown:1,ArrowUp:-1}[e.key];if(d){e.preventDefault();mark(at+d)}else if(e.key==='Enter'){const a=ul.querySelectorAll('a')[at];if(a){e.preventDefault();a.click()}}});box.addEventListener('click',e=>{const a=e.target.closest('a');if(e.target===box||a)box.close();if(a)fb.blur()})}
  if(!box.open){inp.value='';box.showModal()}inp.focus();run()};
 fb.addEventListener('click',show);fb.addEventListener('pointerenter',load);addEventListener('keydown',e=>{if(e.code==='KeyK'&&(e.ctrlKey||e.metaKey)||e.key==='/'&&!e.ctrlKey&&!e.altKey&&!/INPUT|TEXTAREA/.test(e.target.tagName)){e.preventDefault();show()}})}
// The documentation menu: folded on a narrow window, scrolled to the open page on a wide one
const sd=$('.side');if(sd){const m=matchMedia('(min-width:1100px)'),set=()=>sd.querySelector('.sm').open=m.matches;set();m.addEventListener('change',set);const on=sd.querySelector('a.on');if(on&&m.matches){const y=on.offsetTop-sd.offsetTop;if(y>sd.clientHeight*.7)sd.scrollTop=y-sd.clientHeight/2}}
// From page to page without a new start: the light, the header and the search stay as they are, only the text is changed. Every page is still a page of
// its own, with its own address; whatever this cannot do (an old address, a new version of the site, an error) the browser opens in the usual way.
const vers=d=>[...d.querySelectorAll('link[rel=stylesheet],script[src]')].map(e=>(e.getAttribute('href')||e.getAttribute('src')).replace(/^(\.\.\/)+/,'')).join(),V=vers(document),got=new Map(),bare=u=>u.href.split('#')[0];
const ours=a=>a&&a.origin===location.origin&&!a.hasAttribute('download')&&!a.target&&/(\/|\.html)$/.test(a.pathname)&&!a.pathname.startsWith('/update/');
const get=u=>{let p=got.get(u);if(!p){p=fetch(u).then(r=>{if(!r.ok||r.url.split('#')[0]!==u)throw 0;return r.text()}).catch(()=>{got.delete(u);return null});got.set(u,p);if(got.size>40)got.delete(got.keys().next().value)}return p};
// the same element gets the words, addresses and states of the new page: nothing is drawn anew
const kids=e=>[...e.childNodes].filter(n=>!(n.nodeType===1&&n.matches('.roof,.glide')));
function sync(a,b){if(a.nodeType===3){if(a.data!==b.data)a.data=b.data;return}for(const n of new Set([...a.getAttributeNames(),...b.getAttributeNames()])){const v=b.getAttribute(n);if(v===null)a.removeAttribute(n);else if(a.getAttribute(n)!==v)a.setAttribute(n,v)}const x=kids(a),y=kids(b);if(x.length===y.length)x.forEach((e,i)=>sync(e,y[i]));else a.replaceChildren(...y)}
let turn=0;const text=()=>$('.cols')||$('#main'),keep=()=>history.replaceState({...history.state,y:scrollY},'');
async function go(u,back,y){const id=++turn,html=await get(bare(u));if(id!==turn)return;const d=html&&new DOMParser().parseFromString(html,'text/html');if(!d||!d.querySelector('#main')||vers(d)!==V)return location.assign(u.href);
 const a=text();if(!calm)await a.animate([{opacity:1},{opacity:0}],{duration:90,easing:'ease-in',fill:'forwards'}).finished.catch(()=>{});if(id!==turn)return;
 if(!back){keep();history.pushState({},'',u.href)}history.scrollRestoration='manual';
 if(film){rest+=performance.now()-film;film=0}J=wheelTo=null;document.title=d.title;document.documentElement.lang=d.documentElement.lang;document.body.dataset.p=d.body.dataset.p;for(const q of ['link[rel=canonical]','meta[name=description]']){const o=$(q),n=d.querySelector(q);if(o&&n)sync(o,n)}
 sync($('header'),d.querySelector('header'));const n=d.querySelector('.cols')||d.querySelector('#main');a.replaceWith(document.adoptNode(n));sync($('footer'),d.querySelector('footer'));
 fold();scrollTo({top:y||0,behavior:'instant'});mount(true);const on=$('header nav .on');if(on)$('header nav').scrollTo({left:on.offsetLeft-60,behavior:calm?'instant':'smooth'});if(!back||y===undefined)reveal();const h=!back&&u.hash.length>1&&document.getElementById(decodeURIComponent(u.hash.slice(1)));if(h&&!h.closest('details'))h.scrollIntoView();
 const m=$('#main');m.tabIndex=-1;m.focus({preventScroll:true});dispatchEvent(new Event('newpage'))}
if(location.protocol!=='file:'){let here=bare(location);
 document.addEventListener('click',e=>{const a=e.target.closest('a[href]');if(e.defaultPrevented||e.button||e.ctrlKey||e.metaKey||e.shiftKey||e.altKey||!ours(a))return;if(bare(a)===here&&a.hash)return;e.preventDefault();if(bare(a)===here)return scrollTo({top:0,behavior:calm?'instant':'smooth'});here=bare(a);go(new URL(a.href))});
 addEventListener('popstate',()=>{const y=history.state?.y;if(bare(location)===here){if(history.scrollRestoration==='manual'&&y!==undefined)scrollTo({top:y,behavior:'instant'});return}here=bare(location);go(new URL(location.href),true,y)});
 // a page opened by a reload stands where it stood; the place is kept when the page is left
 addEventListener('pagehide',()=>{if(history.scrollRestoration==='manual')keep()});if(performance.getEntriesByType('navigation')[0]?.type!=='navigate'&&history.state?.y)scrollTo({top:history.state.y,behavior:'instant'});
 // the page is fetched while the pointer rests on its link or the finger touches it
 const soon=e=>{const a=e.target.closest?.('a[href]');if(ours(a)&&bare(a)!==here&&!navigator.connection?.saveData)get(bare(a))};document.addEventListener('pointerover',soon,{passive:true});document.addEventListener('pointerdown',soon,{passive:true});document.addEventListener('focusin',soon)}
// domainos.dev/?fps shows how fast this browser draws the page. Nothing is sent anywhere.
if(/[?&]fps\b/.test(location.search)){const b=document.createElement('pre'),F=[];b.id='fps';document.body.append(b);let l=0,n=0;const e=FL&&FL.g.getExtension('WEBGL_debug_renderer_info'),gpu=FL?(e?FL.g.getParameter(e.UNMASKED_RENDERER_WEBGL):'WebGL'):'no WebGL';(function f(t){if(l)F.push(t-l);l=t;if(F.length>240)F.shift();if(++n%30===0&&F.length>30){const s=[...F].sort((a,b)=>a-b),avg=F.reduce((a,b)=>a+b)/F.length;b.textContent=`${(1000/avg).toFixed(0)} FPS, median ${s[s.length>>1].toFixed(1)} ms, slowest 1% ${s[Math.floor(s.length*.99)].toFixed(1)} ms\n${gpu}\n${innerWidth}x${innerHeight}, scale ${devicePixelRatio}`}requestAnimationFrame(f)})(0)}
