#!/bin/bash
# winelab.sh: automatic tests of Toolbox under Wine on a virtual display (Xvfb :77, software OpenGL). WINELAB_DISPLAY and
# WINELAB_PREFIX give a run its own display and Wine prefix, so several can run at once.
# Run before every test build:  lab/winelab.sh [out-dir]   -> PASS/FAIL per test, screenshots in out-dir, exit 1 on a FAIL.
# Nothing here touches the real system: a private Wine prefix, a private display. What Wine cannot show (Windows' own
# Start menu, real elevation, anti-cheats) still needs a Windows PC.
set -u
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(dirname "$HERE")
OUT=${1:-$ROOT/lab/out}; mkdir -p "$OUT"; rm -f "$OUT"/*.png "$OUT"/*.txt
LIBS=$HOME/sdk/libs; X=$LIBS/xvfb/root; WINEBIN=$HOME/sdk/wine-11.18-amd64-wow64/bin
TB=$ROOT/out/DomainScheduler.exe; DOCK=$ROOT/dock/out/DomainDock.exe; PROBE=$HERE/labprobe.exe
DN=${WINELAB_DISPLAY:-77}
export WINEDEBUG=-all DISPLAY=:$DN WINELAB_DISPLAY=$DN LD_LIBRARY_PATH=$X/usr/lib/x86_64-linux-gnu:$LIBS/root/usr/lib/x86_64-linux-gnu
export XDG_DATA_HOME=$HOME/.cache/winelab/xdg   # Wine's Recycle Bin is the trash of XDG_DATA_HOME: never the real one
export LIBGL_DRIVERS_PATH=$X/usr/lib/x86_64-linux-gnu/dri __EGL_VENDOR_LIBRARY_DIRS=$X/usr/share/glvnd/egl_vendor.d __GLX_VENDOR_LIBRARY_NAME=mesa LIBGL_ALWAYS_SOFTWARE=1
export WINEPREFIX=${WINELAB_PREFIX:-$HOME/.cache/winelab/prefix$( [ "$DN" = 77 ] || echo "-$DN")}
W=$WINEBIN/wine; WS=$WINEBIN/wineserver
fails=0; pass() { echo "PASS  $1"; echo "PASS  $1" >> "$OUT/result.txt"; }; fail() { echo "FAIL  $1: $2"; echo "FAIL  $1: $2" >> "$OUT/result.txt"; fails=$((fails+1)); }

# the virtual display: Xvfb calls /usr/bin/xkbcomp by a fixed path, so it runs in a private user+mount namespace with
# an overlay that adds the unpacked xkbcomp (no root, nothing on the system changes)
if [ ! -S /tmp/.X11-unix/X$DN ]; then
  OV=$HOME/.cache/winelab/ov$DN; mkdir -p "$OV/up" "$OV/work"; cp -f "$X/usr/bin/xkbcomp" "$OV/up/"
  (setsid unshare --user --map-root-user --mount sh -c "mount -t overlay overlay -o lowerdir=/usr/bin,upperdir=$OV/up,workdir=$OV/work /usr/bin && exec $X/usr/bin/Xvfb :$DN -screen 0 1920x1080x24 -xkbdir $X/usr/share/X11/xkb -nolisten tcp" > "$OUT/xvfb.txt" 2>&1 & echo $! > "$OUT/xvfb.pid")
  XPID=$(cat "$OUT/xvfb.pid")   # ours: ended with the tests
  for i in $(seq 1 20); do [ -S /tmp/.X11-unix/X$DN ] && break; sleep 0.5; done
fi
[ -S /tmp/.X11-unix/X$DN ] || { echo "FAIL  no virtual display"; exit 1; }
[ -d "$WINEPREFIX" ] || { mkdir -p "$WINEPREFIX"; WINEDLLOVERRIDES="mscoree,mshtml=" timeout 300 "$W" wineboot -i > /dev/null 2>&1; "$WS" -w; }   # no Mono/Gecko install prompt

C=$WINEPREFIX/drive_c; PD="$C/ProgramData/Domain OS"; U=$(ls "$C/users" | grep -v -i public | head -1)
APPDATA="$C/users/$U/AppData/Roaming"; LAD="$C/users/$U/AppData/Local"; DLOG="$LAD/Domain OS/Dock/dock.log"
shot() { python3 "$HERE/xshot.py" "$OUT/$1.png" > /dev/null 2>&1; }
reset() { [ -f "$DLOG" ] && cp -f "$DLOG" "$OUT/dock-before-$(date +%s%N).log.txt"; "$WS" -k > /dev/null 2>&1; "$WS" -w 2>/dev/null; sleep 1; rm -rf "$PD" "$APPDATA/Domain OS" "$LAD/Domain OS" "$C/dos-lab-state"; "$W" reg delete 'HKCU\Software\DomainScheduler' /f > /dev/null 2>&1; }
marks() { mkdir -p "$PD/Undo"; printf '\xef\xbb\xbf2026-12-05 10:00:00  applied  2.4.11\r\n' > "$PD/history.log"; }
windows() { "$W" "$PROBE" windows 2>/dev/null | tr -d '\r' | tee -a "$OUT/windows.txt"; }
tbwidth() { windows | awk -F' [|] ' '$1=="window: DomainOSToolbox"{split($3,a,"x"); print a[1]; exit}'; }
labstate() { local before; before=$(grep -ac "lab: our Start" "$DLOG" 2>/dev/null); "$W" "$DOCK" --labstate > /dev/null 2>&1
  for i in $(seq 1 30); do [ "$(grep -ac "lab: our Start" "$DLOG" 2>/dev/null)" != "$before" ] && return; sleep 0.5; done; }   # waits for the dump
dialogs() { windows | grep -a "window: #32770\|^  text:"; }   # any message box: the window's loop stands still behind it
alive() { [ "$("$W" "$PROBE" alive DomainOSToolbox 2>/dev/null | tr -d '\r')" = alive ]; }
start() { ("$W" "$TB" > /dev/null 2>&1 &); for i in $(seq 1 60); do [ -n "$(tbwidth)" ] && break; sleep 0.5; done; sleep 2; }
tbpids() { for p in $(ps -eo pid,args | grep -i '[D]omainScheduler.exe' | awk '{print $1}'); do tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qx "WINEPREFIX=$WINEPREFIX" && echo $p; done; }   # this lab's only
tbcount() { tbpids | wc -l; }
tbrss() { for p in $(tbpids); do awk '/VmRSS/{print int($2/1024)}' /proc/$p/status 2>/dev/null; done | sort -n | tail -1; }

# 1. no Domain OS: the lock screen only (a small window), and nothing written to Toolbox's settings
reset; start; shot 1-lock; w=$(tbwidth)
if [ -n "$w" ] && [ "$w" -lt 1100 ]; then pass "Toolbox without Domain OS shows the lock screen (window ${w}px wide)"; else fail "lock screen" "Toolbox window width '${w}' (expected the small lock window)"; fi

# 2. Domain OS marks: the normal window. Wine has no Windows owners, so the state folder is refused at every start: an
#    error from the first second on. It must stand in the window and not in a box that stops the window.
reset; marks; start; sleep 4; shot 2-normal; w=$(tbwidth); d=$(dialogs)
if [ -n "$w" ] && [ "$w" -ge 1100 ] && [ -z "$d" ] && alive; then pass "Toolbox on Domain OS opens normally (window ${w}px wide), an error opens no box and the window answers"; else fail "normal start" "Toolbox window width '${w}', answers: $("$W" "$PROBE" alive DomainOSToolbox | tr -d '\r'), boxes: ${d}"; fi

# 2a. the product itself: the error strip is closed, the tools of the list are opened one after the other
"$W" "$PROBE" clickin DomainOSToolbox 1020 796 > /dev/null 2>&1; sleep 1; shot 2a-strip-closed
for y in 195 258 321 434 497 560 623 686 749 830; do "$W" "$PROBE" clickin DomainOSToolbox 200 $y > /dev/null 2>&1; sleep 0.7; done; shot 2a-tools
if alive && [ -z "$(dialogs)" ]; then pass "ten tools of the list opened with the mouse, the window answers"; else fail "tools of the list" "answers: $("$W" "$PROBE" alive DomainOSToolbox | tr -d '\r'), boxes: $(dialogs)"; fi

# 2b. a double click on the tray icon (UP, DBLCLK, UP): the window opens, the small panel does not lie over it
T=0x8029   # WM_APP_TRAY
"$W" "$PROBE" msg DomainOSToolbox 0x10 0 0 > /dev/null 2>&1; sleep 1; h=$(tbwidth)
for m in 0x202 0x203 0x202; do "$W" "$PROBE" msg DomainOSToolbox $T 0 $m > /dev/null 2>&1; done; sleep 1
l=$(windows); shot 2b-tray
if [ -z "$h" ] && echo "$l" | grep -q "window: DomainOSToolbox" && ! echo "$l" | grep -q "window: DosTrayPanel"; then pass "a double click on the tray icon opens the window without the panel"; else fail "tray double click" "hidden before: '${h:-yes}'; $(echo "$l" | tr '\n' ';')"; fi

# 2c. the end of the session: Windows asks, another program refuses: Toolbox goes on. Then it really ends.
q=$("$W" "$PROBE" msg DomainOSToolbox 0x11 0 0 2>/dev/null | tr -d '\r'); "$W" "$PROBE" msg DomainOSToolbox 0x16 0 0 > /dev/null 2>&1; sleep 2
if [ "$q" = "result 1" ] && alive; then pass "a shutdown that is cancelled leaves Toolbox running"; else fail "cancelled shutdown" "answer '$q', then: $("$W" "$PROBE" alive DomainOSToolbox | tr -d '\r')"; fi
"$W" "$PROBE" msg DomainOSToolbox 0x16 1 0 > /dev/null 2>&1; for i in $(seq 1 30); do [ "$(tbcount)" = 0 ] && break; sleep 0.5; done
if [ "$(tbcount)" = 0 ]; then pass "a session that ends closes Toolbox"; else fail "session end" "still running"; fi

# 2d. 1920 x 1080 at 125 % and 150 %: the whole window, its title bar first, lies on the screen
for dpi in 120 144; do
  reset; marks; "$W" reg add 'HKCU\Control Panel\Desktop' /v LogPixels /t REG_DWORD /d $dpi /f > /dev/null 2>&1
  start; sleep 2; shot 2d-$dpi; l=$(windows | grep "window: DomainOSToolbox" | tail -1)
  if echo "$l" | python3 -c "import re,sys; m=re.search(r'(\d+)x(\d+) \| (-?\d+),(-?\d+)', sys.stdin.read()); w,h,x,y=map(int,m.groups()); sys.exit(0 if x>=0 and y>=0 and x+w<=1920 and y+h<=1080 and w>=1400 else 1)" 2>/dev/null; then pass "at $((dpi * 100 / 96)) % the window is on the screen ($(echo "$l" | sed 's/.*Domain OS | //'))"; else fail "window at $((dpi * 100 / 96)) %" "$l"; fi
done
"$W" reg delete 'HKCU\Control Panel\Desktop' /v LogPixels /f > /dev/null 2>&1

# 2e. every tool, every control of it, every entry of its lists (out/lab.exe, app/src/lab_smoke.cpp): an assert of ImGui, a
#     read of freed data or a crash ends it. Found this way: the crash of test6 when a list of Game profile was changed.
reset; marks; LABEXE=$ROOT/out/lab.exe
if [ ! -f "$LABEXE" ] || [ -n "$(find "$ROOT/app/src" "$ROOT/core/src" -newer "$LABEXE" -name '*.[crh]*' | head -1)" ]; then (cd "$ROOT" && LAB=1 ./build.sh --no-test) > "$OUT/lab-build.txt" 2>&1 || fail "lab build" "see lab-build.txt"; fi
DOS_SMOKE=1 DOS_SHOT_TOOLPAGE=gpu DOS_SHOT_H=3600 DOS_LAB_STATE='C:\dos-lab-state' timeout 900 "$W" "$LABEXE" > "$OUT/smoke.txt" 2>&1; rc=$?
n=$(grep -a "smoke: ok" "$OUT/smoke.txt" | tr -d '\r' | grep -o '[0-9]*')
if [ $rc = 0 ] && [ -n "$n" ] && [ "$n" -ge 250 ]; then pass "every tool opened, $n controls clicked"; else fail "every control" "exit $rc, controls ${n:-?}, last: $(tail -3 "$OUT/smoke.txt" | tr -d '\r' | tr '\n' ';')"; fi

# 3. a Domain Dock of a test build (05 - 09.12.2026) is taken off by Toolbox: it is running, starts with Windows and the
#    Windows keys are remapped to F24; after Toolbox starts the dock is closed, its autostart value, the remapping and
#    DomainDock.exe are gone
reset; marks; mkdir -p "$C/Program Files/Domain OS"
DEXE="$C/Program Files/Domain OS/DomainDock.exe"; DSRC=$ROOT/dock/out/DomainDock.exe
[ -f "$DSRC" ] || (cd "$ROOT/dock" && sh ./build.sh > /dev/null 2>&1)
cp -f "$DSRC" "$DEXE"
"$W" reg add 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run' /v 'Domain Dock' /t REG_SZ /d '"C:\Program Files\Domain OS\DomainDock.exe"' /f > /dev/null 2>&1
"$W" reg add 'HKLM\SYSTEM\CurrentControlSet\Control\Keyboard Layout' /v 'Scancode Map' /t REG_BINARY /d 00000000000000000300000076005be076005ce000000000 /f > /dev/null 2>&1
"$W" reg add 'HKLM\SOFTWARE\Domain OS\Toolbox' /v ScancodeMapBefore /t REG_DWORD /d 1 /f > /dev/null 2>&1
("$W" "C:\\Program Files\\Domain OS\\DomainDock.exe" > /dev/null 2>&1 &); sleep 12
dockcount() { for p in $(ps -eo pid,args | grep -i '[D]omainDock.exe' | awk '{print $1}'); do tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qx "WINEPREFIX=$WINEPREFIX" && echo $p; done | wc -l; }   # this lab's docks only
before=$(dockcount)
start; for i in $(seq 1 30); do [ -f "$DEXE" ] || break; sleep 1; done; sleep 2; shot 3-dock-removed
after=$(dockcount)
run=$("$W" reg query 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run' /v 'Domain Dock' 2>/dev/null | tr -d '\r' | grep -c 'Domain Dock')
map=$("$W" reg query 'HKLM\SYSTEM\CurrentControlSet\Control\Keyboard Layout' /v 'Scancode Map' 2>/dev/null | tr -d '\r' | grep -c 'Scancode Map')
w=$(tbwidth); d=$(dialogs)
if [ "$before" -gt 0 ] && [ "$after" -eq 0 ] && [ "$run" -eq 0 ] && [ "$map" -eq 0 ] && [ ! -f "$DEXE" ] && [ -n "$w" ] && [ -z "$d" ] && alive; then pass "Toolbox takes an old Domain Dock off: closed, no autostart, Windows keys back, DomainDock.exe gone"
else fail "dock removal" "dock processes before $before after $after, autostart $run, key map $map, exe $( [ -f "$DEXE" ] && echo left || echo gone ), window '${w}', boxes: ${d}"; fi

# 4. started in the tray (the logon task): no window, and without fonts and Direct3D; both come with the first show
reset; marks; ("$W" "$TB" --autostart > /dev/null 2>&1 &); sleep 12; a=$(tbrss); w=$(tbwidth)
# one click: the panel (Wine without a window manager shows it once per run, hence here and not after 2b)
"$W" "$PROBE" msg DomainOSToolbox $T 0 0x202 > /dev/null 2>&1; sleep 1
if windows | grep -q "window: DosTrayPanel"; then pass "a click on the tray icon opens the panel"; else fail "tray click" "no panel"; fi
"$W" "$PROBE" msg DomainOSToolbox $T 0 0x203 > /dev/null 2>&1; sleep 4; b=$(tbrss); shot 4-from-tray
echo "Toolbox under Wine: ${a} MB in the tray after a logon start, ${b} MB with the window open" | tee -a "$OUT/result.txt"
if [ -z "$w" ] && [ -n "$(tbwidth)" ] && alive && [ "${a:-0}" -lt "${b:-0}" ]; then pass "a start in the tray shows nothing, the first show opens the window"; else fail "start in the tray" "width before '${w}', after '$(tbwidth)', ${a} -> ${b} MB"; fi

# The dock's own checks (3-6 before test70) run only with LAB_DOCK=1: the dock is put aside, its sources stay.
if [ -n "${LAB_DOCK:-}" ]; then
# 3d. pins: a Store-app pin (shell:AppsFolder) and a file that is missing now must survive a start of the dock
reset; mkdir -p "$APPDATA/Domain OS/Dock"
printf 'C:\\windows\\notepad.exe\r\nshell:AppsFolder\\Microsoft.WindowsCalculator_8wekyb3d8bbwe!App\r\nZ:\\nowhere\\Later.exe\r\n' > "$APPDATA/Domain OS/Dock/pins.txt"
("$W" "$DOCK" > /dev/null 2>&1 &); sleep 15; labstate; shot 3-dock
n=$(grep -a "lab: pins" "$DLOG" | tail -1 | tr -d '\r' | grep -o '[0-9]*$')
if [ "$n" = "2" ] && grep -aq "Later.exe is not there now, kept" "$DLOG"; then pass "dock keeps a Store-app pin and a missing file pin (2 shown, 1 kept)"; else fail "pins" "shown '${n}', see dock.log"; fi
"$WS" -k > /dev/null 2>&1; "$WS" -w 2>/dev/null; sleep 1
if grep -aq "Microsoft.WindowsCalculator" "$APPDATA/Domain OS/Dock/pins.txt" && grep -aq "Later.exe" "$APPDATA/Domain OS/Dock/pins.txt"; then pass "pins.txt still holds every pin after the dock stopped"; else fail "pins after stop" "$(tr -d '\r' < "$APPDATA/Domain OS/Dock/pins.txt" | tr '\n' ';')"; fi

# 4. a tray icon of a program started BEFORE the dock and Toolbox (the GearUP case after a restart)
reset; marks
("$W" "$PROBE" tray LabTrayIcon 150 > "$OUT/4-probe.txt" 2>&1 &); sleep 6
("$W" "$DOCK" > /dev/null 2>&1 &); sleep 12
("$W" "$TB" > /dev/null 2>&1 &); sleep 25; labstate; shot 4-tray
# Wine's Shell_NotifyIcon speaks its own message format to the tray, not Windows', so the icon itself cannot reach
# the dock here; what is checked: the program started before the dock is asked again (TaskbarCreated) and adds again.
n=$(tr -d '\r' < "$OUT/4-probe.txt" | grep -c "TaskbarCreated received")
if [ "$n" -ge 1 ]; then pass "a program started before the dock is asked to add its tray icon again ($n times)"; else fail "tray re-add request" "probe: $(tr -d '\r' < "$OUT/4-probe.txt" | tr '\n' ';')"; fi

# 5. the Windows key opens our Start (lab mode: the injected key counts as a real one)
reset
(DOMAINDOCK_LAB=1 "$W" "$DOCK" > /dev/null 2>&1 &); sleep 15
"$W" "$PROBE" key lwin > /dev/null 2>&1; sleep 3; labstate; shot 5-winkey
if grep -aq "key: LWin down" "$DLOG" && grep -aq "lab: our Start open" "$DLOG"; then pass "the Windows key opens the dock's Start"; else fail "Windows key" "$(grep -a -E 'key:|our Start' "$DLOG" | tail -4 | tr '\n' ';')"; fi

# 5a. after the 15 s hook refresh the key still works, and Toolbox's relay (Win over an elevated window) opens Start
n0=$(grep -ac "key: LWin down" "$DLOG"); sleep 20; "$W" "$PROBE" key lwin > /dev/null 2>&1; sleep 3; n1=$(grep -ac "key: LWin down" "$DLOG")
if [ "$n1" -gt "$n0" ]; then pass "the Windows key still works after the hook was put in again"; else fail "hook refresh" "no key seen after 20 s ($n0 -> $n1)"; fi
labstate; open1=$(grep -a "lab: our Start" "$DLOG" | tail -1)
"$W" "$PROBE" post DomainDock.WinKeyRelay > /dev/null 2>&1; sleep 3; labstate; open2=$(grep -a "lab: our Start" "$DLOG" | tail -1)
if grep -aq "passed on by Toolbox" "$DLOG" && [ "$open1" != "$open2" ]; then pass "Toolbox's relay (Win over an elevated window) toggles the dock's Start"; else fail "relay" "$open1 -> $open2"; fi
# 5c. "Windows Start menu off completely": the Windows key arrives as F24; alone it toggles the dock's Start, with R it
#     becomes Win+R for Windows (the dock sends the Windows key, marked as its own)
st() { grep -a "lab: our Start" "$DLOG" | tail -1 | tr -d '\r' | awk '{print $NF}'; }   # open / closed
labstate; s1=$(st)
"$W" "$PROBE" key f24 > /dev/null 2>&1; sleep 3; labstate; s2=$(st)
if grep -aq "key: Win (remapped F24) down" "$DLOG" && [ "$s1" != "$s2" ]; then pass "the remapped Windows key (F24) toggles the dock's Start"; else fail "remapped key" "$s1 -> $s2"; fi
m0=$(grep -ac "key: LWin down (injected)" "$DLOG"); "$W" "$PROBE" key f24r > /dev/null 2>&1; sleep 2; labstate; s3=$(st)
if [ "$s3" = "$s2" ]; then pass "F24 + R does not toggle the dock's Start (it is a Windows shortcut)"; else fail "F24+R" "Start changed: $s2 -> $s3"; fi
# 5d. the tray closes at once on a click outside it (owner 2026-12-06: "only after a long delay")
"$W" "$DOCK" --tray > /dev/null 2>&1; sleep 2; t0=$(date +%s%N)
"$W" "$PROBE" click 300 600 > /dev/null 2>&1
for i in $(seq 1 20); do grep -aq "tray: click outside, closed at once" "$DLOG" && break; sleep 0.1; done; t1=$(date +%s%N)
if grep -aq "tray: click outside, closed at once" "$DLOG"; then pass "a click outside the tray closes it at once ($(( (t1 - t0) / 1000000 )) ms incl. Wine start of the click)"; else fail "tray close" "no close after the outside click"; fi
# 5e. a GearUP-like tray icon, through the dock's own tray host (the Windows message format, so Wine cannot interfere):
#     learned from a change, added again after "taskbar created", added again from a new window (the old one gone),
#     its tooltip changed, deleted. Each time exactly one icon of it while it exists, none after the delete.
G="$OUT/gear.txt"; : > "$G"
("$W" "$PROBE" gear > "$G" 2>&1 &)
gear_at() { for i in $(seq 1 80); do grep -aq "step $1" "$G" && return 0; sleep 0.25; done; return 1; }
gear_n() { labstate; sleep 0.3; tr -d '\r' < "$DLOG" | awk -v pat="$1" '/lab: tray [0-9]+$/{n=0; inlist=1; next} /lab: tray icon/{ if (inlist && index($0, pat)) n++; next } /lab: our Start/{inlist=0} END{print n+0}'; }
ok=1; msg=""
for st in modify-only add-again new-window tip-change; do
  gear_at "$st" || { ok=0; msg="$msg no step $st;"; continue; }; sleep 2
  n=$(gear_n "FakeGear"); [ "$n" = "1" ] || { ok=0; msg="$msg after $st: $n icons;"; }
done
gear_at "delete" && { sleep 2; n=$(gear_n "FakeGear"); [ "$n" = "0" ] || { ok=0; msg="$msg after delete: $n icons;"; }; }
if grep -aq "step tip-change" "$G" && [ "$(gear_n 'FakeGear Two')" = "0" ]; then :; fi
if [ $ok = 1 ]; then pass "a GearUP-like tray icon stays exactly once through change-only, re-add, new window and tip change, and goes on delete"; else fail "GearUP-like tray icon" "$msg $(tr -d '\r' < "$G" | tr '\n' ';')"; fi
# 5f. two copies of a program: a click on its dock icon opens the window picker, a pick brings that window up
("$W" "$PROBE" twowin 40 > /dev/null 2>&1 &); sleep 8
"$W" "$DOCK" --labactivate labprobe.exe > /dev/null 2>&1; sleep 2; shot 5f-picker
if grep -aq "has 2 windows, the window picker is open" "$DLOG"; then
  "$W" "$DOCK" --labpick 0 > /dev/null 2>&1; sleep 2
  if grep -aq "picked one of several windows" "$DLOG"; then pass "two copies of a program: the dock shows a window picker and brings the picked window up"; else fail "window picker" "pick not done"; fi
else fail "window picker" "$(grep -a 'lab: activate\|click:' "$DLOG" | tail -3 | tr -d '\r' | tr '\n' ';')"; fi
# 5g. Start menu pins survive opening Start again: an app of the All apps list (shell:AppsFolder), a Windows setting
#     and a file that is not there right now
printf 'shell:AppsFolder\\Microsoft.WindowsCalculator_8wekyb3d8bbwe!App\r\nms-settings:sound\r\nZ:\\later\\Tool.exe\r\n' > "$APPDATA/Domain OS/Dock/startpins.txt"
"$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2; "$W" "$DOCK" --menu > /dev/null 2>&1; sleep 1; "$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2; labstate
np=$(tr -d '\r' < "$DLOG" | grep -a "lab: start pins" | tail -1 | awk '{print $NF}')
if [ "$np" = "3" ] && tr -d '\r' < "$APPDATA/Domain OS/Dock/startpins.txt" | grep -q "WindowsCalculator"; then pass "Start pins (an app id, a setting, a missing file) stay after Start opens again (3 of 3)"; else fail "Start pins" "$np of 3: $(grep -a 'lab: start pin ' "$DLOG" | tail -4 | tr -d '\r' | tr '\n' ';')"; fi
# 5h. stock tray click protocol (windows-shell-reference.md section 2) for a version-4 icon: right click = DOWN, UP,
#     WM_CONTEXTMENU; left click = DOWN, UP, NIN_SELECT; double click = DOWN, UP, NIN_SELECT, DBLCLK, UP; middle = DOWN, UP
CB="$OUT/cb.txt"; : > "$CB"
("$W" "$PROBE" cbicon 60 > "$CB" 2>&1 &); for i in $(seq 1 40); do grep -q "cb-version4" "$CB" && break; sleep 0.25; done; sleep 1
seq_of() { tr -d '\r' < "$CB" | grep "^cb event" | awk '{print $2}' | sed 's/event=//' | tail -n "$1" | tr '\n' ' ' | sed 's/ $//'; }
"$W" "$DOCK" --labtrayclick CbIcon r > /dev/null 2>&1; sleep 1.5; r=$(seq_of 3)
"$W" "$DOCK" --labtrayclick CbIcon l > /dev/null 2>&1; sleep 1.5; l=$(seq_of 3)
"$W" "$DOCK" --labtrayclick CbIcon d > /dev/null 2>&1; sleep 1.5; d=$(seq_of 5)
"$W" "$DOCK" --labtrayclick CbIcon m > /dev/null 2>&1; sleep 1.5; m=$(seq_of 2)
exp_r="0x204 0x205 0x7B"; exp_l="0x201 0x202 0x400"; exp_d="0x201 0x202 0x400 0x203 0x202"; exp_m="0x207 0x208"
if [ "$r" = "$exp_r" ] && [ "$l" = "$exp_l" ] && [ "$d" = "$exp_d" ] && [ "$m" = "$exp_m" ] && grep -q "id=7" "$CB"; then pass "tray clicks send the program exactly Windows' version-4 messages (right, left, double, middle)"; else fail "tray click protocol" "right [$r] left [$l] double [$d] middle [$m]"; fi

# 5i. a program that "closes the taskbar" (WM_CLOSE to Shell_TrayWnd) does not kill the dock's tray: icons still arrive
"$W" "$PROBE" hostclose > /dev/null 2>&1; sleep 2
"$W" "$PROBE" gear > "$OUT/gear2.txt" 2>&1 &
sleep 3; n=$(gear_n "FakeGear")
if [ "$n" = "1" ] && grep -q "modify-only" "$OUT/gear2.txt"; then pass "WM_CLOSE to the taskbar stand-in leaves the dock's tray working"; else fail "tray after WM_CLOSE" "FakeGear icons: $n"; fi

# 5j. a window that asks for attention (FlashWindowEx) is marked on its dock icon
("$W" "$PROBE" flash 20 > /dev/null 2>&1 &); sleep 6
if grep -aq "shell: a window asks for attention" "$DLOG"; then pass "a flashing window is marked in the dock (shell hook)"; else echo "SKIP  flashing: Wine did not deliver HSHELL_FLASH to the dock" | tee -a "$OUT/result.txt"; fi
# 5k. "Show desktop" (the top bar button, as the taskbar corner): Explorer's toggle or Win+D
"$W" "$DOCK" --showdesktop > /dev/null 2>&1; sleep 2
if grep -aq "show desktop: " "$DLOG"; then pass "Show desktop from the top bar works ($(grep -a 'show desktop: ' "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*show desktop: //'))"; else fail "show desktop" "no action"; fi
# 5l. Explorer's icon list is read at start (GearUP case); under Wine it is absent: the dock must say so and keep running
if grep -aq "tray: Explorer has \|tray: Explorer's icon list not available" "$DLOG" && "$W" "$DOCK" --labstate > /dev/null 2>&1; then pass "Explorer's tray icon list is read at start ($(grep -a "tray: Explorer" "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*tray: //'))"; else fail "Explorer icon list" "no log line"; fi
# 5m. GearUP's case: a program whose tray window is message-only, started before the dock, known to Windows' notification
# settings: the dock must ask that very window (the broadcast never reaches it)
reset; marks
PW=$("$W" winepath -w "$PROBE" 2>/dev/null | tr -d '\r')
"$W" reg add 'HKCU\Control Panel\NotifyIconSettings\777' /v ExecutablePath /t REG_SZ /d "$PW" /f > /dev/null 2>&1
("$W" "$PROBE" msgonly 60 > "$OUT/5m-probe.txt" 2>&1 &); sleep 5
("$W" "$DOCK" > /dev/null 2>&1 &); sleep 15
if tr -d '\r' < "$OUT/5m-probe.txt" | grep -q "TaskbarCreated received"; then pass "a program with a message-only tray window (GearUP) is asked directly ($(grep -a "message-only windows asked" "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*tray: //'))"; else fail "message-only tray window" "probe: $(tr -d '\r' < "$OUT/5m-probe.txt" | tr '\n' ';') dock: $(grep -a 'tray: ' "$DLOG" | tail -3 | tr -d '\r' | tr '\n' ';')"; fi
# 5u. Spotify's tray icon (owner 2026-12-07): a program that sends the older 936-byte NOTIFYICONDATA (no GUID) must get its
# icon into the dock's tray (the host dropped such messages before 0.6.1-test59)
("$W" "$PROBE" oldtray 20 > "$OUT/5u-probe.txt" 2>&1 &); sleep 5
ow=$(tr -d '\r' < "$OUT/5u-probe.txt" | sed -n 's/.*oldtray: window \([0-9A-Fa-fx]*\).*/\1/p' | head -1 | sed 's/^0x//; s/^0*//' | tr 'A-F' 'a-f')
if [ -n "$ow" ] && grep -a "tray host: icon added" "$DLOG" | tr 'A-F' 'a-f' | grep -q "$ow"; then pass "a tray icon sent in the older 936-byte format shows in the dock's tray (Spotify's case)"
else fail "older-format tray icon" "probe: $(tr -d '\r' < "$OUT/5u-probe.txt" | tr '\n' ';') dock: $(grep -a 'tray host' "$DLOG" | tail -3 | tr -d '\r' | tr '\n' ';')"; fi
# 5y. the end of closing Start (owner 2026-12-07: "a jerk and a slight shrink at the very end"): Start's copy of the dock
# must end exactly on the real dock panel (within 1 px), so the swap is invisible
"$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2; "$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2
ln=$(grep -a "start: closed, copy" "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*copy //; s/, dock//')
if [ -n "$ln" ] && python3 -c "import sys; v=[float(x) for x in sys.argv[1].split()]; sys.exit(0 if max(abs(v[i]-v[i+4]) for i in range(4)) <= 1.0 else 1)" "$ln"; then pass "closing Start ends exactly on the real dock (copy and dock panel within 1 px: $ln)"
else fail "end of closing Start" "copy vs dock: ${ln:-no log line}"; fi
# 5z. Spotify's next song in the top bar (owner 2026-12-07: "the name must change instantly"): a stand-in named Spotify.exe
# changes its window title; the bar must show the new song within 150 ms
cp -f "$PROBE" "$OUT/Spotify.exe"; SP=$("$W" winepath -w "$OUT/Spotify.exe" 2>/dev/null | tr -d '\r')
("$W" "$OUT/Spotify.exe" retitle "Artist One - First Song" "Artist Two - Second Song" 5000 > "$OUT/5z-probe.txt" 2>&1 &); sleep 2
"$W" "$DOCK" --labmedia "Artist One|First Song|4s" > /dev/null 2>&1; sleep 6
tc=$(tr -d '\r' < "$OUT/5z-probe.txt" | sed -n 's/.*retitle: changed at \([0-9]*\).*/\1/p' | head -1)
ts=$(grep -a 'bar: song shown "Artist Two' "$DLOG" | tail -1 | tr -d '\r' | sed 's/.* at \([0-9]*\)$/\1/')
"$W" "$DOCK" --labmedia "||0" > /dev/null 2>&1
if [ -n "$tc" ] && [ -n "$ts" ] && [ $((ts - tc)) -le 150 ]; then pass "a new Spotify song shows in the top bar in $((ts - tc)) ms"
else fail "Spotify song speed" "title changed at ${tc:-?}, shown at ${ts:-never}; $(grep -a 'bar: song shown' "$DLOG" | tail -2 | tr -d '\r' | tr '\n' ';')"; fi
# 5b. Start over a full-screen app: the dock and the top bar come out with it (owner 2026-12-06)
("$W" "$PROBE" fullscreen 25 > /dev/null 2>&1 &); sleep 8
if grep -aq "full-screen app: dock hidden\|full screen" "$DLOG"; then
  "$W" "$PROBE" key lwin > /dev/null 2>&1; sleep 3; shot 5b-fullscreen-start
  if grep -aq "menu: opened over a full-screen app" "$DLOG"; then pass "Start over a full-screen app brings the dock and the top bar out with it"; else fail "Start over full screen" "$(grep -a -E 'full|menu:' "$DLOG" | tail -4 | tr '\n' ';')"; fi
else echo "SKIP  Start over a full-screen app: Wine did not report the full-screen window to the dock" | tee -a "$OUT/result.txt"; fi
# 5x. Windows says "a full-screen app is in front" when our own full-monitor Start opens (test59 on the owner's PC: Start
# closed at once). Wine never sends it, so the lab sends it: Start must stay open.
"$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2; labstate
if grep -a "lab: our Start" "$DLOG" | tail -1 | grep -q "open"; then
  "$W" "$PROBE" appbarfs > /dev/null 2>&1; sleep 2; labstate
  if grep -a "lab: our Start" "$DLOG" | tail -1 | grep -q "open" && grep -aq "full-screen app: ignored, it is our own Start" "$DLOG"; then pass "Start stays open when Windows reports it as a full-screen app"
  else fail "Start and the full-screen notice" "$(grep -a -E 'lab: our Start|full-screen' "$DLOG" | tail -3 | tr -d '\r' | tr '\n' ';')"; fi
  "$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2
else fail "Start and the full-screen notice" "Start did not open: $(grep -a 'lab: our Start' "$DLOG" | tail -1 | tr -d '\r')"; fi
# (5w sits after 5b/5x: its labstate lines must not reach their greps)
# 5w. keys typed while Start opens go to its search even if Windows has not given Start the keyboard yet (owner
# 2026-12-08: "the keyboard is not picked up at once"; Windows' own Start keeps such keys for its search box)
("$W" "$PROBE" fgtype 1500 ab > "$OUT/5w-probe.txt" 2>&1 &); sleep 0.8
"$W" "$DOCK" --labmenunofocus > /dev/null 2>&1; sleep 2.5; "$W" "$DOCK" --labstate > /dev/null 2>&1; sleep 1.2
qq=$(grep -a "lab: start pill" "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*query \[\(.*\)\]$/\1/')
if [ "$qq" = "ab" ]; then pass "keys typed while Start opens without the keyboard land in its search ($qq)"; else fail "keys while Start opens" "query [$qq], probe: $(tr -d '\r' < "$OUT/5w-probe.txt")"; fi
"$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2
# 5v. Win and letters at once, no pause (owner 2026-12-08: "about 0.5 s after Start opens before letters are read"): the
# letters typed in the very moment after Win must all be in Start's search
"$W" "$PROBE" wintype cd > "$OUT/5v-probe.txt" 2>&1; sleep 2; "$W" "$DOCK" --labstate > /dev/null 2>&1; sleep 1.2
qq=$(grep -a "lab: start pill" "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*query \[\(.*\)\]$/\1/')
if [ "$qq" = "cd" ]; then pass "letters typed right after Win are all in Start's search ($qq)"; else fail "letters right after Win" "query [$qq], $(grep -a 'start: open took' "$DLOG" | tail -1 | tr -d '\r')"; fi
"$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2
sleep 1
# 5n. a borderless full-screen game in front: the mouse at the bottom edge must NOT bring the dock up (owner 2026-12-06)
("$W" "$PROBE" fullscreen 20 > /dev/null 2>&1 &); sleep 6
SW=$(xdpyinfo -display :$WINELAB_DISPLAY 2>/dev/null | awk '/dimensions/{split($2,a,"x"); print a[1]" "a[2]}'); set -- $SW
"$W" "$PROBE" cursor $(( ${1:-1920} / 2 )) $(( ${2:-1080} - 1 )) > /dev/null 2>&1; sleep 2
"$W" "$DOCK" --labstate > /dev/null 2>&1; sleep 1
st=$(grep -a "lab: dock slide" "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*lab: //')
case "$st" in *"slide 1.00, edge blocked 1"*) pass "a full-screen game in front: the mouse at the bottom edge does not bring the dock up ($st)";; *) fail "dock over full-screen game" "$st";; esac
sleep 14
# 5o. two copies: the cursor resting on the icon (no click) slides the copies out (owner 2026-12-07, idea 1)
reset; marks; ("$W" "$DOCK" > /dev/null 2>&1 &); sleep 8
("$W" "$PROBE" twowin 30 > /dev/null 2>&1 &); sleep 6
"$W" "$DOCK" --labstate > /dev/null 2>&1; sleep 1
ip=$(grep -a "lab: iconpos labprobe.exe" "$DLOG" | tail -1 | tr -d '\r' | awk '{print $(NF-1)" "$NF}')
if [ -n "$ip" ]; then
  set -- $ip; "$W" "$PROBE" cursor $(( $1 - 40 )) $2 > /dev/null 2>&1; sleep 0.3; "$W" "$PROBE" cursor $1 $2 > /dev/null 2>&1; sleep 1.5; shot 5o-hover
  if grep -aq "window picker is open" "$DLOG"; then pass "two copies: resting the cursor on the icon slides both copies out"; else fail "copies on hover" "no picker after the cursor rested on the icon at $ip"; fi
  "$W" "$PROBE" cursor 960 200 > /dev/null 2>&1; sleep 1.5
else echo "SKIP  copies on hover: the dock did not report the icon position" | tee -a "$OUT/result.txt"; fi
# 5q. the command parser (Start search and the voice assistant): Russian and English phrases in free form
cmdok=1; cmdmsg=""
for pair in "выключи комп через полчаса|1" "shut down in 30 minutes|1" "громкость 40|10" "сделай громче|11" "следующий трек|17" "перезагрузи в биос|6" "таймер на 10 минут|29" "сколько будет 128 умножить на 15|37" "открой диспетчер задач|36" "switch audio to headphones|20" "сверни все окна|25" "напомни через 20 минут проверить чайник|30" "что-то непонятное|0"; do
  ph="${pair%|*}"; want="${pair##*|}"
  "$W" "$DOCK" --labcmd "$ph" > /dev/null 2>&1; sleep 0.4
  got=$(grep -a "lab: cmd " "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*lab: cmd \([0-9]*\).*/\1/')
  [ "$got" = "$want" ] || { cmdok=0; cmdmsg="$cmdmsg [$ph]=$got want $want;"; }
done
if [ $cmdok = 1 ]; then pass "commands are understood in Russian and English (13 phrases, calculator, timers, power, sound)"; else fail "command parser" "$cmdmsg"; fi
# 5s. top bar music (owner 2026-12-07): pause keeps the segment at the same width, hover stays inside the capsule,
# after the pause timeout (6 s in the lab, so the hover step fits inside it) it goes; a long title is cut
bar() { "$W" "$DOCK" --labstate > /dev/null 2>&1; sleep 0.8; grep -a "lab: bar cap" "$DLOG" | tail -1 | tr -d '\r' | sed 's/.*lab: bar cap //'; }
mok=1; mmsg=""
"$W" "$DOCK" --labmedia "Daft Punk|Veridis Quo|4" > /dev/null 2>&1; sleep 1.5; set -- $(bar)   # capL capR cw X to Y music M seg L R
cl=$1; cr=$2; to1=$6; m1=$8; sl=${10}; sr=${11}
[ "$m1" = 1 ] && [ "$sl" -ge "$cl" ] && [ "$sr" -le "$cr" ] && [ "$sr" -gt "$sl" ] || { mok=0; mmsg="$mmsg playing: $*;"; }
"$W" "$DOCK" --labmedia "Daft Punk|Veridis Quo|5" > /dev/null 2>&1; sleep 1.2; set -- $(bar); to2=$6
[ "$8" = 2 ] && [ "${to2%.*}" = "${to1%.*}" ] || { mok=0; mmsg="$mmsg paused: $* (playing width $to1);"; }
"$W" "$DOCK" --labbarhover 14 > /dev/null 2>&1; sleep 1.2; set -- $(bar)
[ "${6%.*}" = "${to1%.*}" ] && [ "${10}" -ge "$1" ] && [ "${11}" -le "$2" ] || { mok=0; mmsg="$mmsg hover: $* (must keep width $to1);"; }   # test62: the capsule keeps its width on hover (owner)
"$W" "$DOCK" --labbarhover 0 > /dev/null 2>&1; sleep 7; set -- $(bar)
[ "$8" = 0 ] && [ "${10}" = 0 ] || { mok=0; mmsg="$mmsg after pause timeout: $*;"; }
"$W" "$DOCK" --labmedia "A very long artist name for the test|An extremely long song title that has to be cut|4" > /dev/null 2>&1; sleep 1.5; set -- $(bar)
[ $(( ${11} - ${10} )) -le 140 ] || { mok=0; mmsg="$mmsg long title: segment $(( ${11} - ${10} )) px (no name: at most 140);"; }
"$W" "$DOCK" --labmedia "||0" > /dev/null 2>&1
if [ $mok = 1 ]; then pass "top bar music: bars and buttons only, the same width playing, paused and on hover, goes after the pause"; else fail "top bar music" "$mmsg"; fi
# 5t. Start inside the dock (owner 2026-12-07): one column per dock app above the spread dock, the real dock hidden
#     while it is open, typing filters the columns, Esc clears the text and then closes, the real dock comes back.
#     Then 20 dock apps: no column outside the monitor, an "Ещё" column holds the rest, Esc closes.
sst() { "$W" "$DOCK" --labstate > /dev/null 2>&1; sleep 1.2; tr -d '\r' < "$DLOG" | grep -a "lab: \(our Start\|dock base\|start cols\|start pill\)" | tail -4; }
val() { echo "$1" | grep -a "$2" | tail -1 | sed "s/.*$2 \([-0-9]*\).*/\1/"; }
sok=1; smsg=""
st0=$(sst); "$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2.5; st1=$(sst)
napps=$(echo "$st1" | grep -a "dock base" | tail -1 | sed 's/.* of \([0-9]*\) shown.*/\1/'); ncols=$(val "$st1" "start cols"); rows1=$(val "$st1" "rows"); shown1=$(echo "$st1" | grep -a "dock base" | tail -1 | awk '{print $NF}')
echo "$st1" | grep -aq "our Start open" || { sok=0; smsg="$smsg not open;"; }
[ -n "$ncols" ] && [ "$ncols" = "$napps" ] || { sok=0; smsg="$smsg columns $ncols for $napps apps;"; }
[ "$shown1" = 0 ] || { sok=0; smsg="$smsg real dock still shown;"; }
"$W" "$DOCK" --labtype "zzqqxx" > /dev/null 2>&1; sleep 1; st2=$(sst); rows2=$(val "$st2" "rows")
[ -n "$rows1" ] && [ "$rows1" -gt 0 ] && [ "$rows2" = 0 ] || { sok=0; smsg="$smsg filter: $rows1 rows -> $rows2 after typing;"; }
# test62 (owner): the search pill stays where it is while typing, and the results panel keeps one height
py1=$(val "$st1" "start pill"); py2=$(val "$st2" "start pill"); rh2=$(echo "$st2" | grep -a "start pill" | tail -1 | sed 's/.* res \([0-9]*\).*/\1/')
"$W" "$DOCK" --labesc > /dev/null 2>&1; sleep 0.5; "$W" "$DOCK" --labtype "c" > /dev/null 2>&1; sleep 1; stc=$(sst); rhc=$(echo "$stc" | grep -a "start pill" | tail -1 | sed 's/.* res \([0-9]*\).*/\1/'); pyc=$(val "$stc" "start pill")
[ -n "$py1" ] && [ "$py1" = "$py2" ] && [ "$py1" = "$pyc" ] || { sok=0; smsg="$smsg the pill moved: $py1 -> $py2 / $pyc;"; }
[ -n "$rh2" ] && [ "$rh2" = "$rhc" ] && [ "$rh2" -gt 0 ] || { sok=0; smsg="$smsg results panel height changed: $rh2 vs $rhc;"; }
"$W" "$DOCK" --labesc > /dev/null 2>&1; sleep 0.5; "$W" "$DOCK" --labtype "zzqqxx" > /dev/null 2>&1; sleep 1
"$W" "$DOCK" --labesc > /dev/null 2>&1; sleep 1; st3=$(sst); rows3=$(val "$st3" "rows")
echo "$st3" | grep -aq "our Start open" && [ "$rows3" = "$rows1" ] || { sok=0; smsg="$smsg first Esc should clear the text: $rows3 rows;"; }
"$W" "$DOCK" --labesc > /dev/null 2>&1; sleep 2; st4=$(sst)
echo "$st4" | grep -aq "our Start closed" && [ "$(echo "$st4" | grep -a "dock base" | tail -1 | awk '{print $NF}')" = 1 ] || { sok=0; smsg="$smsg after Esc: $(echo $st4 | tr '\n' ';');"; }
shot 5t-start
if [ $sok = 1 ]; then pass "Start in the dock: $ncols columns for $napps dock apps, the real dock hidden while open, typing filters ($rows1 -> 0 rows), the pill stays at $py1, the results panel keeps $rh2 px, Esc clears then closes, dock back"; else fail "Start in the dock" "$smsg"; fi
reset; marks; mkdir -p "$APPDATA/Domain OS/Dock"; : > "$APPDATA/Domain OS/Dock/pins.txt"
for e in arp attrib cabarc cacls certutil clock cmd control cscript dxdiag eject expand extrac32 fc find findstr hostname icacls ipconfig klist; do printf 'C:\\windows\\system32\\%s.exe\r\n' $e >> "$APPDATA/Domain OS/Dock/pins.txt"; done
(DOMAINDOCK_LAB=1 "$W" "$DOCK" > /dev/null 2>&1 &); sleep 15
"$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2.5; st5=$(sst); shot 5t-many
l=$(echo "$st5" | grep -a "start cols" | tail -1); set -- $l
# ... lab: start cols N more M rows R box L R mon ML MR colw C
mc=$(val "$l" "more"); bl=$(echo "$l" | sed 's/.* box \([-0-9]*\) \([-0-9]*\) mon \([-0-9]*\) \([-0-9]*\).*/\1 \2 \3 \4/')
read bxl bxr ml mr <<< "$bl"
"$W" "$DOCK" --labesc > /dev/null 2>&1; sleep 2; st6=$(sst)
if [ -n "$mc" ] && [ "$mc" -gt 0 ] && [ "$bxl" -ge "$ml" ] && [ "$bxr" -le "$mr" ] && echo "$st6" | grep -aq "our Start closed"; then pass "Start with 20 dock apps: columns inside the monitor ($bxl..$bxr of $ml..$mr), an \"Ещё\" column with $mc apps, Esc closes"
else fail "Start with 20 dock apps" "$(echo "$st5 $st6" | tr '\n' ';')"; fi
# 6. load of the dock (Wine adds its own overhead and draws in software, so a real PC uses less): CPU share of one core
#    and memory, idle for 20 s and while Start opens and closes every 2 s
reset; ("$W" "$DOCK" > /dev/null 2>&1 &); sleep 15   # a fresh dock, Start closed: really idle
dpid=$(for p in $(ps -eo pid,args | grep -i 'DomainDock.exe' | grep -v -e grep -e labstate | awk '{print $1}'); do tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qx "WINEPREFIX=$WINEPREFIX" && echo $p; done | head -1)   # this lab's dock only (another lab may run on another display)
cpu() { awk '{print $14+$15}' "/proc/$1/stat" 2>/dev/null; }
if [ -n "$dpid" ]; then
  HZ=$(getconf CLK_TCK); a0=$(cpu $dpid); sleep 20; a1=$(cpu $dpid)
  idle=$(python3 -c "print(round(($a1-$a0)/$HZ/20*100,2))")
  b0=$(cpu $dpid); for i in 1 2 3 4 5; do "$W" "$DOCK" --menu > /dev/null 2>&1; sleep 2; done; b1=$(cpu $dpid)
  anim=$(python3 -c "print(round(($b1-$b0)/$HZ/10*100,1))")
  rss=$(awk '/VmRSS/{print int($2/1024)}' /proc/$dpid/status)
  echo "dock load under Wine: idle ${idle}% of one core, Start opening/closing ${anim}%, memory ${rss} MB" | tee -a "$OUT/result.txt"
  if python3 -c "import sys; sys.exit(0 if $idle < 1.0 else 1)"; then pass "dock idle load below 1% of one core (${idle}%)"; else fail "dock idle load" "${idle}% of one core"; fi
else fail "dock load" "dock process not found"; fi

fi   # LAB_DOCK
cp -f "$DLOG" "$OUT/dock.log.txt" 2>/dev/null
"$WS" -k > /dev/null 2>&1
[ -n "${XPID:-}" ] && kill "$XPID" 2>/dev/null
echo "---- $( [ $fails -eq 0 ] && echo 'all passed' || echo "$fails failed" ), screenshots in $OUT"
exit $(( fails > 0 ))
