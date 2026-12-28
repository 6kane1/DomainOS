#!/usr/bin/env python3
"""
The window test of Domain OS Setup: the real program on a real Windows, used the way a person uses it.

    window_test.py <lab folder of window_lab.py> <out folder> --lang en|ru [--full]

It moves the mouse, clicks the buttons, types the tester key and reads every text of every frame (DOS_UITRACE), from the
first PC check to Undo: a refused edition, install, options, check, archive, guide pages, Setup's own update, the test
channel, a damaged download, the update to a new test version, back to stable, Undo.

One rule runs through all of it: the window ALWAYS names the Domain OS version it is about. (24.12.2026: an update to a
test version named it nowhere, and the silent tests could not see that.)

It changes the Windows it runs on. It refuses to start anywhere but on a GitHub Actions runner, which is thrown away.
Only the standard library is used.
"""
import argparse, ctypes, glob, http.server, json, os, shutil, struct, subprocess, sys, threading, time, winreg, zlib
from ctypes import wintypes as w

for _o in (sys.stdout, sys.stderr): _o.reconfigure(encoding='utf-8', errors='replace')
if os.environ.get('GITHUB_ACTIONS') != 'true':
    sys.exit('Refused: this test installs and removes Domain OS. It runs only on a disposable GitHub Actions runner.')
ap = argparse.ArgumentParser()
ap.add_argument('lab'); ap.add_argument('out'); ap.add_argument('--lang', default='en', choices=['en', 'ru']); ap.add_argument('--full', action='store_true')
A = ap.parse_args()
LAB, OUT, RU = os.path.abspath(A.lab), os.path.abspath(A.out), A.lang == 'ru'
os.makedirs(OUT, exist_ok=True)
J = json.load(open(os.path.join(LAB, 'lab.json')))
BASE, NEXT, SETUP = J['base'], J['next'], J['setup']
TRACE = os.path.join(OUT, 'trace.json')
WORK = os.path.join(os.environ['SystemDrive'] + '\\', 'doslab'); os.makedirs(WORK, exist_ok=True)   # no spaces: --feed-file
STABLE, TEST = os.path.join(WORK, 'stable.signed'), os.path.join(WORK, 'test.signed')
COPY = os.path.join(os.environ['ProgramFiles'], 'Domain OS', 'Setup', 'DomainOS-Setup.exe')
DATA = os.path.join(os.environ['ProgramData'], 'Domain OS')
STAB, TST = ('стабильный', 'тестовый') if RU else ('stable', 'test')


def tr(ru, en): return ru if RU else en


# ---- Windows ---------------------------------------------------------------------------------------------------------
u32, g32, k32 = ctypes.WinDLL('user32', use_last_error=True), ctypes.WinDLL('gdi32'), ctypes.WinDLL('kernel32')
for f, a, r in ((u32.FindWindowW, [w.LPCWSTR, w.LPCWSTR], w.HWND), (u32.GetWindowRect, [w.HWND, ctypes.POINTER(w.RECT)], w.BOOL), (u32.ClientToScreen, [w.HWND, ctypes.POINTER(w.POINT)], w.BOOL),
                (u32.SetWindowPos, [w.HWND, w.HWND, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, w.UINT], w.BOOL), (u32.SetForegroundWindow, [w.HWND], w.BOOL),
                (u32.PostMessageW, [w.HWND, w.UINT, w.WPARAM, w.LPARAM], w.BOOL), (u32.GetDC, [w.HWND], w.HDC), (u32.ReleaseDC, [w.HWND, w.HDC], ctypes.c_int),
                (g32.CreateCompatibleDC, [w.HDC], w.HDC), (g32.CreateCompatibleBitmap, [w.HDC, ctypes.c_int, ctypes.c_int], w.HBITMAP), (g32.SelectObject, [w.HDC, w.HGDIOBJ], w.HGDIOBJ),
                (g32.BitBlt, [w.HDC, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, w.HDC, ctypes.c_int, ctypes.c_int, w.DWORD], w.BOOL), (g32.DeleteObject, [w.HGDIOBJ], w.BOOL),
                (g32.DeleteDC, [w.HDC], w.BOOL), (g32.GetDIBits, [w.HDC, w.HBITMAP, w.UINT, w.UINT, ctypes.c_void_p, ctypes.c_void_p, w.UINT], ctypes.c_int),
                (u32.SetProcessDpiAwarenessContext, [ctypes.c_void_p], w.BOOL)):
    f.argtypes, f.restype = a, r
