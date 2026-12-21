#!/bin/sh
# Corre un script de Godot propio (prueba o captura) tomando el candado de Godot,
# con tiempo máximo y cierre garantizado del proceso. Para verificaciones que no
# tienen wrapper propio; nunca llamar a Godot directo.
# Uso: tools/qa/run_script.sh <script.gd> <marca_fin> [segundos=240] [--window] [-- args…]
#   La marca (texto) indica que el script terminó; un "SCRIPT ERROR" también corta.
#   Log: $TMPDIR/stgo-run-script.log (se imprime al final).
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
LOG="${TMPDIR:-/tmp}/stgo-run-script.log"
SCRIPT="$1"; MARK="$2"; MAX="${3:-240}"; WIN="$4"
shift 4 2>/dev/null || shift $#
. tools/qa/godot_lock.sh
godot_lock
if [ "$WIN" = "--window" ]; then
	"$GODOT" --path . --resolution 1600x900 --quit-after $((MAX * 60)) -s "$SCRIPT" "$@" > "$LOG" 2>&1 &
else
	"$GODOT" --headless --path . --quit-after $((MAX * 60)) -s "$SCRIPT" "$@" > "$LOG" 2>&1 &
fi
PID=$!
i=0
while [ $i -lt "$MAX" ]; do
	sleep 1; i=$((i + 1))
	grep -q "$MARK" "$LOG" && break
	grep -q "SCRIPT ERROR" "$LOG" && break
	kill -0 $PID 2>/dev/null || break
done
# Cerrar SIEMPRE el Godot antes de soltar el candado: TERM, hasta 10 s y KILL.
sleep 1
kill $PID 2>/dev/null
j=0
while kill -0 $PID 2>/dev/null && [ $j -lt 10 ]; do sleep 1; j=$((j + 1)); done
kill -9 $PID 2>/dev/null
wait $PID 2>/dev/null
godot_unlock
cat "$LOG"
grep -q "$MARK" "$LOG" || { echo "run_script.sh: no terminó (ver $LOG)"; exit 1; }
