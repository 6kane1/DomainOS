#!/usr/bin/env bash
# Domain OS Setup: one exe with the playbook inside. Run from anywhere after the playbook build (../build.sh writes
# setup-plan.json and expected.json). Output: setup/out/DomainOS-Setup.exe. Setup has its own version (setup/VERSION,
# from 1.0.0, owner 15.12.2026; 2.0.0 is the final program, owner 17.12.2026); the Domain OS version inside comes from
# playbook.conf. The file name carries no number. Next to the exe: domainos-<version>.pkg, the same payload as a Domain
# OS package for the update lists (tools/add-domainos.py). DOS_CHANNEL=test marks a test payload (default stable).
# The window reuses the Toolbox's look: toolbox/app/src/theme.cpp, chrome.cpp, json.h, Dear ImGui, the fonts.
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$(cd .. && pwd)
# MINGW: set by .github/actions/native-toolchain on GitHub; the author's PC otherwise (as in toolbox/build.sh)
export PATH="${MINGW:-$HOME/sdk/llvm-mingw-20260922-ucrt-ubuntu-22.04-x86_64/bin}:$PATH"
VER=$(sed -n 's:.*<Version>\(.*\)</Version>.*:\1:p' "$ROOT/playbook/playbook.conf" | head -1)
SVER=$(tr -d ' \r\n' < VERSION)
CHANNEL=${DOS_CHANNEL:-stable}
[[ "$CHANNEL" == stable || "$CHANNEL" == test ]] || { echo "DOS_CHANNEL must be stable or test"; exit 1; }
IFS=. read -r V1 V2 V3 <<< "$SVER"
OUT=out; OBJ=out/obj; mkdir -p "$OBJ"
# expected.json is built from the task files: one left over from an earlier version makes the built-in check stop every
# install ("expected.json belongs to this playbook").
python3 "$ROOT/tools/gen-expected.py" >/dev/null
python3 "$ROOT/tools/gen-setup.py" >/dev/null
python3 tools-pack.py "$ROOT" "$OBJ/payload.bin"
TB=$ROOT/toolbox/app
CXX="x86_64-w64-mingw32-clang++ -std=c++20 -O2 -Wall -Wno-unused-parameter -municode -DUNICODE -D_UNICODE -DNOMINMAX -D_WIN32_WINNT=0x0A00 -DIMGUI_DEFINE_MATH_OPERATORS -DDOS_SETUP_VERSION=\"$SVER\" -DDOS_PAYLOAD_CHANNEL=\"$CHANNEL\" -I$TB/src -I$TB/third_party/imgui -I$TB/third_party/imgui/backends ${DOS_CXXFLAGS:-}"
SRCS="$TB/third_party/imgui/imgui.cpp $TB/third_party/imgui/imgui_draw.cpp $TB/third_party/imgui/imgui_tables.cpp $TB/third_party/imgui/imgui_widgets.cpp
$TB/third_party/imgui/backends/imgui_impl_dx11.cpp $TB/third_party/imgui/backends/imgui_impl_win32.cpp $TB/src/theme.cpp $TB/src/chrome.cpp src/setup.cpp"
OBJS=()
for f in $SRCS; do
  o="$OBJ/$(basename "${f%.cpp}").o"
  if [ ! -f "$o" ] || [ "$f" -nt "$o" ] || [ "$(basename "$f")" = setup.cpp ]; then $CXX -c "$f" -o "$o" & fi
  OBJS+=("$o")
done
wait
x86_64-w64-mingw32-windres -I res -DDOS_V1=$V1 -DDOS_V2=$V2 -DDOS_V3=$V3 "-DDOS_VERSION_STR=\\\"$SVER\\\"" "-DDOS_PLAYBOOK_STR=\\\"$VER\\\"" "-DPAYLOAD_FILE=\\\"$(pwd)/$OBJ/payload.bin\\\"" res/setup.rc -O coff -o "$OBJ/setup.res.o"
x86_64-w64-mingw32-clang++ -mwindows -municode -static -s "${OBJS[@]}" "$OBJ/setup.res.o" \
  -ld3d11 -ldxgi -ld3dcompiler -ldwmapi -luser32 -lgdi32 -lshell32 -lole32 -luuid -limm32 -ladvapi32 -lwinhttp -lbcrypt -lshcore \
  -o "$OUT/DomainOS-Setup.exe"
rm -f "$OUT"/domainos-*.pkg
cp "$OBJ/payload.bin" "$OUT/domainos-$VER.pkg"
echo "$OUT/domainos-$VER.pkg: Domain OS $VER package ($CHANNEL), $(du -h "$OUT/domainos-$VER.pkg" | cut -f1), sha256 $(sha256sum "$OUT/domainos-$VER.pkg" | cut -c1-16)"
echo "$OUT/DomainOS-Setup.exe: Domain OS Setup $SVER, Domain OS $VER, $(du -h "$OUT/DomainOS-Setup.exe" | cut -f1), sha256 $(sha256sum "$OUT/DomainOS-Setup.exe" | cut -c1-16)"
