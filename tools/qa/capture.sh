#!/bin/sh
# Pruebas de juego (modo captura) con candado de Godot y cierre automático.
# Uso: tools/qa/capture.sh <tag> [--tests=vehicles …]
# Imprime las pruebas fallidas, errores de script, FPS promedio y el resumen
# "gameplay: N/N PASS". Sale con 1 si algo falla. Capturas en screenshots/<tag>_*.
cd "$(dirname "$0")/../.."
. tools/qa/godot_lock.sh
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
TAG="$1"; shift
LOG="$(mktemp)"
godot_lock
"$GODOT" --path . -- --capture="$TAG" "$@" > "$LOG" 2>&1 &
PID=$!
i=0
while [ $i -lt 900 ]; do
	sleep 1; i=$((i + 1))
	grep -q "gameplay: " "$LOG" && break
	kill -0 $PID 2>/dev/null || break
done
sleep 2; kill $PID 2>/dev/null; wait $PID 2>/dev/null
godot_unlock
sed 's/\x1b\[[0-9;]*m//g' "$LOG" | grep -E "^FAIL|SCRIPT ERROR|Parse Error|gameplay: |promedio"
if sed 's/\x1b\[[0-9;]*m//g' "$LOG" | grep -q "gameplay: \([0-9]*\)/\1 PASS"; then rm -f "$LOG"; exit 0; fi
echo "capture.sh: hay fallas o no terminó (ver $LOG)"; exit 1