u32.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))


class KEYBDINPUT(ctypes.Structure): _fields_ = [('vk', w.WORD), ('scan', w.WORD), ('flags', w.DWORD), ('time', w.DWORD), ('extra', ctypes.c_size_t)]
class INPUT(ctypes.Structure): _fields_ = [('type', w.DWORD), ('ki', KEYBDINPUT), ('pad', ctypes.c_ubyte * 8)]


def type_text(s):
    for c in s:
        for up in (0, 2):
            i = INPUT(1, KEYBDINPUT(0, ord(c), 4 | up, 0, 0))
            u32.SendInput(1, ctypes.byref(i), ctypes.sizeof(INPUT))
        time.sleep(0.02)


def hwnd(): return u32.FindWindowW('DomainOSSetup', None)


def shot(name):
    h = hwnd()
    if not h: return
    r = w.RECT(); u32.GetWindowRect(h, ctypes.byref(r)); W, H = r.right - r.left, r.bottom - r.top
    if W < 10 or H < 10: return
    s = u32.GetDC(None); m = g32.CreateCompatibleDC(s); b = g32.CreateCompatibleBitmap(s, W, H); old = g32.SelectObject(m, b)
    g32.BitBlt(m, 0, 0, W, H, s, r.left, r.top, 0x00CC0020)
    head = struct.pack('<IiiHHIIiiII', 40, W, -H, 1, 32, 0, 0, 0, 0, 0, 0); hb = ctypes.create_string_buffer(head, 40); buf = ctypes.create_string_buffer(W * H * 4)
    g32.SelectObject(m, old); g32.GetDIBits(m, b, 0, H, buf, hb, 0); g32.DeleteObject(b); g32.DeleteDC(m); u32.ReleaseDC(None, s)
    px = bytearray(buf.raw); rgb = bytearray(W * H * 3); rgb[0::3], rgb[1::3], rgb[2::3] = px[2::4], px[1::4], px[0::4]
    raw = b''.join(b'\0' + bytes(rgb[y * W * 3:(y + 1) * W * 3]) for y in range(H))
    ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    shot.n += 1
    open(os.path.join(OUT, f'{shot.n:02d}-{name}.png'), 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 2, 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw, 6)) + ch(b'IEND', b''))
shot.n = 0

CV = r'SOFTWARE\Microsoft\Windows NT\CurrentVersion'


def reg(path, name, root=winreg.HKEY_LOCAL_MACHINE):
    try:
        with winreg.OpenKey(root, path) as k: return str(winreg.QueryValueEx(k, name)[0])
    except OSError: return ''


def label(edition='Professional'):   # the runner is a Windows Server: labelled as Windows 11 Pro 25H2, as in RoundTrip.ps1
    with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, CV, 0, winreg.KEY_SET_VALUE) as k:
        for n, v in (('EditionID', edition), ('DisplayVersion', '25H2'), ('CurrentBuild', '26200'), ('CurrentBuildNumber', '26200')): winreg.SetValueEx(k, n, 0, winreg.REG_SZ, v)


pro = threading.Event(); pro.set()   # Windows' licensing writes EditionID back after a while
def keep_label():
    while True:
        if pro.is_set(): label()
        time.sleep(2)


