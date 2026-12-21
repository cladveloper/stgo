#!/bin/sh
# Corre el validador de precisión del mundo (tools/godot/validate_world_precision.gd)
# con ventana (necesita render para las capturas), tomando el candado de Godot.
# Uso: tools/qa/world_precision.sh [--shots-only] [--no-shots] [--only=<prefijo>] → capturas en screenshots/
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
LOG="${TMPDIR:-/tmp}/stgo-world-precision.log"
. tools/qa/godot_lock.sh
godot_lock
"$GODOT" --path . --resolution 1600x900 -s tools/godot/validate_world_precision.gd -- "$@" > "$LOG" 2>&1 &
PID=$!
i=0
while [ $i -lt 300 ]; do
	sleep 1; i=$((i + 1))
	grep -q "\[precision\] fin" "$LOG" && break
	kill -0 $PID 2>/dev/null || break
done
# Cerrar SIEMPRE el Godot del validador antes de soltar el candado: TERM, hasta
# 10 s de espera y KILL si sigue vivo (Godot a veces no sale solo).
sleep 1
kill $PID 2>/dev/null
j=0
while kill -0 $PID 2>/dev/null && [ $j -lt 10 ]; do sleep 1; j=$((j + 1)); done
kill -9 $PID 2>/dev/null
wait $PID 2>/dev/null
godot_unlock
grep -E "SCRIPT ERROR|Parse Error|ERROR:|\[precision\]" "$LOG"
grep -q "\[precision\] fin" "$LOG" || { echo "world_precision.sh: no terminó (ver $LOG)"; exit 1; }
grep -q "\[precision\] RESULTADO: OK" "$LOG" || exit 2
