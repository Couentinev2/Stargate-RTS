class_name AIDirector
extends RefCounted
## Goa'uld strategic AI (stub; replaced in M5).
var world: World
func setup(w: World) -> void:
	world = w
func tick(_dt: float) -> void:
	pass
func on_unit_lost(_u: Unit) -> void:
	pass
func debug_text() -> String:
	return ""
