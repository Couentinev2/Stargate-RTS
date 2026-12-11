#!/bin/sh
# quick script/parse check: import, then boot headless for a few frames
G=./tools/godot/Godot_v4.8-stable_win64_console.exe
$G --headless --path . --import 2>&1 | grep -E "ERROR|SCRIPT ERROR|Parse Error" | head -${1:-40}
$G --headless --path . --quit-after ${2:-30} 2>&1 | grep -vE "^Godot Engine|^$|^Vulkan|^OpenGL" | head -${1:-40}
