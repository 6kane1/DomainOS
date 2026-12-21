#!/usr/bin/env bash
# The Update section with both channels under Wine: a stable list and a test list sealed with a throwaway key (made by
# the caller, never the testers' key). Usage: setup/lab/channels.sh <out dir> <dir with stable.json.signed,
# test.bin.signed, labkey.txt> [ru|en]. Shots: u1 no key (stable offered), u2 key saved (test offered), u3 the test
# download refused by GitHub (the lab token is fake), u4 test channel switched off (stable again).
set -uo pipefail
OUT=$1; FEEDS=$2; LANGX=${3:-ru}; HERE=$(cd "$(dirname "$0")" && pwd); LAB=$HOME/threadPriority/ToolboxNative/lab
source <(sed -n '9,27p' "$(dirname "$0")/setuplab.sh")
D="$WINEPREFIX/drive_c/ProgramData/Domain OS"; mkdir -p "$D/Undo" "$WINEPREFIX/drive_c/lab"
echo "2026-12-14 23:05:11  applied  2.5.12" > "$D/history.log"
cp "$FEEDS/stable.json.signed" "$WINEPREFIX/drive_c/lab/stable.signed"; cp "$FEEDS/test.bin.signed" "$WINEPREFIX/drive_c/lab/test.signed"
ARGS="--lang $LANGX --feed-file C:\\lab\\stable.signed --test-feed-file C:\\lab\\test.signed"
run() { "$WS" -k > /dev/null 2>&1; sleep 1; ("$W" "$EXE" $ARGS > "$OUT/stdout.txt" 2>&1 &); sleep 12; click ${TX3:-1010} 167; sleep 3; }
"$W" reg delete 'HKCU\Software\DomainScheduler' /v TesterKey /f > /dev/null 2>&1
"$W" reg delete 'HKCU\Software\DomainScheduler' /v TestBuilds /f > /dev/null 2>&1
run; shot u1-nokey
"$W" reg add 'HKCU\Software\DomainScheduler' /v TesterKey /d "$(cat "$FEEDS/labkey.txt")" /f > /dev/null 2>&1
run; shot u2-key
click ${UX:-1190} 274; sleep 8; shot u3-test-download
click ${OX:-1400} ${OY:-854}; sleep 3; shot u4-test-off
"$WS" -k > /dev/null 2>&1
"$W" reg delete 'HKCU\Software\DomainScheduler' /f > /dev/null 2>&1
rm -rf "$D" "$WINEPREFIX/drive_c/lab"
echo "lab done"
