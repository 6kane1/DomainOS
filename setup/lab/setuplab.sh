#!/usr/bin/env bash
# Domain OS Setup under Wine on a virtual display (Xvfb :79), screenshots of each page. Uses the Toolbox lab's Wine,
# Xvfb and labprobe.exe (~/threadPriority/ToolboxNative/lab). Wine has no PowerShell 5.1: the install part
# cannot run; the real install is tested on Windows (.github/workflows/setup.yml).
#   setup/lab/setuplab.sh <out dir> [ru|en] [installed]
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); LAB=$HOME/threadPriority/ToolboxNative/lab
OUT=${1:-$HERE/out}; LANGX=${2:-ru}; mkdir -p "$OUT"
LIBS=$HOME/sdk/libs; X=$LIBS/xvfb/root; WINEBIN=$HOME/sdk/wine-11.18-amd64-wow64/bin; W=$WINEBIN/wine; WS=$WINEBIN/wineserver
DN=79; export WINEDEBUG=-all DISPLAY=:$DN WINELAB_DISPLAY=$DN LD_LIBRARY_PATH=$X/usr/lib/x86_64-linux-gnu:$LIBS/root/usr/lib/x86_64-linux-gnu
export LIBGL_DRIVERS_PATH=$X/usr/lib/x86_64-linux-gnu/dri __EGL_VENDOR_LIBRARY_DIRS=$X/usr/share/glvnd/egl_vendor.d __GLX_VENDOR_LIBRARY_NAME=mesa LIBGL_ALWAYS_SOFTWARE=1
export WINEPREFIX=$HOME/.cache/winelab/prefix-setup
if [ ! -S /tmp/.X11-unix/X$DN ]; then
  OV=$HOME/.cache/winelab/ov$DN; mkdir -p "$OV/up" "$OV/work"; cp -f "$X/usr/bin/xkbcomp" "$OV/up/"
  (setsid unshare --user --map-root-user --mount sh -c "mount -t overlay overlay -o lowerdir=/usr/bin,upperdir=$OV/up,workdir=$OV/work /usr/bin && exec $X/usr/bin/Xvfb :$DN -screen 0 1920x1080x24 -xkbdir $X/usr/share/X11/xkb -nolisten tcp" > "$OUT/xvfb.txt" 2>&1 &)
  for i in $(seq 1 20); do [ -S /tmp/.X11-unix/X$DN ] && break; sleep 0.5; done
fi
[ -d "$WINEPREFIX" ] || { mkdir -p "$WINEPREFIX"; WINEDLLOVERRIDES="mscoree,mshtml=" timeout 300 "$W" wineboot -i > /dev/null 2>&1; "$WS" -w; }
K='HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
"$W" reg add "$K" /v EditionID /d Professional /f >/dev/null 2>&1
"$W" reg add "$K" /v CurrentBuild /d 26200 /f >/dev/null 2>&1
"$W" reg add "$K" /v DisplayVersion /d 25H2 /f >/dev/null 2>&1
"$W" reg add "$K" /v UBR /t REG_DWORD /d 7462 /f >/dev/null 2>&1
EXE=$(ls "$HERE"/../out/DomainOS-Setup.exe)
shot() { python3 "$HERE/xshot24.py" "$OUT/$1.png" > /dev/null 2>&1 && python3 -c "from PIL import Image;Image.open('$OUT/$1.png').crop((320,140,1600,940)).save('$OUT/$1.png')"; }
click() { "$W" "$LAB/labprobe.exe" click "$1" "$2" > /dev/null 2>&1; sleep 1.2; }
# The sections of a PC that has Domain OS: a history line and a saved state are planted, Check cannot run here (no PowerShell).
if [ "${3:-}" = installed ]; then
  D="$WINEPREFIX/drive_c/ProgramData/Domain OS"; mkdir -p "$D/Undo" "$WINEPREFIX/drive_c/Program Files/Domain OS/Tools"
  echo "2026-12-14 23:05:11  applied  2.5.1" > "$D/history.log"
  python3 -c "
import json;json.dump({'saved':'2026-12-14T23:01:07','registry':[{}]*128,'services':[{}]*21,'tasks':[{}]*25},open('$D/Undo/state.json','w'))"
  touch "$WINEPREFIX/drive_c/Program Files/Domain OS/Tools/Undo-DomainOS.ps1"
  "$WS" -k > /dev/null 2>&1; sleep 1
  ("$W" "$EXE" --lang $LANGX ${FEED:-} > "$OUT/setup-stdout.txt" 2>&1 &)
  sleep 13; shot "i1-check-$LANGX"
  # the tabs, in screen pixels: Options, Check, Update, Undo (the Russian names are longer)
  if [ "$LANGX" = ru ]; then T1=556 T3=755 T4=853; else T1=556 T3=715 T4=792; fi
  click $T1 163; sleep 2; shot "i2-options-$LANGX"
  click $T3 163; sleep 5; shot "i3-update-$LANGX"
  click $T4 163; sleep 2; shot "i4-undo-$LANGX"
  click 520 340; sleep 1; shot "i5-undo-details-$LANGX"
  click 372 689; sleep 1; shot "i5-undo-tick-$LANGX"
  # an update from a signed list file (FEED="--feed-file C:\\feed.signed"): the button Update, bottom right
  if [ -n "${FEED:-}" ]; then click $T3 163; sleep 1; click 1530 895; sleep ${UWAIT:-9}; shot "i6-update-run-$LANGX"; fi
  "$WS" -k > /dev/null 2>&1; rm -rf "$D" "$WINEPREFIX/drive_c/Program Files/Domain OS"
  echo "lab done"; exit 0
fi
"$WS" -k > /dev/null 2>&1; sleep 1
("$W" "$EXE" --lang $LANGX > "$OUT/setup-stdout.txt" 2>&1 &)
sleep 12; shot "1-checks-$LANGX"
"$W" "$LAB/labprobe.exe" windows 2>/dev/null | tr -d '\r' | grep -a "DomainOSSetup" > "$OUT/window.txt"
echo "window: $(cat "$OUT/window.txt")"
# Clicks in screen pixels of the 1920x1080 display (the window is 1280x800 at 320,140).
click 520 400; shot "1b-check-details-$LANGX"
click 1532 895; sleep 2; shot "2-card-$LANGX"
for x in 672 690 800 1010 1060 1208; do click $((320+x)) 345; sleep 0.6; shot "3-strip-$x-$LANGX"; done
click 1500 222; sleep 2; shot "4-summary-$LANGX"
"$WS" -k > /dev/null 2>&1
# The pages of a running install and after it: a build with DOS_CXXFLAGS=-DDOS_DEMO (never shipped) shows them with
# made-up states: DEMO_EXE=<that exe>.
if [ -n "${DEMO_EXE:-}" ]; then
  for s in install:17 done:22 halted:18 afterbad:14 update:14 pkg:13 undo:14 undodone:14; do
    export DOS_DEMO=${s%%:*}; ("$W" "$DEMO_EXE" --lang $LANGX > /dev/null 2>&1 &); sleep ${s##*:}; shot "d-$DOS_DEMO-$LANGX"; "$WS" -k > /dev/null 2>&1; sleep 0.5
  done
fi
echo "lab done"
