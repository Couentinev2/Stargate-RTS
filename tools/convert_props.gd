extends SceneTree
## Offline converter: Poly Haven glTF scans (tools/_dl/polyhaven/<id>) -> light game props (assets/models/props/<id>).
## Run: godot --headless --path . --script res://tools/convert_props.gd -- id:tris id:tris ...
## Each prop: mesh.res (one decimated mesh, centred on x/z, base at y=0), albedo/normal/arm .jpg at 512 px, meta.json.

const SRC: String = "res://tools/_dl/polyhaven/"
const DST: String = "res://assets/models/props/"
const TEX: int = 512

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a: String in args:
		var parts: PackedStringArray = a.split(":")
		_convert(parts[0], int(parts[1]) if parts.size() > 1 else 4000)
	quit()

func _convert(id: String, target: int) -> void:
	var path: String = ProjectSettings.globalize_path(SRC + id + "/" + id + "_1k.gltf")
	var doc: GLTFDocument = GLTFDocument.new()
	var st: GLTFState = GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("cannot read " + path)
		return
	var nodes: Array = st.get_nodes()
	var meshes: Array = st.get_meshes()
	var prims: Array = []   # [arrays, xform, mat_key]
	var mats: Dictionary = {}   # key -> BaseMaterial3D
	var total_tris: int = 0
	for gm: GLTFMesh in meshes:
		var im: ImporterMesh = gm.mesh
		for s: int in im.get_surface_count():
			total_tris += im.get_surface_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	var frac: float = clampf(float(target) / maxf(1.0, float(total_tris)), 0.0, 1.0)
	for ni: int in nodes.size():
		var gn: GLTFNode = nodes[ni]
		if gn.mesh < 0:
			continue
		var xf: Transform3D = _global(nodes, ni)
		var im2: ImporterMesh = (meshes[gn.mesh] as GLTFMesh).mesh
		if frac < 0.95:
			im2.generate_lods(25.0, 60.0, [])
		for s2: int in im2.get_surface_count():
			var arr: Array = im2.get_surface_arrays(s2)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var want: float = float(idx.size()) * frac
			var best: PackedInt32Array = idx
			for l: int in im2.get_surface_lod_count(s2):
				var li: PackedInt32Array = im2.get_surface_lod_indices(s2, l)
				if absf(float(li.size()) - want) < absf(float(best.size()) - want):
					best = li
			var m: Material = im2.get_surface_material(s2)
			var key: String = m.resource_name if m != null and m.resource_name != "" else "m%d" % mats.size()
			mats[key] = m
			prims.append([_compact(arr, best), xf, key])
	# bounds -> centre on x/z, base at y = 0
	var lo: Vector3 = Vector3(1e9, 1e9, 1e9)
	var hi: Vector3 = -lo
	for p: Array in prims:
		for v: Vector3 in (p[0] as Array)[Mesh.ARRAY_VERTEX]:
			var w: Vector3 = (p[1] as Transform3D) * v
			lo = lo.min(w)
			hi = hi.max(w)
	var off: Transform3D = Transform3D(Basis(), Vector3(-(lo.x + hi.x) * 0.5, -lo.y, -(lo.z + hi.z) * 0.5))
	var out: ArrayMesh = ArrayMesh.new()
	var meta: Dictionary = {"id": id, "size": [hi.x - lo.x, hi.y - lo.y, hi.z - lo.z], "surfaces": []}
	var dir: String = DST + id + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var tris: int = 0
	var ki: int = 0
	for key: String in mats.keys():
		var stool: SurfaceTool = SurfaceTool.new()
		var any: bool = false
		for p2: Array in prims:
			if p2[2] != key:
				continue
			var tmp: ArrayMesh = ArrayMesh.new()
			tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p2[0])
			stool.append_from(tmp, 0, off * (p2[1] as Transform3D))
			any = true
		if not any:
			continue
		var has_tan: bool = (prims.filter(func(q: Array) -> bool: return q[2] == key)[0][0] as Array)[Mesh.ARRAY_TANGENT] != null
		if not has_tan:
			stool.generate_tangents()
		var sa: Array = stool.commit_to_arrays()
		tris += (sa[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sa)
		var sm: Dictionary = {"cutoff": 0.0, "double": false}
		var bm: BaseMaterial3D = mats[key] as BaseMaterial3D
		if bm != null:
			sm["double"] = bm.cull_mode == BaseMaterial3D.CULL_DISABLED
			if bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				sm["cutoff"] = bm.alpha_scissor_threshold
			sm["albedo"] = _tex(bm.albedo_texture, dir, "albedo%d" % ki, sm["cutoff"] > 0.0)
			sm["normal"] = _tex(bm.normal_texture, dir, "normal%d" % ki, false)
			sm["arm"] = _tex(bm.roughness_texture, dir, "arm%d" % ki, false)
		(meta["surfaces"] as Array).append(sm)
		ki += 1
	ResourceSaver.save(out, dir + "mesh.res", ResourceSaver.FLAG_COMPRESS)
	meta["tris"] = tris
	var f: FileAccess = FileAccess.open(dir + "meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	print("%s: %d -> %d tris, size %s" % [id, total_tris, tris, str(meta["size"])])

func _global(nodes: Array, i: int) -> Transform3D:
	var t: Transform3D = (nodes[i] as GLTFNode).xform
	var p: int = (nodes[i] as GLTFNode).parent
	while p >= 0:
		t = (nodes[p] as GLTFNode).xform * t
		p = (nodes[p] as GLTFNode).parent
	return t

## Keep only the vertices the chosen index list uses.
func _compact(arr: Array, idx: PackedInt32Array) -> Array:
	var remap: Dictionary = {}
	var order: PackedInt32Array = PackedInt32Array()
	var nidx: PackedInt32Array = PackedInt32Array()
	nidx.resize(idx.size())
	for i: int in idx.size():
		var o: int = idx[i]
		if not remap.has(o):
			remap[o] = order.size()
			order.append(o)
		nidx[i] = remap[o]
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nv: PackedVector3Array = PackedVector3Array()
	for o2: int in order:
		nv.append(v[o2])
	out[Mesh.ARRAY_VERTEX] = nv
	if arr[Mesh.ARRAY_NORMAL] != null:
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var nn: PackedVector3Array = PackedVector3Array()
		for o3: int in order:
			nn.append(n[o3])
		out[Mesh.ARRAY_NORMAL] = nn
	if arr[Mesh.ARRAY_TANGENT] != null:
		var t: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
		var nt: PackedFloat32Array = PackedFloat32Array()
		for o4: int in order:
			for k: int in 4:
				nt.append(t[o4 * 4 + k])
		out[Mesh.ARRAY_TANGENT] = nt
	if arr[Mesh.ARRAY_TEX_UV] != null:
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var nu: PackedVector2Array = PackedVector2Array()
		for o5: int in order:
			nu.append(uv[o5])
		out[Mesh.ARRAY_TEX_UV] = nu
	out[Mesh.ARRAY_INDEX] = nidx
	return out

func _tex(t: Texture2D, dir: String, name: String, alpha: bool) -> String:
	if t == null:
		return ""
	var img: Image = t.get_image()
	if img == null:
		return ""
	if img.is_compressed():
		img.decompress()
	img.resize(mini(TEX, img.get_width()), mini(TEX, img.get_height()), Image.INTERPOLATE_LANCZOS)
	var file: String = dir + name + (".png" if alpha else ".jpg")
	if alpha:
		img.save_png(file)
	else:
		img.save_jpg(file, 0.88)
	return file
