#!/bin/sh
# Auditoría de z-fighting de generadores del kit de edificios (sin ventana).
# Uso: tools/qa/kit_zfight.sh <id> [<id>…]
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
. tools/qa/godot_lock.sh
godot_lock
for id in "$@"; do
	echo "== $id"
	"$GODOT" --headless --path . -s tools/godot/audit_kit_zfight.gd -- --gen=res://asset-library/buildings/$id/source/generator.gd 2>&1 | grep "\[kitzf\]"
done
godot_unlock
