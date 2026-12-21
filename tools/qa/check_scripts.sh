#!/bin/sh
# Compila archivos .gd sin abrir ventana y lista los errores de sintaxis.
# Rápido (segundos por archivo): correrlo antes de cualquier prueba con ventana.
# Uso: tools/qa/check_scripts.sh [archivo.gd …]   (sin argumentos: todos)
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
FILES="$@"
[ -z "$FILES" ] && FILES=$(find scripts tools asset-library -name "*.gd" -not -path "*/versions/*")
FAIL=0
for f in $FILES; do
	# Godot a veces no termina solo: máximo 25 s por archivo.
	TMP="$(mktemp)"
	"$GODOT" --headless --path . --check-only --script "$f" > "$TMP" 2>&1 &
	PID=$!
	COUNT=0
	while kill -0 $PID 2>/dev/null && [ "$COUNT" -lt 50 ]; do
		sleep 0.5
		COUNT=$((COUNT + 1))
	done
	kill $PID 2>/dev/null
	wait $PID 2>/dev/null
	OUT=$(grep -E "Parse Error|Compile Error" "$TMP" | sed 's/\x1b\[[0-9;]*m//g')
	rm -f "$TMP"
	if [ -n "$OUT" ]; then
		echo "$f"
		echo "$OUT" | sed 's/^/    /'
		FAIL=1
	fi
done
[ $FAIL -eq 0 ] && echo "scripts: sin errores de sintaxis"
exit $FAIL
