#!/bin/sh
# Sirve la galería en http://localhost:8765/tools/asset-studio/ (también funciona abriendo index.html directo).
cd "$(dirname "$0")/../.."
python3 tools/asset_pipeline/assetctl.py registry
echo "Santiago Asset Studio: http://localhost:${PORT:-8765}/tools/asset-studio/"
exec python3 -m http.server "${PORT:-8765}" --bind 127.0.0.1
