class_name Hud
extends CanvasLayer
## HUD (stub; replaced in M6).
var world: World
var controller: PlayerController
func setup(w: World, c: PlayerController) -> void:
	world = w
	controller = c
func open_dial_dialog(_title: String, _cb: Callable) -> void:
	pass
