#!/bin/bash
# Blood 0.0.23 has no public window move API. Build with a private copy of
# the pinned UI packages so the package cache and checkout stay untouched.
set -euo pipefail
root=$PWD
stage=$(mktemp -d "$root/out/ui-build.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
cp -r app librespot soloist sound visuals vorbis workspace.blood package.lock "$stage/"
# Blood requires all packages under the ui namespace to share a source.
members=''
for name in ui ui.app ui.authority ui.doc ui.tokens ui.handoff ui.render_plan; do
  src=$(blood pkg info "$name" | awk '/^  cached: / {print substr($0,11)}')
  [[ -n "$src" && -f "$src/package.blood" ]] || { echo "Missing $name: run blood pkg fetch" >&2; exit 1; }
  dest=pkg/${name//./\/}
  members+="\"$dest\", "
  mkdir -p "$stage/$dest"
  cp -r "$src/." "$stage/$dest/"
done
cd "$stage"
MEMBERS=$members perl -pi -e 's/members: \[/members: [$ENV{MEMBERS}/' workspace.blood
# Callback approvals only apply to external dependencies.
perl -pi -e 's/(name: "ui(?:\.app|\.tokens)?"), source: \.Blood/$1/g; s/, allow_callbacks: \["blood_ui_live_relayout_cb"\]//g' app/{bloodify,bloodify/realtest,engine,panel,wire}/package.blood
perl -pi -e 's/(Dep \{ name: "(?:abi|verify)")/$1, source: .Blood/g' pkg/ui/{,*/}package.blood
perl -pi -e 's/"blood_linux_\*"/"blood_linux_*", "bl_wayland_drag"/' pkg/ui/package.blood
# Keep the left press serial separate from pointer-enter and keyboard events.
perl -pi -e 's/uint32_t\s+ptr_serial;/uint32_t ptr_serial, press_serial;/' pkg/ui/linux/shell_linux.h
perl -pi -e 'if (/s->ptr_down = state == WL_POINTER_BUTTON_STATE_PRESSED;/) { $_ .= "        if (s->ptr_down) s->press_serial = ser;\n" }' pkg/ui/linux/wayland_linux.c
perl -pi -e 'if(eof){ $_ .= "\n#include \"wayland-drag.c\"\n" }' pkg/ui/linux/shell_linux.c
cp "$root/scripts/wayland-drag.c" pkg/ui/linux/
blood pkg lock
blood build --release bloodify.main -o "$root/$1"
