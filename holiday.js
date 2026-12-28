/* Domain OS: New Year look (snow and a hat on the mark). Added 28.12.2026, shows until 31.01.2027 and then does nothing.
   Put on every page and taken off again by release/holiday/site_step.py (add | remove). */
(function () {
  var now = new Date();
  if (now >= new Date(2027, 1, 1) || now < new Date(2026, 11, 1)) return;
  var D = document, R = D.documentElement, NS = 'http://www.w3.org/2000/svg', KEY = 'dos-snow';
  var ru = (R.lang || '').indexOf('ru') === 0;
  var still = matchMedia('(prefers-reduced-motion: reduce)');

  var css = D.createElement('style');
  css.textContent =
    '.brand{position:relative}' +
    '.brand .hny-hat{position:absolute;left:2px;top:50%;width:19px;height:16px;margin-top:-20px;transform:rotate(9deg);pointer-events:none;overflow:visible}' +
    '#hny-snow{position:fixed;inset:0;width:100%;height:100%;z-index:-1;pointer-events:none}' +
    '#hny-btn{position:fixed;right:14px;bottom:14px;z-index:16;width:34px;height:34px;padding:0;display:grid;place-items:center;cursor:pointer;' +
    'border:1px solid var(--line2,rgba(128,128,128,.4));border-radius:8px;background:var(--panel,#101013);color:var(--t1,#F4F4F5)}' +
    '#hny-btn[aria-pressed="false"]{color:var(--t4,#63636C)}' +
    '#hny-btn:focus-visible{outline:2px solid currentColor;outline-offset:2px}' +
    '#hny-btn svg{width:18px;height:18px}' +
    '@media(max-width:760px){#hny-btn{position:static;margin:16px}}' +   // on a phone it stands at the end of the page, not over the text
    '@media print{#hny-snow,#hny-btn,.hny-hat{display:none}}';
  D.head.appendChild(css);

  var brand = D.querySelector('header .brand');
  if (brand) {
    var hat = D.createElementNS(NS, 'svg');
    hat.setAttribute('viewBox', '0 0 66 54'); hat.setAttribute('class', 'hny-hat'); hat.setAttribute('aria-hidden', 'true');
    hat.innerHTML = '<path d="M10 40C12 22 22 6 36 5c12-1 20 7 22 19-6-6-10-7-13-5 5 7 7 14 7 21z" fill="#B3262E"/>' +
      '<g fill="#fff" stroke="#3F3F46" stroke-width="1.5"><rect x="5" y="37" width="52" height="12" rx="6"/><circle cx="58" cy="27" r="6.5"/></g>';
    brand.appendChild(hat);
  }
  if (still.matches) return;                       // the system asks for less motion: the hat only

  var on = true;
  try { on = localStorage.getItem(KEY) !== 'off'; } catch (e) {}
  var btn = D.createElement('button');
  btn.type = 'button'; btn.id = 'hny-btn';
  btn.innerHTML = '<svg viewBox="0 0 18 18" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" aria-hidden="true">' +
    '<path d="M9 1.5v15M2.5 5.25l13 7.5M2.5 12.75l13-7.5M7 3l2 2 2-2M7 15l2-2 2 2M2.8 7.9l2.7-.7-.7-2.7M15.2 10.1l-2.7.7.7 2.7M2.8 10.1l2.7.7-.7 2.7M15.2 7.9l-2.7-.7.7-2.7"/></svg>';
  btn.title = ru ? 'Снег: включить или выключить' : 'Snow: on or off';
  btn.setAttribute('aria-label', ru ? 'Снег' : 'Snow');
  D.body.appendChild(btn);

  var cv = null, g, W, H, flakes = [], raf = 0, last = 0, ink = '255,255,255', scale = 1;
  function flake(anywhere) {
    var z = Math.random();                         // 0 far, 1 near
    return { x: Math.random() * W, y: anywhere ? Math.random() * H : -12, z: z, r: 0.8 + z * 1.6, v: 14 + z * 26,
      a: 0.22 + z * 0.43, p: Math.random() * 6.28, s: z > 0.8 ? 4 + Math.random() * 3 : 0, t: Math.random() * 1.05 };
  }
  function size() {
    W = innerWidth; H = innerHeight; scale = Math.min(devicePixelRatio || 1, 1.5);
    cv.width = Math.round(W * scale); cv.height = Math.round(H * scale); g.setTransform(scale, 0, 0, scale, 0, 0);
    var n = Math.max(16, Math.min(60, Math.round(W * H / 26000)));
    while (flakes.length < n) flakes.push(flake(true));
    flakes.length = n;
  }
  function colour() { ink = R.getAttribute('data-theme') === 'light' ? '96,96,108' : '255,255,255'; }
  function frame(t) {
    raf = requestAnimationFrame(frame);
    if (t - last < 32) return;                     // about 30 pictures a second are enough for snow
    var dt = Math.min(0.1, (t - last) / 1000); last = t;
    g.clearRect(0, 0, W, H);
    for (var i = 0; i < flakes.length; i++) {
      var f = flakes[i];
      f.y += f.v * dt; f.p += dt * 0.6; f.x += Math.sin(f.p) * 9 * dt * (0.4 + f.z);
      if (f.y > H + 12) f = flakes[i] = flake(false);
      if (f.s) {
        g.strokeStyle = 'rgba(' + ink + ',' + f.a + ')'; g.lineWidth = 1; g.beginPath();
        for (var k = 0; k < 6; k++) {
          var w = f.t + f.p * 0.15 + k * 1.0472, cx = Math.cos(w), cy = Math.sin(w);
          g.moveTo(f.x, f.y); g.lineTo(f.x + cx * f.s, f.y + cy * f.s);
          var bx = f.x + cx * f.s * 0.6, by = f.y + cy * f.s * 0.6, q = f.s * 0.35;
          g.moveTo(bx + Math.cos(w + 0.9) * q, by + Math.sin(w + 0.9) * q); g.lineTo(bx, by);
          g.lineTo(bx + Math.cos(w - 0.9) * q, by + Math.sin(w - 0.9) * q);
        }
        g.stroke();
      } else { g.fillStyle = 'rgba(' + ink + ',' + f.a + ')'; g.beginPath(); g.arc(f.x, f.y, f.r, 0, 6.2832); g.fill(); }
    }
  }
  function run() {
    var go = on && !D.hidden && !still.matches;
    if (go && !cv) {
      cv = D.createElement('canvas'); cv.id = 'hny-snow'; cv.setAttribute('aria-hidden', 'true');
      g = cv.getContext('2d'); if (!g) { cv = null; return; }
      D.body.appendChild(cv); size();
    }
    if (go && !raf) { last = performance.now(); raf = requestAnimationFrame(frame); }
    if (!go && raf) { cancelAnimationFrame(raf); raf = 0; }
    if (cv) cv.style.display = on && !still.matches ? '' : 'none';
    btn.setAttribute('aria-pressed', on ? 'true' : 'false');
  }
  btn.addEventListener('click', function () { on = !on; try { localStorage.setItem(KEY, on ? 'on' : 'off'); } catch (e) {} run(); });
  addEventListener('resize', function () { if (cv) size(); });
  D.addEventListener('visibilitychange', run);
  if (still.addEventListener) still.addEventListener('change', run);
  new MutationObserver(colour).observe(R, { attributes: true, attributeFilter: ['data-theme'] });
  colour(); run();
})();
