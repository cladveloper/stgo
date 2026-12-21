#!/bin/sh
# Capturas a altura de persona de los muros límite (tools/godot/border_shots.gd).
# Toma el candado de Godot y mata el proceso al terminar o si se interrumpe.
# Uso: tools/qa/border_shots.sh   →   screenshots/borde_*.png
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
LOG="${TMPDIR:-/tmp}/stgo-border-shots.log"
. tools/qa/godot_lock.sh
godot_lock
"$GODOT" --path . --resolution 1600x900 --quit-after 3000 -s tools/godot/border_shots.gd > "$LOG" 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null; rmdir "$GODOT_LOCK_DIR" 2>/dev/null' EXIT INT TERM
i=0
while [ $i -lt 240 ]; do
	sleep 1; i=$((i + 1))
	grep -q "\[borde\] fin" "$LOG" && break
	kill -0 $PID 2>/dev/null || break
done
sleep 1
kill $PID 2>/dev/null; wait $PID 2>/dev/null
godot_unlock
grep -E "SCRIPT ERROR|Parse Error|Compile Error|\[borde\]" "$LOG"
grep -q "\[borde\] fin" "$LOG" || { echo "border_shots.sh: no terminó (ver $LOG)"; exit 1; }
