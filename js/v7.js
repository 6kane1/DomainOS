// Direction D: living light. There is no light or dark theme: patches of the screen drift between dark grey and white on
// their own, in no order, and the folds carry the spectrum. Three layers keep the text readable on every patch:
//   map (bottom)  black where the picture is dark, white where it is light; the page is blended over it with "difference",
//                 so white text becomes black exactly where the ground is light, letter by letter;
//   screen, multiply (top)  put the real picture back; neither can change pure white on dark or pure black on light.
// The slow part of the picture is soft, so it is computed once at half size (FA, FB) and only the thin finish (FC) runs at
// full size. Pictures and video are cut out of all three layers and keep their own colours; the header strip stays dark.
const $=s=>document.querySelector(s),calm=matchMedia('(prefers-reduced-motion: reduce)').matches;
const FS=`precision highp float;uniform vec2 R,M;uniform float T,B,F,H;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fold(float a){float s=.5+.5*sin(a);return pow(s,3.2)*(.72+.28*sin(a*.37+1.));}
void main(){vec2 u=gl_FragCoord.xy/R,p=(u-.5)*vec2(R.x/R.y,1.);float t=T*.045;vec2 m=(M-.5)*vec2(R.x/R.y,1.);float d=length(p-m);
vec2 q=vec2(n(p*1.1+vec2(t,-t*.6)),n(p*1.1+vec2(-t*.5,t*.8)+7.3));vec2 w=vec2(n(p*1.5+q*1.9+t),n(p*1.3-q*1.6-t*.7+3.1));
float a=(p.x*.9+p.y*1.5)*2.1+w.x*6.2+q.y*2.6+T*.07+.55*exp(-d*d*7.);
float y=fold(a),v=sin(a)*.5+.5;float hu=v*1.15+p.x*.3-p.y*.12+t*1.4;vec3 s=.5+.5*cos(6.28318*(hu+vec3(0.,.333,.667)));s=mix(s,s*s*(3.-2.*s),.6);
float ed=smoothstep(.03,.26,y)*(1.-smoothstep(.42,.86,y));vec3 c=mix(vec3(y),s*(.3+y*1.05),ed*.86);
float open=smoothstep(.36,.8,u.y)*(1.-.62*smoothstep(.84,.97,u.y));float room=mix(.17,mix(.22,1.35,open),F);vec3 dark=vec3(.028)+c*room;dark=dark/(1.+max(vec3(0.),dark-.8)*.9);
vec3 lite=vec3(1.-(1.-y)*mix(.1,.2,F*open));lite=mix(lite,lite*(.62+.5*s),ed*mix(.28,.8,F*open));float pv=.62*sin(6.28318*(T/29.+1.15*n(p*.85+vec2(3.7,9.1))))+.5*sin(6.28318*(T/19.+1.3*n(p*1.05+vec2(11.3,2.9)+t*.3)));float b=clamp((pv+.1)/1.05,0.,1.);b=b*b*b*(b*(b*6.-15.)+10.)*B*(H>0.?smoothstep(H,H*1.9,1.-u.y):1.);
float am=smoothstep(.3,.75,n(p*1.35+vec2(t*1.7,-t*1.2)+21.));dark+=.075*am*(1.-y);
vec3 o=clamp(mix(dark,lite,b),0.,1.);gl_FragColor=vec4(sqrt(o),min(1.,2.*dot(pow(o,vec3(2.2)),vec3(.2126,.7152,.0722))));}`,
FC=`precision highp float;uniform vec2 R;uniform float T,K,P;uniform vec4 Q[4];uniform sampler2D S;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void main(){vec4 e=texture2D(S,gl_FragCoord.xy/R);vec3 o=e.rgb*e.rgb;float s0=smoothstep(.33,.39,e.a);
o=clamp(o+(h(gl_FragCoord.xy+fract(T))-.5)*.014,0.,1.);vec3 res=K<.5?vec3(s0):K<1.5?(s0>.995?vec3(0.):clamp(1.-(1.-max(o,vec3(s0)))/(1.-s0),0.,1.)):min(vec3(1.),o/max(s0,.001));
if(P<.5){gl_FragColor=vec4(res,1.);return;}float cut=0.;for(int i=0;i<4;i++){vec2 c=step(Q[i].xy,gl_FragCoord.xy)*step(gl_FragCoord.xy,Q[i].zw);cut=max(cut,c.x*c.y);}gl_FragColor=vec4(mix(res,vec3(K<1.5?0.:1.),cut),1.);}`;
let FL=null,B=0,Bt=0,F=1,Ft=1,mx=.7,my=.6,mX=.7,mY=.6,dn=0;
function field(){let bad=0,k=1,pics=[],was=0;const home=document.body.dataset.p==='home',hd=$('header'),L3=['map','add','mul'].map((id,i)=>{const cv=document.createElement('canvas');cv.id='field-'+id;cv.className='field';cv.setAttribute('aria-hidden','true');const g=cv.getContext('webgl',{antialias:false,alpha:false,depth:false,stencil:false});if(!g)return null;
 const sh=(t,s)=>{const o=g.createShader(t);g.shaderSource(o,s);g.compileShader(o);if(!g.getShaderParameter(o,g.COMPILE_STATUS)){bad=1;console.error(g.getShaderInfoLog(o))}return o},make=fs=>{const pr=g.createProgram();g.attachShader(pr,sh(g.VERTEX_SHADER,'attribute vec2 a;void main(){gl_Position=vec4(a,0,1);}'));g.attachShader(pr,sh(g.FRAGMENT_SHADER,fs));g.bindAttribLocation(pr,0,'a');g.linkProgram(pr);return n=>{g.useProgram(pr);return n&&g.getUniformLocation(pr,n)}},A=make(FS),C=make(FC);
 g.bindBuffer(g.ARRAY_BUFFER,g.createBuffer());g.bufferData(g.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),g.STATIC_DRAW);g.enableVertexAttribArray(0);g.vertexAttribPointer(0,2,g.FLOAT,false,0,0);
 const tx=g.createTexture(),fb=g.createFramebuffer();g.bindTexture(g.TEXTURE_2D,tx);for(const [a,b] of [[g.TEXTURE_MIN_FILTER,g.LINEAR],[g.TEXTURE_MAG_FILTER,g.LINEAR],[g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE],[g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE]])g.texParameteri(g.TEXTURE_2D,a,b);
 g.uniform1f(C('K'),i);return{cv,g,tx,fb,A:Object.fromEntries('RMTBFH'.split('').map(n=>[n,A(n)])),C:{R:C('R'),T:C('T'),Q:C('Q'),P:C('P')},a:()=>A(),c:()=>C()}});
 if(bad||L3.some(x=>!x))return;L3.forEach((x,i)=>i?document.body.append(x.cv):document.body.prepend(x.cv));
 const size=()=>{k=Math.min(1,960/innerWidth);pics=[...document.querySelectorAll('main img,main video')];L3.forEach(x=>{const {cv,g}=x;cv.width=Math.round(innerWidth*k);cv.height=Math.round(innerHeight*k);x.w=Math.ceil(cv.width/2);x.h=Math.ceil(cv.height/2);g.texImage2D(g.TEXTURE_2D,0,g.RGBA,x.w,x.h,0,g.RGBA,g.UNSIGNED_BYTE,null);g.bindFramebuffer(g.FRAMEBUFFER,x.fb);g.framebufferTexture2D(g.FRAMEBUFFER,g.COLOR_ATTACHMENT0,g.TEXTURE_2D,x.tx,0)})},
 // the page may be drawn a frame ahead of the canvas, so the cut-out grows with the speed of scrolling
 cuts=()=>{const q=new Float32Array(16),v=Math.min(200,Math.abs(scrollY-was)*1.5),top=home?0:hd.offsetHeight;let n=0;was=scrollY;for(const e of pics){if(n>3)break;if(e.closest('details:not([open])'))continue;const b=e.getBoundingClientRect();if(!b.width||b.bottom<top||b.top>innerHeight)continue;q.set([b.left*k,(innerHeight-b.bottom-v)*k,b.right*k,(innerHeight-Math.max(top,b.top-v))*k],4*n++)}return q},
 paint=t=>{const q=cuts(),T=calm?40:(performance.timeOrigin+t)/1000%7200,H=home?0:hd.offsetHeight/innerHeight;L3.forEach(x=>{const {g,A,C,cv}=x;x.a();g.bindFramebuffer(g.FRAMEBUFFER,x.fb);g.viewport(0,0,x.w,x.h);g.uniform2f(A.R,x.w,x.h);g.uniform2f(A.M,mX,1-mY);g.uniform1f(A.T,T);g.uniform1f(A.B,B);g.uniform1f(A.F,F);g.uniform1f(A.H,H);g.drawArrays(g.TRIANGLES,0,3);
  x.c();g.bindFramebuffer(g.FRAMEBUFFER,null);g.viewport(0,0,cv.width,cv.height);g.uniform2f(C.R,cv.width,cv.height);g.uniform1f(C.T,T);g.uniform4fv(C.Q,q);g.uniform1f(C.P,q[2]?1:0);g.drawArrays(g.TRIANGLES,0,3)})};size();addEventListener('resize',()=>{size();paint(performance.now())});FL={paint,L3}}
