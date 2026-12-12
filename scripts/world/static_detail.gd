extends RefCounted
## Combine fixed, opaque parts per material in local coordinates. Keep pivots, lights,
## decals, different visibility groups and animated components independent.

static func batch(parent: Node3D) -> void:
	var groups: Dictionary = {}
	for child: Node in parent.get_children():
		if not child is MeshInstance3D:
			continue
		var part: MeshInstance3D = child
		if part.mesh == null or part.get_child_count() or not part.visible or part.get_script() != null:
			continue
		var paint := part.material_override
		if paint is StandardMaterial3D:
			if paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
		elif paint is ShaderMaterial:
			if paint.shader == null or paint.shader.resource_path not in ["res://shaders/expedition_alloy.gdshader", "res://shaders/expedition_glass.gdshader"]:
				continue
		else:
			continue
		if part.mesh.get_surface_count() != 1 or part.skin != null or part.visibility_range_end > 0.0:
			continue
		var fmt: int = (part.mesh as ArrayMesh).surface_get_format(0) if part.mesh is ArrayMesh else Mesh.ARRAY_FORMAT_NORMAL
		if fmt & (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_BONES) or not (fmt & Mesh.ARRAY_FORMAT_NORMAL):
			continue
		var key := [paint, part.cast_shadow, fmt, part.layers]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for parts: Array in groups.values():
		if parts.size() < 3:
			continue
		var first: MeshInstance3D = parts[0]
		var geometry := SurfaceTool.new()
		geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: MeshInstance3D in parts:
			geometry.append_from(part.mesh, 0, part.transform)
		var combined := MeshInstance3D.new()
		combined.mesh = geometry.commit()
		combined.layers = first.layers
		combined.material_override = first.material_override
		combined.cast_shadow = first.cast_shadow
		parent.add_child(combined)
		for part: MeshInstance3D in parts:
			part.free()

## Collapse only temporary architectural groups. Levels and turntables are animated separately.
static func flatten(n: Node3D) -> void:
	for child: Node in n.get_children():
		if child.get_class() != "Node3D" or child.get_script() != null:
			continue
		var group := child as Node3D
		flatten(group)
		if group.name in [&"L2", &"L3", &"turret"]:
			continue
		for part: Node3D in group.get_children():
			var local := group.transform * part.transform
			group.remove_child(part)
			part.transform = local
			n.add_child(part)
		group.free()
