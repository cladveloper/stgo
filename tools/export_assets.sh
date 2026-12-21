#!/bin/sh
# Exporta assets con Godot: model.glb, preview.png, thumbnails/, renders/ y stats.json,
# y regenera el registro. Uso: tools/export_assets.sh --all | <id> [<id>...]
# Godot: variable GODOT, o ~/Applications/Godot_4.3.app por defecto.
set -e
cd "$(dirname "$0")/.."
if [ "$1" = "--all" ] || [ -z "$1" ]; then
	exec python3 tools/asset_pipeline/assetctl.py export
fi
exec python3 tools/asset_pipeline/assetctl.py export $(echo "$@" | tr ',' ' ')
