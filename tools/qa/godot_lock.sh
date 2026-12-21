#!/bin/sh
# Candado para correr UNA sola instancia de Godot a la vez entre varias sesiones
# o agentes (dos a la vez se cuelgan o hacen fallar pruebas de tiempo).
#   . tools/qa/godot_lock.sh; godot_lock; …correr Godot…; godot_unlock
# Lo usan studio.sh, capture.sh y assetctl.py (export, qa, drive). Un candado
# con más de 20 minutos se considera abandonado.
GODOT_LOCK_DIR="${TMPDIR:-/tmp}/stgo-godot.lock"
godot_lock() {
	while ! mkdir "$GODOT_LOCK_DIR" 2>/dev/null; do
		if [ -n "$(find "$GODOT_LOCK_DIR" -maxdepth 0 -mmin +20 2>/dev/null)" ]; then rmdir "$GODOT_LOCK_DIR" 2>/dev/null; continue; fi
		sleep 2
	done
	trap 'rmdir "$GODOT_LOCK_DIR" 2>/dev/null' EXIT INT TERM
}
godot_unlock() { rmdir "$GODOT_LOCK_DIR" 2>/dev/null; trap - EXIT INT TERM; }
