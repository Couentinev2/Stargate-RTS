extends Node
## Exercise the render-only hooks that a normal headless simulation skips.
## Run with godot --headless --path . res://tests/visual_models.tscn.

var failures: int = 0
var checks: int = 0

func _verify(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func _ready() -> void:
	for type: String in DataDB.buildings:
		var spec: Dictionary = DataDB.buildings[type]
		var dims := Vector2i(int(spec.size[0]), int(spec.size[1]))
		var vis := BuildingVisuals.build(type, spec.faction, dims)
		var count := vis.find_children("*", "MeshInstance3D", true, false).size()
		_verify(count >= 3, type + " must have a distinct model")
		_verify(vis.find_children("*", "CollisionObject3D", true, false).is_empty(), type + " must leave occupancy to Building")
		if spec.has("attack"):
			BuildingVisuals.aim(vis, Vector3.RIGHT)
			var pivot := vis.get_node_or_null("turret") as Node3D
			_verify(pivot != null and is_equal_approx(pivot.rotation.y, PI / 2.), type + " aiming pivot")
		if spec.has("production") or type in ["fabrication","requisitions"]:
			for level in [1,3,2,1]:
				BuildingVisuals.set_level(vis,type,level)
				for index in [2,3]:
					var tier := vis.get_node_or_null("L%d" % index) as Node3D
					_verify(tier != null and tier.visible == (level >= index), type + " level %d" % level)
		for age in [2,3,4,1]:
			BuildingVisuals.set_age(vis, type, spec.faction, dims, BuildingVisuals.height_of(type), age)
			var dress := vis.get_node_or_null("AgeDress")
			if age == 1:
				_verify(dress == null, type + " returns to its original appearance")
			elif dress != null:
				_verify(dress.get_child_count() > 0, type + " missing age " + str(age))
		vis.free()
		var frame := BuildingVisuals.scaffold(dims, BuildingVisuals.height_of(type))
		_verify(frame.get_child_count() > 0, type + " construction")
		frame.free()
	for ship: String in ["x302","glider","alkesh","hatak","prometheus"]:
		var original := ShipModels.build(ship)
		var copy := ShipModels.build(ship)
		_verify(original.get_child_count() > 0 and original.get_child_count() == copy.get_child_count(), ship + " template")
		original.free()
		copy.free()
	# A dial at one end of the connection must never light an unrelated gate.
	var gates: Array[Node3D] = []
	var lamps: Array = []
	for index in 2:
		var rig := Node3D.new()
		var lenses := []
		var locks := []
		var wheel := preload("res://scripts/world/gate_casting.gd").assemble(rig,Vector3.ZERO,Stargate.CHEVRON_ANGLES,lenses,locks)
		_verify(locks.size() == 9 and lenses.size() == 9 and wheel.get_child_count() > 0, "Dial animation hooks")
		lamps.append(lenses[0])
		gates.append(rig)
	_verify(lamps[0] != lamps[1], "Independent gate illumination")
	for rig in gates:
		rig.free()
	await get_tree().process_frame
	print("Models: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
