extends RefCounted
## Shared blade meshes. Harvestables have fruit and a full crown, while the
## wind-swept clumps between them are short enough to read as ground cover.
static var _shapes := {}
const Detail = preload("res://scripts/world/static_detail.gd")

static func _leaf(st: SurfaceTool, origin: Vector3, angle: float, length: float, lift: float, bend: float, width: float, col: Color) -> void:
	var axis := Vector3(sin(angle),0,cos(angle))
	var tangent := Vector3(-axis.z,0,axis.x)
	var linear := col.srgb_to_linear()
	var count := 6 if length > 1.85 else 3
	for j in count:
		for i: int in [0,1,3,0,3,2,2,3,5,2,5,4]:
			var t := float(j + i%2) / count
			var side := float(i/2) - 1.
			var tip := origin + axis * t * length + Vector3.UP * (lift*t + sin(PI*t)*bend)
			var w := width * (.06 + sin(PI*t))
			st.set_uv(Vector2(side,t))
			st.set_color(linear)
			st.add_vertex(tip + tangent*w*side - Vector3.UP * absf(side)*w*.46)

static func _leaf_mesh(id: String, kind: String) -> Mesh:
	var key := id + "/" + kind
	if _shapes.has(key):
		return _shapes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors: Array
	match id:
		"nox": colors = ["196b5a","44bea0","b1d875"]
		"chulak": colors = ["465435","818f3a","5f772f"]
		"heliopolis": colors = ["35404d","4b8270","83c1bc"]
		"cimmeria": colors = ["3a5a4e","8ca496","57736e"]
		"tollana": colors = ["557932","a2bf59","9c7860"]
		_: colors = ["736331","95a44b","6e8034"]
	if kind == "palm":
		for i in 19:
			var a := 2.4 * i
			_leaf(st,Vector3(.69,5.,0),a,2.72-.05*i,-1.28+i*.14,.85+.24*sin(a),.24,Color(colors[i%3]))
			for side: float in [-1.,1.]:
				for j in 9:
					var t := .13 + .08*j
					var root := Vector3(.69,5.,0) + Vector3(sin(a),0,cos(a))*t*(2.72-.05*i)
					root.y += (-1.28+i*.14)*t+(.85+.24*sin(a))*sin(t*PI)
					_leaf(st,root,a+side*.97,.59-.028*j,-.42+.14*sin(j),.034,.064,Color(colors[i%3]))
	else:
		var count := 34 if kind == "orchard" else 17
		for i in count:
			var a := 2.4*i
			var h := float(i)/count
			var scale := .62 if kind == "brush" else 1.0
			_leaf(st,Vector3.ZERO,a,(1.15-h*.62+.2*sin(i))*scale,(.16+1.17*h)*scale,(.34+.18*cos(i))*scale,(.045 if kind == "brush" else .204),Color(colors[i%3]))
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/offworld_flora.gdshader")
	st.set_material(mat)
	st.index()
	_shapes[key] = st.commit()
	return _shapes[key]

static func gatherable(parent: Node3D, id: String, variant: String, scale: float) -> void:
	var palm := variant == "palm"
	parent.scale = Vector3.ONE * scale
	var branch := MeshInstance3D.new()
	branch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	branch.mesh = _leaf_mesh(id,"palm" if palm else "orchard")
	parent.add_child(branch)
	if palm:
		var bark := Kit.tmat("date_bark","rock_cave",Color("#a78058"),.92)
		for i in 16:
			var t := (i+.5)/16.
			Kit.cyl(parent,.31-t*.125,.386,Vector3(.69*t*t,t*5.,0),bark,8,.79,Vector3(0,0,-15.*t))
	var color := Color("#ec762c")
	if id in ["nox","heliopolis"]:
		color = Color("#bbf677")
	var fruit := Kit.mat("fruit_"+id,color,.4,.06,color,.48)
	for i in 7:
		var a := i*2.4
		var origin := Vector3(.69,4.81,0) if palm else Vector3(0,.93,0)
		var p := origin + Vector3(sin(a)*.38,cos(i*1.6)*.21,cos(a)*.38)
		Kit.sphere(parent,.146,p,fruit,Vector3(.82,1.33,.82))
		if not palm:
			Kit.sphere(parent,.101,p+Vector3(.16,-.07,.03),fruit)
	Detail.batch(parent)

static func margins(z: PlanetZone, ctx: Dictionary) -> void:
	if GameState.headless or z.id not in ["nox","chulak","tollana","cimmeria","heliopolis","abydos","heruur"]:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("roadside/" + z.id)
	var transforms := []
	var dry := z.biome == "desert"
	for road: Array in ctx.get("render_roads",ctx["roads"]):
		var start: Vector3 = road[0]
		var end: Vector3 = road[1]
		var normal := start.direction_to(end).cross(Vector3.UP)
		for j in int(start.distance_to(end) / (6.8 if dry else 2.7)):
			var width := float(road[2]) + rng.randf_range(1.5,6.)
			var patch := start.lerp(end,rng.randf()) + normal*width*(-1. if rng.randf()<.5 else 1.)
			for k in rng.randi_range(3,8):
				var p := z.snap(patch+Vector3(rng.randfn(0.,1.19),0,rng.randfn(0.,1.19)))
				if not z.in_bounds(p,3.) or p.y < z.water_level or z.pos_blocked(p) or ZoneGen._road_dist(ctx,p.x,p.z,true)<.88:
					continue
				var c := z.cell_of(p)
				if z.nobuild[c.y*z.n+c.x] != 0:
					continue
				var scale := rng.randf_range(.41,1.42) * (.63 if dry else 1.)
				transforms.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),p-Vector3.UP*.052))
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _leaf_mesh(z.id,"brush")
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
	var verge := MultiMeshInstance3D.new()
	verge.name = "Understory"
	verge.multimesh = mm
	verge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.decor.add_child(verge)