# ---- the download server: "GitHub" on this PC ------------------------------------------------------------------------
class Web(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/api/1':   # as the GitHub API: the token is needed, the file is at another address
            if self.headers.get('Authorization') != 'Bearer lab_token_0000000000': self.send_error(401); return
            self.send_response(302); self.send_header('Location', 'http://127.0.0.1:8765/sealed/1'); self.end_headers(); return
        f = {'/sealed/1': 'api/1', '/files/next.exe': 'files/next.exe'}.get(self.path)
        if not f: self.send_error(404); return
        if self.path == '/sealed/1' and self.headers.get('Authorization'): Web.leak = True   # the token must stay with the API
        data = open(os.path.join(LAB, f), 'rb').read()
        self.send_response(200); self.send_header('Content-Length', str(len(data))); self.end_headers()
        for i in range(0, len(data), 1 << 20): self.wfile.write(data[i:i + (1 << 20)]); time.sleep(0.12)   # slow enough to see the download page
    def log_message(self, *a): pass
Web.leak = False


# ---- the window ------------------------------------------------------------------------------------------------------
class Stop(Exception): pass
results, t0, now_step = [], time.time(), ['start']


def log(s):
    line = f'{time.time() - t0:7.1f}  {s}'; print(line, flush=True); open(os.path.join(OUT, 'window-test.log'), 'a', encoding='utf-8').write(line + '\n')


def check(ok, what, extra=''):
    results.append((bool(ok), now_step[0], what, extra)); log(('ok    ' if ok else 'FAIL  ') + what + (f' | {extra}' if extra and not ok else ''))
    if not ok: shot('FAIL')
    return ok


class Setup:
    must = None     # these versions must be readable in every frame (set by the steps)
    seen, missing = 0, {}
    after_click = None   # 'wait': `must` counts from the second working frame on. Setup writes busy after it has drawn, so the
                         # frame of the click is the old page with busy = true; exactly that one is left out
    p = None

    def start(self, exe, *args):
        if os.path.exists(TRACE): os.remove(TRACE)
        self.last = None
        self.p = subprocess.Popen([exe, *args, '--lang', A.lang, '--feed-file', STABLE, '--test-feed-file', TEST], env=dict(os.environ, DOS_UITRACE=TRACE))
        self.ready()

    def ready(self, sec=60):
        self.wait(lambda s: hwnd() and s['texts'], sec, 'the window opens'); time.sleep(0.5)
        self.front()

    def front(self):
        h = hwnd()
        u32.SetWindowPos(h, w.HWND(-1), 60, 20, 0, 0, 1); u32.SetForegroundWindow(h); time.sleep(0.3)

    def read(self):
        for _ in range(40):
            try: s = json.load(open(TRACE, encoding='utf-8')); break
            except (OSError, ValueError): time.sleep(0.05)
        else: return {'n': -1, 'texts': [], 'hits': [], 'tab': -1, 'page': -1, 'busy': False, 'work': True, 'still': False, 'setup': ''}
        if s['n'] != self.last:
            self.last = s['n']; Setup.seen += 1
            all_ = '\n'.join(s['texts'])
            skip = self.after_click == 'wait'
            if skip and s['busy']: self.after_click = None
            for v in (self.must or ()) if not skip else ():
                if v not in all_: self.missing.setdefault((now_step[0], v, s['tab'], s['page']), s['texts'][:12])
        return s

    def wait(self, pred, sec, what):
        end = time.time() + sec
        while time.time() < end:
            s = self.read()
            if s['n'] >= 0 and pred(s): return s
            time.sleep(0.1)
        s = self.read(); shot('timeout')
        check(False, f'{what} (waited {sec} s)', f"tab {s['tab']} page {s['page']} texts {s['texts'][:40]} on {[h['id'] for h in s['hits'] if h['on']]}")
        raise Stop(what)

    @staticmethod
    def on(s, id_): return next((h for h in s['hits'] if h['id'] == id_ and h['on']), None)

    def click(self, id_, sec=20, settle=0.45):
        self.wait(lambda s: self.on(s, id_) and s['still'], sec, f'the control "{id_}" can be pressed')
        time.sleep(0.25); s = self.read(); h = self.on(s, id_)
        if not h: h = self.on(self.wait(lambda s: self.on(s, id_), 5, f'the control "{id_}" stays'), id_)
        pt = w.POINT(int(h['x']), int(h['y'])); u32.ClientToScreen(hwnd(), ctypes.byref(pt))
        u32.SetCursorPos(pt.x - 3, pt.y); time.sleep(0.06); u32.SetCursorPos(pt.x, pt.y); time.sleep(0.12)
        u32.mouse_event(2, 0, 0, 0, 0); time.sleep(0.07); u32.mouse_event(4, 0, 0, 0, 0); time.sleep(settle)

    def text(self, t, sec=20, what=None): return self.wait(lambda s: t in '\n'.join(s['texts']), sec, what or f'"{t}" is on the page')
    def has(self, t): return t in '\n'.join(self.read()['texts'])
    def idle(self, sec=120): return self.wait(lambda s: not s['work'] and not s['busy'], sec, 'Setup is ready for the next step')

    def gone(self, sec=20):
        try: self.p.wait(sec); return True
        except subprocess.TimeoutExpired: return False

    def close(self):
        if hwnd(): u32.PostMessageW(hwnd(), 0x10, 0, 0)
        if not self.gone(): self.kill()

    def kill(self):   # both names: after its own update Setup still runs as DomainOS-Setup-new.exe
        for n in ('DomainOS-Setup.exe', 'DomainOS-Setup-new.exe'): subprocess.run(['taskkill', '/F', '/IM', n], capture_output=True)
        time.sleep(1)


S = Setup()
TABS = {'options': 0, 'check': 1, 'update': 2, 'undo': 3}


def tab(name):
    if S.read()['tab'] != TABS[name]: S.click(f'tab{TABS[name]}')
    S.wait(lambda s: s['tab'] == TABS[name], 10, f'the tab {name} opens')


def step(name, must=None):
    now_step[0] = name; S.must = must; log(f'== {name}')


def feed(stable, test): shutil.copy(os.path.join(LAB, stable + '.signed'), STABLE); shutil.copy(os.path.join(LAB, test + '.signed'), TEST)


def installed(): 
    try: last = [l for l in open(os.path.join(DATA, 'history.log'), encoding='utf-8-sig').read().splitlines() if l.strip()][-1].split()
    except (OSError, IndexError): return ''
    return last[3] if len(last) > 3 and last[2] == 'applied' else '(' + ' '.join(last[2:4]) + ')'


def follow_install(version, channel, extra=()):
    """From the first change to "Done": the version stands on the page the whole time."""
    S.must = (version, channel, *extra)
    S.wait(lambda s: s['tab'] == 0 and s['page'] == 2, 120, 'the install begins'); time.sleep(3); shot('install')
    time.sleep(20); shot('install-later')
    s = S.wait(lambda s: s['tab'] == 0 and s['page'] in (3, 4), 25 * 60, 'the install ends'); time.sleep(1.5); shot('installed')
    s = S.read(); check(s['page'] == 3, f'Domain OS {version} is installed', str(s['texts'][:30]))
    if s['page'] != 3: raise Stop('install')
    check(any(f'Domain OS {version} ({channel})' in t for t in s['texts'] if len(t) > 40), f'the page "Done" says that {version} ({channel}) is installed', str(s['texts']))
    check(S.on(s, 'restart') and S.on(s, 'later') and S.on(s, 'log'), 'Done: Restart now, Later and Log can be pressed')
    check(installed() == version, f'history.log says {version}', installed())
    check(reg(r'SOFTWARE\Domain OS\Setup', 'Version') == version, 'the registry holds the same version')
    check(reg(r'SOFTWARE\Domain OS\Setup', 'Channel') == ('test' if channel == TST else 'stable'), 'the registry holds the channel')


def later_and_reopen(version, channel):
    S.click('later'); check(S.gone(), '"Later" closes the window'); S.kill()
    q = subprocess.run(['schtasks', '/Query', '/TN', r'\Domain OS\Domain OS Setup check'], capture_output=True)
    check(q.returncode == 0, 'the check after the restart is scheduled')
    S.must = None
    S.start(COPY, '--after'); S.must = (version, channel)   # what the task runs at the next sign-in
    S.wait(lambda s: s['tab'] == 1, 20, 'after the restart Setup opens with the check')
    S.idle(8 * 60); time.sleep(1); shot('after-restart')
    s = S.read(); check(any(h['id'] == 'a0' for h in s['hits']), 'the check gave a result', str(s['texts'][:30]))
    c = json.load(open(os.path.join(DATA, 'Setup', 'check.json'), encoding='utf-8-sig'))
    log('      check: ' + ' '.join(f"{k} {v}" for k, v in c['count'].items()))
    for r in c['results']:
        if r['status'] == 'FAIL': log(f"      check FAIL {r['area']}: {r['what']} (expected {r.get('expected')}, is {r.get('actual')})")
        elif r['status'] == 'WARN' or r['area'] == 'Hardware and stability': log(f"      check {r['status']} {r['area']}: {r['what']} | {str(r.get('actual'))[:220]}")
    check(S.has(f'Domain OS {version} ({channel})'), f'the Check tab names {version} ({channel})')


AGAIN = tr('Установить снова', 'Install again')


def fresh_to_summary():
    S.start(os.path.join(LAB, 'DomainOS-Setup.exe')); S.must = (BASE, STAB)
    S.wait(lambda s: s['page'] == 0 and S.on(s, 'next'), 90, 'the PC check says that Domain OS can be installed'); S.idle()


def run():
    feed('stable', 'test')
    step('1 PC check and options'); fresh_to_summary(); shot('pc-check')
    n = sum(h['id'][0] == 'c' and h['id'][1:].isdigit() for h in S.read()['hits']); check(n >= 6, f'the PC check has its rows ({n})')
    for i in range(n): S.click(f'c{i}', settle=0.3)
    S.click('again'); S.idle(); S.click('next'); S.wait(lambda s: s['page'] == 1, 10, 'the options open'); time.sleep(1)
    S.click('p0'); cards = sum(h['id'][0] == 'p' and h['id'][1:].isdigit() for h in S.read()['hits']) - 1; check(cards >= 3, f'question cards: {cards}'); opts = 0
    for c in range(cards):
        s = S.read(); shot(f'card-{c + 1}') if c in (0, cards - 1) else None
        ids = sorted({h['id'] for h in s['hits'] if h['id'][0] == 't' and h['id'][1:].isdigit() and h['on']}, key=lambda x: int(x[1:]))
        for t in ids: S.click(t, settle=0.2); S.click(t, settle=0.2); opts += 1   # off and on again (or the other way round)
        if ids:
            S.click('i' + ids[0][1:]); s = S.read(); check(len(s['texts']) > 12, f'card {c + 1}: "i" shows the changes'); S.click('i' + ids[0][1:])
        if c == 1: S.click('cback'); S.click('cnext')
        S.click('cnext')
    check(opts >= 10, f'options pressed: {opts}'); shot('summary')
    S.click('s0'); S.click('skip'); S.wait(lambda s: S.on(s, 'install'), 10, 'the summary comes back')

    step('2 a Windows edition that is not supported', (BASE,)); pro.clear(); time.sleep(2.2); label('Core'); S.click('install')
    s = S.wait(lambda s: s['page'] in (3, 4), 180, 'the install stops'); time.sleep(1); shot('halted')
    check(s['page'] == 4, 'the wrong edition stops the install'); check(S.has(tr('Нужна Windows Pro', 'Windows Pro is needed')), 'the page says why')
    check(not os.path.exists(os.path.join(DATA, 'Undo', 'state.json')), 'nothing was changed'); check(not S.on(S.read(), 'again'), 'the wrong edition: no "Install again"')
    S.click('close'); check(S.gone(), '"Close" closes the window'); S.kill(); pro.set(); time.sleep(2.5)

    step('3 the first install', (BASE, STAB)); fresh_to_summary(); S.click('next'); time.sleep(1); S.click('skip'); S.click('install'); follow_install(BASE, STAB)
    S.click('log'); time.sleep(2); subprocess.run(['taskkill', '/F', '/IM', 'notepad.exe'], capture_output=True); S.front()
    later_and_reopen(BASE, STAB)

    step('4 the Check tab', (BASE, STAB))
    S.click('a0'); s = S.read(); shot('check-area'); S.click('run'); S.idle(8 * 60); check(S.on(S.read(), 'run'), 'Check runs again')
    desk = os.path.join(os.environ['USERPROFILE'], 'Desktop'); S.click('zip'); S.idle(5 * 60)
    z = glob.glob(os.path.join(desk, '*.zip')); check(z, 'the archive is on the desktop'); shot('archive')
    if z:
        import zipfile
        body = b''.join(zipfile.ZipFile(z[-1]).read(n) for n in zipfile.ZipFile(z[-1]).namelist())
        for who in (os.environ['COMPUTERNAME'],): check(who.encode() not in body and who.encode('utf-16-le') not in body, 'the archive does not name this PC')
    guide = os.path.join(os.environ['LOCALAPPDATA'], 'Domain OS', 'Guide')
    for b, f in (('whatsnew', 'whats-new.html'), ('drivers', 'guide.html')): S.click(b); S.idle(4 * 60); check(os.path.exists(os.path.join(guide, f)), f'{f} is made'); S.front()
    if A.full: S.click('full'); S.idle(40 * 60); check(S.on(S.read(), 'full'), 'the full check ends'); shot('full-check')

    step('5 changed options', (BASE, STAB)); tab('options'); S.idle(); check(S.read()['page'] == 1, 'the Options tab opens the options'); S.click('p0'); s = S.read()
    t = next(h['id'] for h in s['hits'] if h['id'][0] == 't' and h['id'][1:].isdigit() and h['on'])
    S.click(t); S.click('skip'); time.sleep(0.8); s = S.read(); check(S.on(s, 'install') and S.on(s, 'reset'), 'a changed option can be applied or reverted'); shot('changed')
    S.click('reset'); time.sleep(0.5); s = S.read(); check(not S.on(s, 'reset') and S.on(s, 'install') and S.has(AGAIN), 'Revert leaves nothing to apply, "Install again" is there'); shot('again')
    S.click('p0'); S.click(t); S.click('skip'); S.click('install'); follow_install(BASE, STAB); later_and_reopen(BASE, STAB)

    step('5b a lost setting and "Install again"', (BASE, STAB)); tab('check'); S.idle()
    DO = r'SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; check(reg(DO, 'DODownloadMode') == '0', 'the setting is there')
    with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, DO, 0, winreg.KEY_SET_VALUE) as k: winreg.DeleteValue(k, 'DODownloadMode')
    before = open(os.path.join(DATA, 'Undo', 'state.original.json'), 'rb').read()
    sysmain = lambda: subprocess.run(['sc', 'query', 'SysMain'], capture_output=True, text=True).stdout
    ran = 'RUNNING' in sysmain(); log(f'      SysMain runs here: {ran}')
    if ran: subprocess.run(['sc', 'config', 'SysMain', 'start=', 'disabled'], capture_output=True); subprocess.run(['net', 'stop', 'SysMain'], capture_output=True); check('RUNNING' not in sysmain(), 'SysMain is switched off like another tweak does it')
    S.click('run'); S.idle(8 * 60); S.wait(lambda s: S.on(s, 'reinstall'), 10, 'the lost setting is found and "Install again" is offered'); shot('check-again')
    S.click('reinstall'); S.wait(lambda s: s['tab'] == 0 and s['page'] == 1 and S.on(s, 'install'), 10, 'it leads to the summary'); time.sleep(0.8); S.click('install'); follow_install(BASE, STAB)
    check(reg(DO, 'DODownloadMode') == '0', 'the setting is back'); check(not ran or 'RUNNING' in sysmain(), 'SysMain runs again without a restart', sysmain()); check(open(os.path.join(DATA, 'Undo', 'state.original.json'), 'rb').read() == before, 'the saved original state is the same'); later_and_reopen(BASE, STAB)

    step('6 Setup updates itself', (BASE, STAB)); feed('stable-setup', 'test'); tab('update'); S.idle()
    if S.on(S.read(), 'ask'): S.click('ask'); S.idle()
    S.text(NEXT, 20, 'the new Setup is offered'); shot('setup-offer'); S.must = None; old = S.p; S.click('go')
    S.wait(lambda s: s['setup'] == NEXT, 90, 'the new Setup starts by itself'); time.sleep(1); S.front(); S.wait(lambda s: not s['work'] and not s['busy'] and s['tab'] == 2, 60, 'the new Setup is in place'); shot('setup-new')
    check(S.has(BASE) and S.has(STAB), 'Domain OS stays the same version, the language too', str(S.read()['texts'][:20])); check(installed() == BASE, 'nothing was installed again'); old.wait(20)
    S.kill(); feed('stable', 'test'); S.start(COPY); S.must = (BASE, STAB); check(S.read()['setup'] == NEXT, 'the copy in Program Files is the new Setup')

    step('7 the tester key', (BASE, STAB)); tab('update'); S.idle(); shot('up-to-date'); check(not S.has(NEXT) or S.read()['setup'] == NEXT, 'without a key no test version is offered')
    S.click('keyopen'); type_text(J['wrong']); time.sleep(0.5); S.click('keysave'); S.text(tr('Ключ не открывает', 'does not open'), 20, 'a wrong key is refused'); shot('wrong-key')
    check(not reg(r'Software\DomainScheduler', 'TesterKey', winreg.HKEY_CURRENT_USER), 'the wrong key is not saved')
    S.click('keyno'); S.click('keyopen'); type_text(J['key']); time.sleep(0.5); S.click('keysave'); S.wait(lambda s: S.on(s, 'go') and not s['work'], 40, 'the right key offers the test version')
    check(S.has(f'Domain OS {NEXT}'), f'the Update tab offers Domain OS {NEXT}'); shot('test-offer')
    S.click('un0'); S.click('chstable'); S.idle(); check(not S.on(S.read(), 'go'), 'Stable: nothing to install')

    step('8 a damaged download', (BASE,)); feed('stable', 'test-damaged'); S.click('chtest'); S.wait(lambda s: S.on(s, 'go') and not s['work'], 40, 'the test version is offered'); S.click('go')
    S.text('SHA-256 ' + tr('не совпал', 'does not match'), 90, 'the damaged file is refused'); S.idle(); shot('damaged'); check(S.has(tr('Ничего не изменено', 'Nothing was changed')), 'the page says that nothing was changed'); check(installed() == BASE, 'nothing was installed')

    step('9 the update to a test version', (BASE,)); feed('stable', 'test'); tab('update'); S.click('chstable'); S.idle(); S.click('chtest'); S.wait(lambda s: S.on(s, 'go') and not s['work'], 40, 'the test version is offered')
    S.after_click = 'wait'; S.click('go', settle=0.05); S.must = (f'Domain OS {BASE} > {NEXT} ({TST})',)   # from the first byte on
    S.wait(lambda s: s['busy'], 10, 'the download begins'); time.sleep(1.2); shot('download'); check(S.has(f'Domain OS {NEXT} ({TST})'), 'the download page names the version')
    S.after_click = None; S.must = (NEXT, TST); follow_install(NEXT, TST); later_and_reopen(NEXT, TST); check(not Web.leak, 'the download token went to the API only')
    for t in ('options', 'update', 'undo', 'check'): tab(t); time.sleep(0.8); shot('test-' + t); check(S.has(f'Domain OS {NEXT} ({TST})'), f'the tab {t} names {NEXT} ({TST})')

    step('10 back to stable', (NEXT, )); tab('update'); S.click('chstable'); S.wait(lambda s: S.on(s, 'go') and not s['work'], 40, 'the stable version is offered'); shot('switch'); check(S.has(BASE), f'{BASE} is offered over {NEXT}')
    S.must = None; S.click('go'); follow_install(BASE, STAB); later_and_reopen(BASE, STAB)

    step('11 Undo', (BASE,)); tab('undo'); check(not S.on(S.read(), 'undo'), 'Undo waits for the tick'); S.click('ack'); S.click('undo'); S.wait(lambda s: s['busy'], 10, 'Undo begins'); time.sleep(4); shot('undo'); S.must = None
    S.wait(lambda s: not s['busy'], 20 * 60, 'Undo ends'); time.sleep(1); s = S.read(); shot('undone'); check(S.has(tr('Windows как была', 'Windows as it was')), 'everything came back', str(s['texts'][:30]))
    check(S.on(s, 'restart') and S.on(s, 'log'), 'Undo: Restart now and Open the log can be pressed'); check(glob.glob(os.path.join(desk, 'Domain OS undo log.txt')), 'the log is on the desktop'); S.close()


