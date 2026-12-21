#!/bin/sh
# Candado para correr UNA sola instancia de Godot a la vez entre varias sesiones
# o agentes (dos a la vez se cuelgan o hacen fallar pruebas de tiempo).
#   . tools/qa/godot_lock.sh; godot_lock; …correr Godot…; godot_unlock
# Lo usan studio.sh, capture.sh y assetctl.py (export, qa, drive). Un candado
# con más de 20 minutos se considera abandonado.
# La espera es por orden de llegada: cada proceso deja un turno en
# GODOT_QUEUE_DIR y solo intenta tomar el candado cuando el suyo es el más
# antiguo (sin esto, con varias sesiones un proceso podía esperar 15 minutos
# mientras otros más nuevos pasaban). Los turnos de procesos muertos se borran.
GODOT_LOCK_DIR="${TMPDIR:-/tmp}/stgo-godot.lock"
GODOT_QUEUE_DIR="${TMPDIR:-/tmp}/stgo-godot.queue"
godot_lock() {
	mkdir -p "$GODOT_QUEUE_DIR" 2>/dev/null
	_godot_ticket="$GODOT_QUEUE_DIR/$(date +%s)-$(printf '%07d' $$)"
	: > "$_godot_ticket"
	trap 'rm -f "$_godot_ticket"' EXIT INT TERM
	while :; do
		for _t in "$GODOT_QUEUE_DIR"/*; do
			[ -e "$_t" ] || continue
			kill -0 "$(echo "${_t##*-}" | sed 's/^0*//')" 2>/dev/null || rm -f "$_t"
		done
		[ -e "$_godot_ticket" ] || : > "$_godot_ticket"
		if [ "$(ls "$GODOT_QUEUE_DIR" | sort | head -1)" = "${_godot_ticket##*/}" ]; then
			mkdir "$GODOT_LOCK_DIR" 2>/dev/null && break
			if [ -n "$(find "$GODOT_LOCK_DIR" -maxdepth 0 -mmin +20 2>/dev/null)" ]; then rmdir "$GODOT_LOCK_DIR" 2>/dev/null; continue; fi
		fi
		sleep 2
	done
	rm -f "$_godot_ticket"
	# Si el script muere antes de godot_unlock (señal, shell que expira), se mata
	# también al Godot que lanzó en segundo plano ($PID): soltar el candado con
	# ese Godot vivo dejaba huérfanos y varias instancias a la vez.
	trap '_godot_abort' EXIT
	trap '_godot_abort; exit 130' INT TERM HUP
}
_godot_abort() {
	trap - EXIT INT TERM HUP
	[ -n "${PID:-}" ] && kill "$PID" 2>/dev/null
	rmdir "$GODOT_LOCK_DIR" 2>/dev/null
}
godot_unlock() { rmdir "$GODOT_LOCK_DIR" 2>/dev/null; trap - EXIT INT TERM HUP; }
