#!/bin/sh
cd "$(dirname "$0")"
GODOT="tools/godot/Godot.app/Contents/MacOS/Godot"
[ -x "$GODOT" ] || GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
if [ ! -x "$GODOT" ]; then echo "Put Godot.app (4.8 stable, macOS) in tools/godot/ (github.com/godotengine/godot/releases)"; exit 1; fi
exec "$GODOT" --path .
