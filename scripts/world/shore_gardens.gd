extends RefCounted
## Seed clusters on contours, not the entire terrain. One mesh per climate,
## split into small visibility cells. They never enter the resource lists.
const PALETTE := {
	"edora":["7e7527","fdc65b","f5d38f"],
	"kheb":["267652","79c7ad","fa9ed3"],
	"langara":["4e6e41","abaf69","f3e7cb"],
	"abydos":["717137","adc067","fff4bb"],
	"heruur":["825328","c99252","f6be69"],
	"chulak":["3e582e","a0b34b","d5a7f2"],
	"cimmeria":["496353","94b7a2","cf7585"],
	"heliopolis":["2c534d","67a194","b7d6ee"],
	"nox":["1a7553","7ae6ae","5fe8e3"],
	"tollana":["447533","a2c557","f1ada1"],
	"tollan":["281c1c","493f48","ef8038"]
}
var paint: ShaderMaterial
var mesh: Mesh
var _patches := {}
var _lava := false

func populate(z: PlanetZone,root: Node3D,ctx: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("banks/"+z.id)
	_lava = z.id=="tollan"
	var dry := z.biome=="desert"
	# Search both banks using heights so the reeds follow every inlet,
	# including natural lakes and old campaign layouts without bridges.
	if z.water_level>-100.:
		for row in range(2,z.n-2,2):
			for col in range(2,z.n-2,2):
				var i := row*(z.n+1)+col
				if z.heights[i]<z.water_level or z.heights[i]>z.water_level+7.:
					continue
				if minf(minf(z.heights[i-2],z.heights[i+2]),minf(z.heights[i-2*(z.n+1)],z.heights[i+2*(z.n+1)]))>z.water_level:
					continue
				if rng.randf()<.65:
					_cluster(z,rng,ctx,Vector3(col*2.-z.half,0,row*2.-z.half),true)
	if not _lava:
		for j in (43 if dry else 146):
			var p := Vector3(rng.randf_range(-z.half,z.half),0,rng.randf_range(-z.half,z.half))
			_cluster(z,rng,ctx,p,false)
		for p: Vector3 in [z.gate_pos,z.poi.get("village",z.gate_pos),z.poi.get("bridge",z.gate_pos)]:
			for j in (4 if dry else 11):
				var a := rng.randf()*TAU
				_cluster(z,rng,ctx,p+Vector3(sin(a),0,cos(a))*rng.randf_range(14.,30.),false)
	if _patches.is_empty():
		return
	_build(z.id)
	for arr: Array in _patches.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i,arr[i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = mm
		group.visibility_range_end = 124.
		group.visibility_range_end_margin = 18.
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(group)
	_patches.clear()

func _cluster(z: PlanetZone,rng: RandomNumberGenerator,ctx: Dictionary,p: Vector3,shore: bool) -> void:
	for i in (7 if shore else 9):
		var q := p+Vector3(rng.randfn()*1.65,0,rng.randfn()*1.42)
		if not z.in_bounds(q,4.):
			continue
		q = z.snap(q)
		var c := z.cell_of(q)
		var idx := c.y*z.n+c.x
		if z.occ[idx] or z.nobuild[idx] or q.y<z.water_level or z.solid[idx]:
			continue
		if ctx.has("lanes") and ctx.lanes[idx]:
			continue
		if q.distance_to(z.gate_pos)<14. or absf(z.height_at(q.x+1.,q.z)-q.y)>.62:
			continue
		var s := rng.randf_range(.48,1.26)
		if shore:
			s *= 1.47
		elif z.biome=="desert":
			s *= .73
		var tile := c / 22
		if not _patches.has(tile):
			_patches[tile] = []
		var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(s,s*rng.randf_range(.76,1.24),s))
		_patches[tile].append(Transform3D(b,q-Vector3.UP*.07))

func _blade(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,tip: Color) -> void:
	for i: int in [0,1,2,2,3,0]:
		st.set_color((tone if i<=1 else tip).srgb_to_linear())
		st.add_vertex([a,b,c,d][i])

func _build(id: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col: Array = PALETTE[id]
	var base := Color(col[0])
	var stem := Color(col[1])
	var bloom := Color(col[2])
	for i in 14:
		var a := i*2.4
		var dir := Vector3(sin(a),0,cos(a))
		var side := Vector3(dir.z,0,-dir.x)
		var h := .29+.52*float(i)/14.+.16*cos(i*3.1)
		var tip := dir*maxf(.12,.75-h*.68)+Vector3.UP*h
		var mid := tip*.56+Vector3.UP*.12
		var w := side*(.084 if _lava else .046)
		_blade(st,-w,w,mid+w,mid-w,base,stem)
		_blade(st,mid-w,mid+w,tip+w*.08,tip-w*.08,stem,stem)
		if i<10:
			continue
		if _lava:
			_blade(st,mid-w*.14,mid+w*.14,tip+w*.08,tip-w*.08,bloom,stem)
		else:
			for j in 5:
				var radius := .13 if id=="nox" else .091
				var ray := Vector3(cos(j*TAU/5.),.55,sin(j*TAU/5.))*radius
				var edge := ray.cross(Vector3.UP)*.51
				_blade(st,tip-edge*.19,tip+edge*.19,tip+ray+edge,tip+ray-edge,bloom.darkened(.26),bloom)
	st.generate_normals()
	st.index()
	paint = ShaderMaterial.new()
	paint.shader = preload("res://shaders/shore_herbs.gdshader")
	paint.set_shader_parameter("stone",_lava)
	paint.set_shader_parameter("luminous",id=="nox")
	st.set_material(paint)
	mesh = st.commit()
