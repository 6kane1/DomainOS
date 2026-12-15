#!/usr/bin/env bash
# Domain OS Setup under Wine on a virtual display (Xvfb :79), screenshots of each page. Uses the Toolbox lab's Wine,
# Xvfb, xshot.py and labprobe.exe (~/threadPriority/ToolboxNative/lab). Wine has no PowerShell 5.1: the install part
# stops (that shows the "stopped" page); the real install is tested on Windows.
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
EXE=$(ls -t "$HERE"/../out/DomainOS-Setup-*.exe | head -1)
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
  sleep 13; shot "i1-options-$LANGX"
  # the tabs, in screen pixels: Setup, Check, Update, Undo
  click ${TX2:-895} 167; sleep 3; shot "i2-check-$LANGX"
  click ${TX3:-1010} 167; sleep 4; shot "i3-update-$LANGX"
  click ${TX4:-1110} 167; sleep 2; shot "i4-undo-$LANGX"
  click ${AX:-1301} ${AY:-486}; sleep 1; shot "i5-undo-ack-$LANGX"
  # an update from a signed list file (FEED="--feed-file C:\\feed.signed", UX UY = the button Update)
  if [ -n "${FEED:-}" ]; then click ${TX3:-1010} 167; sleep 1; click ${UX:-1190} 274; sleep ${UWAIT:-9}; shot "i6-update-run-$LANGX"; fi
  "$WS" -k > /dev/null 2>&1; rm -rf "$D" "$WINEPREFIX/drive_c/Program Files/Domain OS"
  echo "lab done"; exit 0
fi
"$WS" -k > /dev/null 2>&1; sleep 1
("$W" "$EXE" --lang $LANGX > "$OUT/setup-stdout.txt" 2>&1 &)
sleep 12; shot "1-checks-$LANGX"
"$W" "$LAB/labprobe.exe" windows 2>/dev/null | tr -d '\r' | grep -a "DomainOSSetup" > "$OUT/window.txt"
echo "window: $(cat "$OUT/window.txt")"
# Clicks in screen pixels of the 1920x1080 display (the window is 1280x800 at 320,166).
NX=1205; NY=276
click 900 224; click $NX $NY; sleep 2; shot "2-options-$LANGX"
click 1235 796; click 700 572; sleep 1; shot "3-option-selected-$LANGX"
click $NX $NY; sleep 25; shot "4-install-$LANGX"
sleep 20; shot "5-install-later-$LANGX"
"$WS" -k > /dev/null 2>&1; sleep 2
("$W" "$EXE" --lang $LANGX --after > /dev/null 2>&1 &)
sleep 15; shot "6-after-$LANGX"
"$WS" -k > /dev/null 2>&1
echo "lab done"