def main():
    threading.Thread(target=http.server.ThreadingHTTPServer(('127.0.0.1', 8765), Web).serve_forever, daemon=True).start()
    threading.Thread(target=keep_label, daemon=True).start(); time.sleep(1)
    subprocess.run(['powershell', '-NoProfile', '-Command', 'Set-DisplayResolution -Width 1920 -Height 1080 -Force'], capture_output=True)
    try: run()
    except Stop as e: log(f'stopped: {e}')
    except Exception as e: import traceback; check(False, f'the test itself failed: {e!r}', traceback.format_exc()[-900:])
    finally:
        S.kill()
        for f in ('Logs', 'Setup'): shutil.copytree(os.path.join(DATA, f), os.path.join(OUT, f), dirs_exist_ok=True) if os.path.isdir(os.path.join(DATA, f)) else None
    for (st, v, tb, pg), texts in S.missing.items(): results.append((False, st, f'a frame without "{v}" (tab {tb}, page {pg})', str(texts)))
    bad = [r for r in results if not r[0]]; done = any(r[1].startswith('11') and 'log is on the desktop' in r[2] for r in results)
    md = [f'## Domain OS Setup window, {A.lang}: {len(results) - len(bad)} passed, {len(bad)} failed, {S.seen} frames read, {(time.time() - t0) / 60:.0f} min', '']
    if not done: md.append('**The test did not reach its end.**\n')
    for ok, st, what, extra in results: md.append(f"- {'ok' if ok else '**FAIL**'} {st}: {what}" + (f'\n  `{extra[:700]}`' if extra and not ok else ''))
    t = '\n'.join(md); open(os.path.join(OUT, 'window-test.md'), 'w', encoding='utf-8').write(t); print(t)
    if os.environ.get('GITHUB_STEP_SUMMARY'): open(os.environ['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8').write(t + '\n')
    sys.exit(1 if bad or not done else 0)


if __name__ == '__main__': main()
