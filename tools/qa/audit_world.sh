#!/bin/sh
# Auditoría independiente del mundo (agente verificador): corre
# tools/godot/audit_world.gd con ventana (para capturas) tomando el candado de
# Godot, y luego analiza el volcado con tools/qa/audit_world.py.
# Uso: tools/qa/audit_world.sh [--no-shots] [--shots=<filtro>] [--curb] [--no-walk]
# Salida: 0 PASA, 1 FALLA, 3 INVÁLIDA (errores de script o mundo sin vehículos: repetir).
#   AUDIT_DUMP=<ruta.json> para elegir dónde queda el volcado.
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
LOG="${TMPDIR:-/tmp}/stgo-audit-world.log"
export AUDIT_DUMP="${AUDIT_DUMP:-$PWD/screenshots/audit_dump.json}"
. tools/qa/godot_lock.sh
godot_lock
"$GODOT" --path . --resolution 1600x900 -s tools/godot/audit_world.gd -- "$@" > "$LOG" 2>&1 &
PID=$!
i=0
while [ $i -lt 400 ]; do
	sleep 1; i=$((i + 1))
	grep -q "\[audit\] fin" "$LOG" && break
	kill -0 $PID 2>/dev/null || break
done
sleep 1
kill $PID 2>/dev/null; wait $PID 2>/dev/null
godot_unlock
grep -E "SCRIPT ERROR|Parse Error|\[audit\]" "$LOG"
grep -q "\[audit\] fin" "$LOG" || { echo "audit_world.sh: no terminó (ver $LOG)"; exit 1; }
# Una corrida con errores de script (p. ej. un kit a medio escribir por otra
# sesión) no vale como PASA ni como hallazgo: se marca inválida y se repite.
if grep -qE "Parse Error|Compile Error|SCRIPT ERROR" "$LOG"; then
	python3 tools/qa/audit_world.py "$AUDIT_DUMP" > /dev/null
	echo "[audit] RESULTADO: INVÁLIDA (errores de script al cargar el juego; repetir la corrida)"
	exit 3
fi
# Capturas: si otra cámara (jugador, auto) quedó activa, salen todas con la
# misma vista. audit_world.gd lo detecta y no guarda; aquí además se buscan
# capturas idénticas de esta corrida.
SHOTS_BAD=0
grep -q "captura INVÁLIDA" "$LOG" && SHOTS_BAD=1
DUP=$(grep -o "\[audit\] saved [^ ]*\.png" "$LOG" | awk '{print $3}' | while read f; do [ -f "$f" ] && md5 -q "$f"; done | sort | uniq -d | head -1)
[ -n "$DUP" ] && SHOTS_BAD=1
python3 tools/qa/audit_world.py "$AUDIT_DUMP"
RC=$?
if [ $SHOTS_BAD -eq 1 ]; then
	echo "[audit] CAPTURAS: INVÁLIDAS (cámara del jugador activa o imágenes idénticas; repetir)"
	exit 3
fi
exit $RC
