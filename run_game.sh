#!/bin/sh
cd "$(dirname "$0")"
GODOT=$(ls tools/godot/Godot_v4*linux*x86_64 2>/dev/null | head -n1)
[ -z "$GODOT" ] && GODOT=$(command -v godot4 || command -v godot)
if [ -z "$GODOT" ]; then echo "Put a Godot 4.8 Linux binary in tools/godot/ (github.com/godotengine/godot/releases)"; exit 1; fi
exec "$GODOT" --path .