// Everything below follows a damped copy of the scroll position: no thresholds, no timers.
const lin=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)},cl=x=>Math.min(1,Math.max(0,x)),ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*x*(x*(x*6-15)+10)};
let last=0,Y=0,wheelTo=null,wheelY=0,G=null;
function measure(){const top=e=>e.getBoundingClientRect().top+scrollY,s=$('.story');G=null;if(!s)return;const g=$('.gap'),e=$('.end');G={h:innerHeight,s:top(s),sh:s.offsetHeight-innerHeight,g:top(g),e:top(e),pass:[...document.querySelectorAll('.topicsD h2,.topicsD a,.keepD h2,.keepD p,.artD h2,.artD a')].map(e=>[e,top(e)]),t:top($('.topicsD')),k:top($('.keepD')),H:$('.hero0').offsetHeight,rgb:$('.hero0 .rgb'),intro:$('.intro'),bar:$('.bar i'),sc:[...document.querySelectorAll('.sc')].map(x=>({x,v:x.querySelector('.val').children}))}}
// Examples run on their own clock. The scroll position only says which one is due, so no position is empty.
let cur=0,fill=0;const slideAt=i=>G.s+G.sh*(i+.5)/G.sc.length;
const put=(e,k,v)=>{const m=e._s||(e._s={});if(m[k]!==v){m[k]=v;e.style.setProperty(k,v)}};
function scene(dt=0){if(!G){Bt=1;Ft=0;return}const {h,sc}=G,N=sc.length,all=(Y-G.s)/G.sh*N,out=ss(.06,.8,Y/G.H),go=(v,to,sec)=>calm?to:v<to?Math.min(to,v+dt/sec):Math.max(to,v-dt/sec),due=Math.min(N-1,Math.max(0,Math.floor((scrollY-G.s)/G.sh*N))),shown=scrollY>G.s-h*.5;cur=J&&J.i!==undefined?J.i:due;
 put(G.intro,'opacity',(1-ss(.1,.55,Y/G.H)).toFixed(4));put(G.rgb,'opacity',(1-ss(.45,.95,Y/G.H)).toFixed(4));
 const other=i=>Math.max(...sc.map((c,j)=>j===i?0:c.o||0));
 sc.forEach((c,i)=>{const {x,v}=c,on=shown&&cur===i,room=calm||other(i)<.15;c.o=c.o||0;c.k=c.k||0;if(!on)c.o=go(c.o,0,.28);else if(room)c.o=go(c.o,1,.5);
  if(c.o<=0){c.k=0;put(x,'visibility','hidden');return}if(c.o>=1||c.k>0)c.k=go(c.k,1,1.7);const o=ss(0,1,c.o);put(x,'visibility','visible');put(x,'opacity',o.toFixed(4));put(x,'transform',`translate3d(0,${((1-o)*(on?26:-20)).toFixed(2)}px,0)`);
  const k=cl((c.k-.3)/.7),A=1-ss(0,.62,k),C=ss(.3,1,k),sp=Math.sin(Math.PI*ss(0,1,k))*.05;[[v[0],A,-1],[v[1],C,1]].forEach(([e,q,d])=>{put(e,'opacity',q.toFixed(4));put(e,'transform',`translate3d(0,${((1-q)*d*.16).toFixed(4)}em,0)`);put(e,'filter',q>.995||q<.004?'none':`blur(${((1-q)*.07).toFixed(4)}em)`);put(e,'--sp',sp.toFixed(4)+'em')})});
 fill+=((shown?(cur+1)/N:0)-fill)*(calm?1:1-Math.exp(-5*dt));put(G.bar,'transform',`translateX(${((fill-1)*100).toFixed(3)}%)`);
 Bt=1;for(const [e,top] of G.pass){const a=top-scrollY<78;if(a!==e._a){e._a=a;e.classList.toggle('gone',a)}}
 Ft=1-.55*ss(.2,1,Y/G.H)-.45*ss(N-.2,N+.4,all)+ss(G.g-h*.6,G.g,Y)-ss(G.g+h*.2,G.g+h*.8,Y)+ss(G.e-h*.4,G.e+h*.3,Y);
 if(!calm&&Y<G.H){const k=(1-dn)**3;put(G.rgb,'--x',(k*.42+out*.13+(mX-.5)*.022*dn).toFixed(4)+'em');put(G.rgb,'--y',(k*-.1-out*.03+(mY-.5)*.014*dn).toFixed(4)+'em')}}
