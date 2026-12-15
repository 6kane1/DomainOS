// Domain OS knowledge base: theme (the site's own setting), and the search box over kb/search-<lang>.json.
// A separate file, so the pages need no inline script (the site's Content-Security-Policy allows 'self').
(function () {
  try { var t = localStorage.getItem('dos-ref-theme'); document.documentElement.dataset.theme = t === 'light' ? 'light' : 'dark'; }
  catch (e) { document.documentElement.dataset.theme = 'dark'; }
  function ready(f) { if (document.readyState !== 'loading') f(); else document.addEventListener('DOMContentLoaded', f); }
  ready(function () {
    var th = document.getElementById('theme');
    if (th) {
      var sync = function () { var l = document.documentElement.dataset.theme === 'light'; th.setAttribute('aria-pressed', l ? 'true' : 'false'); };
      sync();
      th.addEventListener('click', function () {
        var n = document.documentElement.dataset.theme === 'light' ? 'dark' : 'light';
        document.documentElement.dataset.theme = n; try { localStorage.setItem('dos-ref-theme', n); } catch (e) {} sync();
      });
    }
    var q = document.getElementById('kb-q'), box = document.getElementById('kb-res');
    if (!q || !box) return;
    var lang = q.getAttribute('data-lang') || 'en', root = q.getAttribute('data-root') || '';
    var me = document.currentScript, idx = null, sel = -1;
    var src = document.querySelector('script[src$="kb/kb.js"]').getAttribute('src').replace(/kb\.js$/, 'search-' + lang + '.json');
    function load(cb) {
      if (idx) return cb();
      fetch(src).then(function (r) { return r.json(); }).then(function (j) { idx = j; cb(); }).catch(function () { idx = []; cb(); });
    }
    function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
    function run() {
      var v = q.value.trim().toLowerCase();
      if (v.length < 2) { box.hidden = true; return; }
      load(function () {
        var words = v.split(/\s+/), hits = [];
        idx.forEach(function (a) {
          var t = a.t.toLowerCase(), all = t + ' ' + a.s.toLowerCase() + ' ' + a.k.toLowerCase(), score = 0;
          for (var i = 0; i < words.length; i++) { if (all.indexOf(words[i]) < 0) return; score += t.indexOf(words[i]) >= 0 ? 2 : 1; }
          hits.push([score, a]);
        });
        hits.sort(function (x, y) { return y[0] - x[0] || x[1].t.localeCompare(y[1].t); });
        hits = hits.slice(0, 30); sel = -1;
        box.innerHTML = hits.length ? hits.map(function (h) { var a = h[1];
          return '<a href="' + esc(root + a.u) + '"><small>' + esc(a.c) + '</small><b>' + esc(a.t) + '</b>' + esc(a.s) + '</a>'; }).join('')
          : '<p>' + (lang === 'ru' ? 'Ничего не найдено' : 'Nothing found') + '</p>';
        box.hidden = false;
      });
    }
    q.addEventListener('input', run);
    q.addEventListener('keydown', function (e) {
      var links = box.querySelectorAll('a');
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault(); if (!links.length) return;
        sel = (sel + (e.key === 'ArrowDown' ? 1 : -1) + links.length) % links.length;
        links.forEach(function (l, i) { l.classList.toggle('on', i === sel); }); links[sel].scrollIntoView({ block: 'nearest' });
      } else if (e.key === 'Enter' && links.length) { location.href = links[sel < 0 ? 0 : sel].getAttribute('href'); }
      else if (e.key === 'Escape') { box.hidden = true; }
    });
    document.addEventListener('click', function (e) { if (!box.contains(e.target) && e.target !== q) box.hidden = true; });
  });
})();
