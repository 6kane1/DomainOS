#!/bin/bash
# load.sh: CPU share of one core over 20 s, idle, for the dock and for a do-nothing Wine program (Wine's own cost).
DN=${WINELAB_DISPLAY:-78}; LIBS=$HOME/sdk/libs; X=$LIBS/xvfb/root; WB=$HOME/sdk/wine-11.18-amd64-wow64/bin
export WINEDEBUG=-all DISPLAY=:$DN LD_LIBRARY_PATH=$X/usr/lib/x86_64-linux-gnu:$LIBS/root/usr/lib/x86_64-linux-gnu LIBGL_DRIVERS_PATH=$X/usr/lib/x86_64-linux-gnu/dri __EGL_VENDOR_LIBRARY_DIRS=$X/usr/share/glvnd/egl_vendor.d __GLX_VENDOR_LIBRARY_NAME=mesa LIBGL_ALWAYS_SOFTWARE=1
export WINEPREFIX=$HOME/.cache/winelab/prefix-$DN
HERE=$(cd "$(dirname "$0")" && pwd); HZ=$(getconf CLK_TCK)
cpu() { awk '{print $14+$15}' "/proc/$1/stat" 2>/dev/null; }
measure() { local name=$1 pat=$2; sleep 12; local pid=$(ps -eo pid,args | grep -i "$pat" | grep -v -e grep -e load.sh | awk '{print $1}' | head -1)
  local a=$(cpu $pid); sleep 20; local b=$(cpu $pid); local ws=$(ps -eo pid,args | grep wineserver | grep -v grep | awk '{print $1}' | head -1)
  echo "$name: $(python3 -c "print(round(($b-$a)/$HZ/20*100,2))")% of one core, memory $(awk '/VmRSS/{print int($2/1024)}' /proc/$pid/status) MB"; }
$WB/wineserver -k 2>/dev/null; sleep 1
($WB/wine "$HERE/labprobe.exe" tray Idle 60 >/dev/null 2>&1 &); measure "do-nothing Wine program (Wine's own cost)" "labprobe.exe"
$WB/wineserver -k; sleep 1
($WB/wine "$HERE/../dock/out/DomainDock.exe" >/dev/null 2>&1 &); measure "Domain Dock idle" "DomainDock.exe"
$WB/wineserver -k
