#!/usr/bin/env bash
# --build-check under Wine: the same build (no window) and an updated Windows (Setup opens with "Install again").
# Usage: setup/lab/buildcheck.sh <out dir> [ru|en]
set -uo pipefail
OUT=$1; LANGX=${2:-ru}; HERE=$(cd "$(dirname "$0")" && pwd); LAB=$HOME/threadPriority/ToolboxNative/lab
source <(sed -n '9,27p' "$HERE/setuplab.sh")
D="$WINEPREFIX/drive_c/ProgramData/Domain OS"; mkdir -p "$D/Undo"
echo "2026-12-14 23:05:11  applied  2.5.12" > "$D/history.log"
K='HKLM\SOFTWARE\Domain OS\Setup'
"$W" reg add "$K" /v WindowsBuild /d 26200.7462 /f > /dev/null 2>&1
# the options of the install (as Tasks\options.yml records them): the defaults
for o in install-scheduler install-runtimes wallpaper updates-no-feature updates-no-drivers taskbar-clean ui-dark apps-basic apps-onedrive svc-basic power-plan; do "$W" reg add 'HKLM\SOFTWARE\Domain OS\Options' /v "$o" /t REG_DWORD /d 1 /f > /dev/null 2>&1; done
"$WS" -k > /dev/null 2>&1; sleep 1
("$W" "$EXE" --lang $LANGX --build-check > /dev/null 2>&1 &); sleep 10
echo "same build: $("$W" "$LAB/labprobe.exe" windows 2>/dev/null | tr -d '\r' | grep -ac DomainOSSetup) window(s)"
"$W" reg add "$K" /v WindowsBuild /d 26200.7171 /f > /dev/null 2>&1
"$WS" -k > /dev/null 2>&1; sleep 1
("$W" "$EXE" --lang $LANGX --build-check > /dev/null 2>&1 &); sleep 12
echo "updated build: $("$W" "$LAB/labprobe.exe" windows 2>/dev/null | tr -d '\r' | grep -ac DomainOSSetup) window(s)"
shot b1-updated
"$WS" -k > /dev/null 2>&1; "$W" reg delete "$K" /f > /dev/null 2>&1; "$W" reg delete 'HKLM\SOFTWARE\Domain OS\Options' /f > /dev/null 2>&1; rm -rf "$D"; echo "lab done"