// One line per row of tabs: it slides to the chosen tab while the spectrum runs through it.
const was=(()=>{try{return JSON.parse(sessionStorage.getItem('line'))||{}}catch(e){return{}}})();function glide(box,key,on,first){if(!box)return;let g=box.querySelector('.glide');if(!g){g=document.createElement('i');g.className='glide run';g.setAttribute('aria-hidden','true');box.append(g)}const put=p=>{g.style.width=p.w+'px';g.style.transform=`translate(${p.x}px,${p.y}px)`;g.style.opacity=p.o},n=on?{x:on.offsetLeft,y:on.offsetTop+on.offsetHeight-3,w:on.offsetWidth,o:1}:{...(was[key]||{x:0,y:0,w:0}),o:0};if(first){g.style.transition='none';put(was[key]||{...n,w:0});g.offsetWidth;g.style.transition=''}put(n);was[key]=n;try{sessionStorage.setItem('line',JSON.stringify({nav:was.nav}))}catch(e){}}
function glides(first){const n=$('header nav'),t=$('.topics');const on=n&&n.querySelector('.on');if(on&&first)n.scrollLeft=on.offsetLeft-60;glide(n,'nav',on,first);if(t)glide(t,document.body.dataset.p,t.querySelector('.on'),first)}
let slow=16,seen=0,odd=false;
function tick(t){requestAnimationFrame(tick);if(document.hidden){last=seen=t;return}const dt=Math.min(.25,(t-last)/1000),ease=r=>calm?1:1-Math.exp(-r*dt);last=t;
 if(J){if(Math.abs(scrollY-J.y)>4)J=null;else{const u=cl((t-J.t)/J.ms);J.y=J.from+(J.to-J.from)*ss(0,1,u);scrollTo({top:J.y,behavior:'instant'});if(u>=1)J=null}}
 else if(wheelTo!==null){if(Math.abs(scrollY-wheelY)>3)wheelTo=null;else{const n=wheelY+(wheelTo-wheelY)*ease(7);wheelY=Math.abs(wheelTo-n)<.4?wheelTo:n;scrollTo({top:wheelY,behavior:'instant'});if(wheelY===wheelTo)wheelTo=null}}
 Y+=(scrollY-Y)*ease(9);if(Math.abs(scrollY-Y)<.05)Y=scrollY;dn=Math.min(1,dn+dt/2.4);mX+=(mx-mX)*ease(2);mY+=(my-mY)*ease(2);scene(dt);
 B+=(Bt-B)*ease(1.6);F+=(Ft-F)*ease(3);
 slow+=((t-seen)-slow)*.05;seen=t;odd=!odd;if(FL&&!(slow>24&&odd)&&!(calm&&FL.done===Bt+'|'+Ft)){FL.paint(t);FL.done=Bt+'|'+Ft}}
