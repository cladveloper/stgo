#!/bin/sh
# Renderiza con el estudio de inspección (tools/godot/studio.gd) y termina Godot
# apenas guarda la imagen (Godot a veces no sale solo tras renderizar).
# Uso: tools/qa/studio.sh <salida.png> [opciones de studio.gd…]
#   tools/qa/studio.sh /tmp/ranas.png --asset=chr-frog-office-01 --variants=0-9
# Godot: variable GODOT, o ~/Applications/Godot_4.3.app por defecto.
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
OUT="$1"; shift
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac
LOG="$(mktemp)"
. tools/qa/godot_lock.sh
godot_lock
"$GODOT" --path . --script tools/godot/studio.gd -- --out="$OUT" "$@" > "$LOG" 2>&1 &
PID=$!
i=0
while [ $i -lt 90 ]; do
	sleep 1; i=$((i + 1))
	grep -q "\[studio\] /" "$LOG" && break
	kill -0 $PID 2>/dev/null || break
done
kill $PID 2>/dev/null; wait $PID 2>/dev/null
godot_unlock
grep -E "SCRIPT ERROR|Parse Error|\[studio\] [^/]" "$LOG"
if grep -q "\[studio\] /" "$LOG"; then rm -f "$LOG"; exit 0; fi
echo "studio.sh: no se generó $OUT (ver $LOG)"; exit 1
