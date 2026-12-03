// MMCSS × MXA: see css/mxa.css. An illustration of the Windows mechanism, not a measurement.
// Honest to the project: Domain OS leaves MMCSS/SystemResponsiveness at Windows defaults
// (README, "Considered and left out"). The static markup IS the full schematic: without this
// script, or with prefers-reduced-motion, the page shows the same annotated picture.
// To show a real trace later: edit EV (seconds) and mirror it in the static #mxa-ev fallback.
(function(){
  var root=document.getElementById('mxa'); if(!root) return;
  var sec=document.getElementById('priority'),
      cap=document.getElementById('mxa-cap'), tEl=document.getElementById('mxa-t'),
      btn=document.getElementById('mxa-btn'), cur=document.getElementById('mxa-cur'),
      evg=document.getElementById('mxa-ev');
  var ru=(document.documentElement.lang||'').indexOf('ru')===0;
  var S=ru?{
    pause:'Пауза',play:'Пуск',s:'с',drop:'ПОТЕРЯН КАДР',
    stat:'MMCSS поднимает приоритет игрового потока, пока тот работает, и уступает, когда квота исчерпана. MXA показывает регистрацию, время CPU и потерянный кадр.',
    ph:{idle:'Игровой поток работает с обычным приоритетом.',
        reg:'Поток регистрируется в MMCSS под задачей Games.',
        boost:'MMCSS поднимает приоритет, пока поток работает; фоновым потокам достаётся меньше CPU.',
        yield:'Квота исчерпана: MMCSS снижает приоритет, чтобы работала остальная система.',
        boost2:'Приоритет снова поднят — таймлайн показывает ту же картину.',
        glitch:'Разрыв между present. MXA помечает потерянный кадр; причину ищут в самой трассировке.',
        sync:'Снова в ритме. Настроил → проверил → скорректировал.'}
  }:{
    pause:'Pause',play:'Play',s:'s',drop:'DROPPED FRAME',
    stat:'MMCSS raises the game thread priority while it works and yields when the quota is spent. MXA shows the registration, the CPU time and the dropped frame.',
    ph:{idle:'The game thread runs at a normal priority.',
        reg:'The thread registers with MMCSS under the Games task.',
        boost:'MMCSS raises its priority while it works; background threads get less CPU.',
        yield:'Quota spent: MMCSS drops the priority so the rest of the system runs.',
        boost2:'Priority is back up — the timeline shows the same picture.',
        glitch:'A gap between presents. MXA marks the dropped frame; the cause has to be looked for in the trace.',
        sync:'Back in sync. Tune → verify → adjust.'}
  };

  // ---- the scenario, in seconds (one source of truth for the clock and the events) ----
  var DUR=12, REG=1.6, GL0=8.5, GL1=10, K=.35;            // K: cursor speed inside the glitch
  var EV={boost:[[2,5],[6,8.5],[10,12]], yld:[[5,6]], tick:.5};
  var X0=118, XW=322;                                     // timeline geometry, matches the viewBox
  var x=function(t){return X0+t/DUR*XW};
  // the scenario clock itself runs at K inside the glitch, so the cursor, the phases and the captions always agree

  // ---- the event layer is data-driven: rebuild it from EV (swap in a real trace here) ----
  var evs=[];
  function renderEvents(){
    var h='';
    EV.boost.forEach(function(s){h+='<rect class="ev acc" data-a="'+s[0]+'" data-b="'+s[1]+'" x="'+x(s[0]).toFixed(1)+'" y="68" width="'+(x(s[1])-x(s[0])).toFixed(1)+'" height="8" rx="1"/>'});
    EV.yld.forEach(function(s){h+='<rect class="ev yld" data-a="'+s[0]+'" data-b="'+s[1]+'" x="'+x(s[0]).toFixed(1)+'" y="68" width="'+(x(s[1])-x(s[0])).toFixed(1)+'" height="8" rx="1"/>'});
    for(var t=EV.tick;t<DUR;t+=EV.tick){ if(t>GL0&&t<GL1) continue;
      h+='<rect class="ev tick" data-a="'+t+'" data-b="'+t+'" x="'+(x(t)-1).toFixed(1)+'" y="108" width="2" height="12"/>'; }
    h+='<rect class="glitch-zone" x="'+x(GL0).toFixed(1)+'" y="104" width="'+(x(GL1)-x(GL0)).toFixed(1)+'" height="20" rx="2"/>'
      +'<text class="glitch-t" x="'+x((GL0+GL1)/2).toFixed(1)+'" y="99" text-anchor="middle">'+S.drop+'</text>';
    evg.innerHTML=h;
    evs=[].slice.call(evg.querySelectorAll('.ev')).map(function(el){
      return {el:el, a:+el.getAttribute('data-a')-.25, b:+el.getAttribute('data-b')+.25, hot:false}; });
  }

  // ---- one clock drives both scenes ----
  var last={};
  function apply(t){
    var reg=t>=REG?1:0, boost=(t>=2&&t<5)||t>=6?1:0, gl=t>=GL0&&t<GL1?1:0;
    if(reg!==last.reg){root.dataset.reg=reg;last.reg=reg}
    if(boost!==last.boost){root.dataset.boost=boost;last.boost=boost}
    if(gl!==last.gl){root.dataset.glitch=gl;last.gl=gl}
    var p=t/DUR, tc=t;
    cur.style.transform='translateX('+(X0+p*XW).toFixed(1)+'px)';
    evs.forEach(function(e){var h=tc>=e.a&&tc<=e.b; if(h!==e.hot){e.hot=h;e.el.classList.toggle('hot',h)}});
    var ph=t<REG?'idle':t<2?'reg':t<5?'boost':t<6?'yield':t<GL0?'boost2':t<GL1?'glitch':'sync';
    if(ph!==last.ph){cap.textContent=S.ph[ph];last.ph=ph}
    var ts=tc.toFixed(1); if(ts!==last.ts){tEl.textContent='t = '+ts+' '+S.s;last.ts=ts}
  }

  // ---- the loop: only on screen, only in a visible tab; degrades to ~30 fps on slow devices ----
  var RM=matchMedia('(prefers-reduced-motion: reduce)');
  var raf=0, seen=false, paused=false, t=0, lastT=0, ema=16, gap=0, lastW=0;
  function frame(now){
    raf=0; if(!lastT)lastT=now; var dt=Math.min(now-lastT,100); lastT=now;
    ema=ema*.9+dt*.1; gap=ema>34?33:0;                    // slow device -> write at ~30 fps
    t=(t+dt/1000*(t>=GL0&&t<GL1?K:1))%DUR;
    if(now-lastW>=gap){lastW=now;apply(t)}
    wake();
  }
  function wake(){ if(!raf&&seen&&!paused&&!RM.matches&&!document.hidden) raf=requestAnimationFrame(frame); }
  function stop(){ if(raf){cancelAnimationFrame(raf);raf=0} lastT=0; }

  btn.addEventListener('click',function(){
    paused=!paused; root.dataset.paused=paused?'1':'0';
    btn.setAttribute('aria-pressed',String(paused)); btn.textContent=paused?S.play:S.pause;
    if(paused)stop(); else wake();
  });
  new IntersectionObserver(function(es){
    seen=es[0].isIntersecting;
    if(seen){ if(sec&&!sec.dataset.live)sec.dataset.live='1'; wake(); } else stop();
  },{threshold:.2}).observe(root);
  document.addEventListener('visibilitychange',function(){ if(document.hidden)stop(); else wake(); });

  function mode(){
    if(RM.matches){                                       // static annotated schematic
      stop(); root.removeAttribute('data-live');
      root.dataset.reg='1'; root.dataset.boost='1'; root.dataset.glitch='1';
      cur.style.transform='translateX('+x(9.2).toFixed(1)+'px)';
      cap.textContent=S.stat; tEl.textContent='t = 9.2 '+S.s; btn.hidden=true;
    }else{
      root.dataset.live='1'; btn.hidden=false; paused=false; root.dataset.paused='0'; btn.setAttribute('aria-pressed','false'); btn.textContent=S.pause;
      t=0; last={}; renderEvents(); apply(0); wake();
    }
  }
  if(RM.addEventListener) RM.addEventListener('change',mode); else RM.addListener(mode);
  mode();
})();