// One notch of the wheel is one step: first screen, each example, the topics. Long blocks scroll freely, empty stretches are crossed at once.
let J=null,lock=0;function jump(to,ms,wait,i){wheelTo=null;const now=performance.now();J={from:scrollY,y:scrollY,to:Math.round(to),t:now,ms,i};lock=now+wait}
function step(d,px){const h=G.h,N=G.sc.length,max=document.documentElement.scrollHeight-innerHeight,y=J?J.to:wheelTo===null?scrollY:wheelTo,T=G.t,gs=Math.max(T,G.g-h*.8),K=G.k,es=Math.max(K,G.e-h*.85),free=to=>{if(wheelTo===null||J)wheelY=scrollY;J=null;wheelTo=to},long=to=>jump(to,1000,620);if(performance.now()<lock)return;
 if(d>0){if(y<G.s-2)return jump(slideAt(0),1000,620,0);for(let i=0;i<N;i++)if(slideAt(i)>y+3)return jump(slideAt(i),420,260,i);if(y<T-3)return long(T);if(y<gs-3)return free(Math.min(gs,y+px));if(y<K-3)return long(K);if(y<es-3)return free(Math.min(es,y+px));if(y<max-3)long(max);return}
 if(y>es+3)return long(es);if(y>K+3)return free(Math.max(K,y-px));if(y>gs+3)return long(gs);if(y>T+3)return free(Math.max(T,y-px));if(y>slideAt(N-1)+3)return jump(slideAt(N-1),1000,620,N-1);for(let i=N-1;i>=0;i--)if(slideAt(i)<y-3)return jump(slideAt(i),420,260,i);if(y>3)long(0)}
