#!/bin/sh
# Runs every test headless. GODOT can point at the engine binary.
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-godot}"
"$GODOT" --headless --import >/dev/null 2>&1
exec "$GODOT" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit "$@"
