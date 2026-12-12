extends RefCounted
## Turned annular parts with separate inner wheel and nine independently lit latches.
## The gameplay gate supplies the center, timing, orientation and angular order.
const StaticDetail := preload("res://scripts/world/static_detail.gd")
static var _rings: Dictionary = {}

static func _rim(parent: Node3D, wheel: bool) -> void:
	if not _rings.has(wheel):
		var profile: Array = [
			Vector2(3.946,.319),Vector2(4.005,.362),Vector2(4.036,.330),Vector2(4.04,.283),
			Vector2(4.209,.283),Vector2(4.251,.337),Vector2(4.306,.316),Vector2(4.369,.221)
		]
		if wheel:
			profile = [Vector2(3.445,.186),Vector2(3.489,.238),Vector2(3.534,.251),
				Vector2(3.553,.215),Vector2(3.855,.215),Vector2(3.891,.263),Vector2(3.941,.258),Vector2(3.957,.219)]
		for k in range(profile.size()-1,-1,-1):
			profile.append(Vector2(profile[k].x,-profile[k].y))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const SEGMENTS := 156
		for j in profile.size():
			var a: Vector2 = profile[j]
			var b: Vector2 = profile[(j+1)%profile.size()]
			var slope := (b-a).normalized()
			for i in SEGMENTS:
				for code: int in [0,2,1,1,2,3]:
					var edge := a if code<2 else b
					var u := float(i+code%2)/SEGMENTS
					var axis := Vector3(sin(TAU*u),cos(TAU*u),0.)
					st.set_uv(Vector2(u,edge.x))
					st.set_normal(-axis*slope.y+Vector3.BACK*slope.x)
					st.add_vertex(axis*edge.x+Vector3.BACK*edge.y)
		st.index()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/gate_alloy.gdshader")
		m.set_shader_parameter("wheel",wheel)
		m.set_shader_parameter("wear",Kit.tex("metal_plates","rough"))
		st.set_material(m)
		_rings[wheel] = st.commit()
	var rim := MeshInstance3D.new()
	rim.mesh = _rings[wheel]
	parent.add_child(rim)

static func assemble(rig: Node3D, center: Vector3, angles: Array, lenses: Array, locks: Array) -> Node3D:
	var ring := Node3D.new()
	ring.name = "Housing"
	ring.position = center
	rig.add_child(ring)
	var rotor := Node3D.new()
	rotor.name = "GlyphWheel"
	ring.add_child(rotor)
	_rim(ring,false)
	_rim(rotor,true)
	var armor := Kit.mat("gc_cast", Color("#606b78"),.37,.53)
	var edge := Kit.mat("gc_edge", Color("#a4a9b4"),.35,.43)
	var recess := Kit.mat("gc_inset", Color("#222731"),.39,.22)
	var bronze := Kit.mat("gc_patina", Color("#b07542"),.47,.59)
	for i in angles.size():
		var a := -deg_to_rad(float(angles[i]))
		var t := Transform3D(Basis(Vector3.BACK,a),Vector3(-sin(a),cos(a),0)*4.125)
		var lock := Node3D.new()
		lock.transform = t
		ring.add_child(lock)
		var moving := Node3D.new()
		lock.add_child(moving)
		locks.append(moving)
		var lens := Kit.mat("gc_lens", Color("#af3217"),.26,.19,Color("#ff640d"),.13).duplicate() as StandardMaterial3D
		lenses.append(lens)
		Kit.box(lock,Vector3(1.02,.32,.99),Vector3(0,.217,0),armor)
		Kit.box(lock,Vector3(.85,.136,1.13),Vector3(0,.379,0),edge)
		Kit.box(lock,Vector3(.68,.067,1.14),Vector3(0,.399,0),bronze)
		for f: float in [-1.,1.]:
			Kit.box(lock,Vector3(.74,.35,.09),Vector3(0,.12,.537*f),recess)
			for s: float in [-1.,1.]:
				var slant := Vector3(0,0,-36.*s)
				Kit.box(lock,Vector3(.247,1.043,.235),Vector3(.327*s,-.12,.413*f),armor,slant)
				Kit.box(lock,Vector3(.052,1.07,.064),Vector3(.431*s,-.114,.552*f),edge,slant)
				Kit.box(lock,Vector3(.067,.93,.081),Vector3(.316*s,-.098,.552*f),bronze,slant)
				Kit.box(moving,Vector3(.109,.594,.065),Vector3(.166*s,-.17,.608*f),lens,slant)
				Kit.cyl(lock,.056,.049,Vector3(.405*s,.247,.597*f),edge,10,1.,Vector3(90,0,0))
			Kit.box(moving,Vector3(.19,.386,.117),Vector3(0,.08,.596*f),lens)
			Kit.box(moving,Vector3(.42,.067,.09),Vector3(0,.297,.606*f),armor)
		# Lock bodies share a draw per finish, while the sliding optical pieces
		# still have one independent animated material per chevron.
		for part: Node in lock.get_children():
			if part is MeshInstance3D:
				var local: Transform3D = t*part.transform
				part.reparent(ring,false)
				part.transform = local
		StaticDetail.batch(moving)
	StaticDetail.batch(ring)
	return rotor