function wheel(e){const dy=e.deltaMode===1?e.deltaY*33:e.deltaY;if(calm||!G||e.ctrlKey||e.shiftKey||e.deltaMode>1||Math.abs(dy)<60||e.deltaX)return;e.preventDefault();step(Math.sign(dy),Math.abs(dy))}
function keys(e){if(calm||!G||e.altKey||e.ctrlKey||e.metaKey||/INPUT|TEXTAREA/.test(e.target.tagName))return;const d={ArrowDown:1,PageDown:1,ArrowUp:-1,PageUp:-1}[e.key];if(!d)return;e.preventDefault();step(d,e.key[0]==='P'?G.h*.8:120)}
// The line moves at once, the old rows fade out, the new ones fade in. The page keeps its size.
let pick=0,topic='',q='';const box=()=>$('#list')||$('#alist');
function show(){const w=q.trim().toLowerCase().split(/\s+/).filter(Boolean);let n=0;box().querySelectorAll('[data-t]').forEach(r=>{if(r.dataset.s===undefined)r.dataset.s=(r.textContent+' '+(r.dataset.w||'')).toLowerCase();const on=(!topic||r.dataset.t===topic)&&w.every(x=>r.dataset.s.includes(x));r.hidden=!on;n+=on});box().classList.add('now');box().querySelectorAll('.w').forEach(x=>{x.hidden=!x.querySelector('[data-t]:not([hidden])');x.open=!x.hidden&&!!(topic||w.length)});setTimeout(()=>box().classList.remove('now'),60);const no=$('.none');if(no)no.hidden=n>0}
function choose(b,quick){const id=++pick;topic=b.dataset.k;b.parentNode.querySelectorAll('button').forEach(x=>{x.classList.toggle('on',x===b);x.setAttribute('aria-pressed',x===b)});glides();if(document.body.dataset.p==='changes')history.replaceState(null,'',topic?'#'+topic:location.pathname);if(calm||quick)return show();
 box().animate([{opacity:getComputedStyle(box()).opacity},{opacity:0}],{duration:170,easing:'ease-in',fill:'forwards'}).finished.then(()=>{if(id!==pick)return;show();box().getAnimations().forEach(x=>x.cancel());box().animate([{opacity:0},{opacity:1}],{duration:380,easing:'ease-out'})},()=>{})}
function tabs(e){const b=e.target.closest('.topics button');if(b&&!b.classList.contains('on'))choose(b)}
function mountD(p){if(!FL&&!document.getElementById('field')){field();requestAnimationFrame(tick);addEventListener('wheel',wheel,{passive:false});addEventListener('keydown',keys);addEventListener('resize',()=>{measure();glides()});document.addEventListener('click',tabs);document.fonts&&document.fonts.ready.then(()=>{measure();glides()});addEventListener('pointermove',e=>{mx=e.clientX/innerWidth;my=e.clientY/innerHeight},{passive:true})}
 dn=0;wheelTo=J=null;cur=fill=0;glides(true);measure();Y=p==='home'?scrollY:0;requestAnimationFrame(()=>{measure();Y=scrollY;scene();B=Bt;F=Ft});
 if(!calm){const io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}}),{rootMargin:'0px 0px -6% 0px'});document.querySelectorAll('.topicsD a,.keepD p,.artD a').forEach(e=>{e.classList.add('rise');io.observe(e)})}}

const byHash=()=>{const b=document.querySelector(`.topics button[data-k="${CSS.escape(location.hash.slice(1))}"]`);if(b)choose(b,true)};
document.documentElement.classList.remove('nojs');
if(box()){byHash();addEventListener('hashchange',byHash);const f=$('#q');if(f)f.addEventListener('input',()=>{q=f.value;show()})}
document.querySelectorAll('[data-copy]').forEach(b=>b.addEventListener('click',()=>navigator.clipboard.writeText(b.dataset.copy).then(()=>{const t=b.textContent;b.textContent=b.dataset.done;setTimeout(()=>b.textContent=t,1600)})));
// old addresses of the documentation page
const old=$('#moved');if(old&&location.hash){const to=JSON.parse(old.dataset.map)[location.hash.slice(1)];if(to)location.replace(to)}
mountD(document.body.dataset.p);
// a link to a part of the page opens the widgets around it
function reveal(){const e=location.hash.length>1&&document.getElementById(decodeURIComponent(location.hash.slice(1)));if(!e||e.id==='main')return;let d=e.closest('details');if(!d)return;for(;d;d=d.parentElement.closest('details')){d.classList.add('now');d.open=true}e.scrollIntoView();}
addEventListener('hashchange',reveal);document.addEventListener('click',e=>{const a=e.target.closest('a[href*="#"]');if(a&&a.href===location.href)setTimeout(reveal)});reveal();
