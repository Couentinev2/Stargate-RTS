extends RefCounted
## Original, vertex-painted wildlife for the distant camera. A specimen is one
## shared mesh and one draw, including secondary flight feathers or pack straps.

const MOTION := preload("res://shaders/native_fauna.gdshader")
const PLUMAGE := {
	# mantle / flight feathers / underside / beak
	"hawk": ["b5632e", "352121", "ffe8b1", "ffb22f"],
	"kite": ["783521", "1f1820", "d79550", "eeac40"],
	"raven": ["314051", "111424", "6f7884", "292832"],
	"petrel": ["62778a", "1c2735", "fffefa", "ffb735"],
	"gull": ["b0c8d5", "303643", "fffefa", "f58b25"],
	"ashwing": ["4b3434", "261f2d", "ff7f22", "ffb837"],
}

var _st := SurfaceTool.new()
var _vertex_count := 0

func build(kind: String) -> ArrayMesh:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"carrier": _carrier()
		"glideray": _glideray()
		"skiff": _skiff()
		_: _raptor(PLUMAGE[kind])
	var paint := ShaderMaterial.new()
	paint.shader = MOTION
	paint.set_shader_parameter(&"shuttle", kind == "skiff")
	paint.set_shader_parameter(&"grain", Kit.tex("metal_plates" if kind == "skiff" else "canvas", "albedo"))
	paint.set_shader_parameter(&"mottling", Kit.tex("volcanic_rock", "albedo"))
	_st.set_material(paint)
	var mesh := _st.commit()
	mesh.custom_aabb = mesh.get_aabb().grow(1.05)
	return mesh

# Swept elliptical sections. Local +Z is forward. Each section contains its
# centre and major radius, with a common aspect and optional fine colour bands.
func _tube(rows: Array, tint: Color, axis := Vector3.RIGHT, aspect := 1.0, joint := 0, phase := 0.0, glow := 0.0, sides := 8) -> void:
	var base := _vertex_count
	_vertex_count += rows.size() * sides
	for i: int in rows.size():
		var row: Vector4 = rows[i]
		var prev: Vector4 = rows[maxi(0, i - 1)]
		var next: Vector4 = rows[mini(rows.size() - 1, i + 1)]
		var delta := Vector3(next.x - prev.x, next.y - prev.y, next.z - prev.z)
		var dir := delta.normalized()
		var v := dir.cross(axis).normalized()
		var u := v.cross(dir)
		var center := Vector3(row.x, row.y, row.z)
		var slope := (next.w - prev.w) / maxf(delta.length(), 0.001)
		var c := tint.srgb_to_linear()
		c.a = glow
		_st.set_color(c)
		_st.set_uv(Vector2(joint, phase))
		for j: int in sides:
			var a := TAU * j / sides
			var x := u * cos(a)
			var y := v * sin(a)
			_st.set_normal((x + y / aspect - dir * slope).normalized())
			_st.add_vertex(center + (x + y * aspect) * row.w)
			if i > 0:
				var p := base + (i - 1) * sides + j
				var q := base + (i - 1) * sides + (j + 1) % sides
				_st.add_index(p)
				_st.add_index(p + sides)
				_st.add_index(q)
				_st.add_index(q)
				_st.add_index(p + sides)
				_st.add_index(q + sides)

func _oval(p: Vector3, r: Vector3, c: Color, joint := 0, glow := 0.0) -> void:
	var rows := []
	for i: int in 7:
		var a := PI * i / 6.0
		rows.append(Vector4(p.x, p.y, p.z - r.z * cos(a), r.x * sin(a)))
	_tube(rows, c, Vector3.RIGHT, r.y / r.x, joint, 0.0, glow)

func _raptor(palette: Array) -> void:
	var back := Color(palette[0])
	var tip := Color(palette[1])
	var breast := Color(palette[2])
	var bill := Color(palette[3])
	var sea := breast == Color("fffefa")
	var ember := breast == Color("ff7f22")
	var gleam := 0.72 if ember else 0.0
	_tube([Vector4(0, 0.04, -0.39, 0), Vector4(0, 0, -0.18, 0.098),
		Vector4(0, 0, 0.04, 0.13), Vector4(0, 0, 0.17, 0.09),
		Vector4(0, 0.025, 0.26, 0.056), Vector4(0, 0.02, 0.305, 0)], back)
	_oval(Vector3(0, -0.05, 0.058), Vector3(0.105, 0.09, 0.225), breast, 0, gleam)
	_oval(Vector3(0, 0.033, 0.28), Vector3(0.084, 0.09, 0.109), breast if sea else tip)
	_tube([Vector4(0, 0.025, 0.35, 0.04), Vector4(0, 0.026, 0.404, 0.032),
		Vector4(0, -0.008, 0.51 if sea else 0.443, 0)], bill)
	for s: float in [-1.0, 1.0]:
		_oval(Vector3(s * 0.065, 0.049, 0.32), Vector3.ONE * 0.015, tip if sea else bill)
		# Leading edge, scalloped secondaries, then long separated outer primaries.
		var sweep := 0.19 if sea else 0.06
		_tube([Vector4(s * 0.042, 0, 0, 0.09), Vector4(s * 0.22, 0.048, 0.02, 0.18),
			Vector4(s * 0.55, 0.072, 0.02, 0.13), Vector4(s * 0.78, 0.035, -sweep, 0.082),
			Vector4(s * 1.03, 0.02, -sweep - 0.13, 0)], back, Vector3.BACK, 0.24, 1)
		for i: int in 10:
			var f := float(i) / 9.0
			var x := 0.16 + 0.6 * f
			var z := -sweep * f * f
			var len := 0.28 + sin(f * PI) * 0.07 - 0.09 * f
			var lead := 0.11 + 0.21 * f * f
			_tube([Vector4(s * x, 0.048, z, 0.016), Vector4(s * (x + lead * 0.58), 0.048, z - len * 0.61, 0.014),
				Vector4(s * (x + lead), 0.019, z - len, 0)], back.lerp(tip, 0.25 + 0.75 * f), Vector3.UP, 5.0, 1, 0.0, 0.0, 5)
		_tube([Vector4(s * 0.32, 0.102, 0.034, 0), Vector4(s * 0.535, 0.103, -0.04, 0.042),
			Vector4(s * 0.78, 0.043, -sweep - 0.036, 0)], breast, Vector3.BACK, 0.28, 1, 0.0, gleam)
	for i: int in 5:
		var f := (i - 2.0) * 0.5
		_tube([Vector4(0, 0, -0.15, 0.02), Vector4(f * 0.082, 0.015, -0.42, 0.048),
			Vector4(f * 0.126, 0.026, -0.58 + absf(f) * (0.052 if not ember else -0.28), 0)],
			tip if i % 2 == 0 else back, Vector3.RIGHT, 0.25, 2)

func _glideray() -> void:
	var teal := Color("167b87")
	var blue := Color("28406d")
	var pearl := Color("73ffe0")
	_tube([Vector4(0, 0, -0.9, 0), Vector4(0, 0, -0.28, 0.18), Vector4(0, 0, 0.1, 0.32),
		Vector4(0, 0, 0.35, 0.25), Vector4(0, 0, 0.5, 0)], teal, Vector3.RIGHT, 0.52)
	for s: float in [-1.0, 1.0]:
		_tube([Vector4(0.03 * s, 0, -0.07, 0.35), Vector4(0.31 * s, 0, -0.037, 0.455),
			Vector4(0.68 * s, 0.05, 0.029, 0.263), Vector4(1.12 * s, 0.08, -0.16, 0.125),
			Vector4(1.47 * s, 0.12, -0.46, 0)], blue, Vector3.BACK, 0.19, 1)
		_tube([Vector4(0.12 * s, 0.038, 0.23, 0.043), Vector4(0.31 * s, 0.046, 0.238, 0.15),
			Vector4(0.71 * s, 0.085, 0.221, 0.077), Vector4(1.12 * s, 0.09, -0.068, 0.05),
			Vector4(1.47 * s, 0.12, -0.46, 0)], teal, Vector3.BACK, 0.31, 1, 0, 0.33)
		_tube([Vector4(s * 0.21, 0.12, 0.11, 0), Vector4(s * 0.17, 0.145, 0.29, 0.046),
			Vector4(s * 0.215, 0.136, 0.47, 0.024), Vector4(s * 0.38, 0.174, 0.69, 0)],
			pearl, Vector3.RIGHT, 0.73, 0, 0, 0.83)
		for i: int in 7:
			var f := float(i) / 6.0
			_oval(Vector3(s * (0.31 + 0.86 * f), 0.095, 0.08 - 0.29 * f * f),
				Vector3(0.029, 0.013, 0.09 - 0.055 * f), pearl, 1, 0.97)
		var tendril := []
		for j: int in 23:
			var f := j / 22.0
			var width := 0.052 * (1 - f) + 0.034 * exp(-pow(19.0 * (f - 0.87), 2))
			tendril.append(Vector4(s * (0.09 + 0.23 * f), 0, -0.28 - 1.74 * f, width))
		_tube(tendril, pearl, Vector3.RIGHT, 0.53, 2, s, 0.84, 6)
	_oval(Vector3(0, 0.13, 0), Vector3(0.029, 0.031, 0.32), pearl, 0, 0.9)

# A two-seat civilian shuttle with outboard lift pods.
func _skiff() -> void:
	var hull := Color("dce6ec")
	var glass := Color("28576d")
	var light := Color("71dfff")
	_tube([Vector4(0, 0, -1.5, 0), Vector4(0, 0, -0.95, 0.57), Vector4(0, 0, 0.43, 0.67),
		Vector4(0, 0, 1.41, 0.28), Vector4(0, 0.04, 1.6, 0)], hull, Vector3.RIGHT, 0.52)
	_oval(Vector3(0, 0.17, 0.26), Vector3(0.51, 0.36, 0.99), glass)
	_oval(Vector3(0, 0.176, 0.24), Vector3(0.531, 0.369, 0.042), hull)
	_oval(Vector3(0, 0.307, -0.83), Vector3(0.25, 0.038, 0.32), glass)
	for i: int in 4:
		_oval(Vector3(0, 0.347, -1.01 + i * 0.116), Vector3(0.161, 0.024, 0.028), light, 0, 0.65)
	for s: float in [-1.0, 1.0]:
		_tube([Vector4(s * 0.33, 0, 0.19, 0.42), Vector4(s * 0.99, 0, -0.48, 0.2)], hull, Vector3.BACK, 0.3)
		_oval(Vector3(s * 0.95, 0, -0.25), Vector3(0.21, 0.25, 0.97), hull)
		_oval(Vector3(s * 0.95, 0, -0.87), Vector3(0.192, 0.25, 0.085), glass)
		_oval(Vector3(s * 0.95, 0, 0.25), Vector3(0.208, 0.244, 0.08), glass)
		_oval(Vector3(s * 0.95, 0, 0.626), Vector3(0.1, 0.127, 0.13), light, 0, 0.61)
		_oval(Vector3(s * 0.95, 0, -1.11), Vector3(0.13, 0.16, 0.3), light, 0, 1)
		_oval(Vector3(s * 0.95, 0.226, -0.34), Vector3(0.062, 0.027, 0.5), light, 0, 1)

# Woolly pack animal. The half blankets, panniers, bead tassels and horn tips
# remain readable in silhouette at normal command zoom.
func _carrier() -> void:
	var wool := Color("a56842")
	var brow := Color("633725")
	var hoof := Color("382824")
	var cream := Color("fbd69b")
	var indigo := Color("235674")
	var red := Color("983e28")
	_oval(Vector3(0, 1.26, -0.08), Vector3(0.6, 0.68, 1.19), wool)
	_oval(Vector3(0, 1.4, 0.57), Vector3(0.65, 0.82, 0.68), brow)
	_oval(Vector3(0, 1.71, 1.06), Vector3(0.46, 0.51, 0.56), wool, 4)
	_oval(Vector3(0, 1.44, 1.49), Vector3(0.32, 0.276, 0.4), brow, 4)
	_oval(Vector3(0, 1.4, 1.78), Vector3(0.29, 0.193, 0.167), hoof, 4)
	_oval(Vector3(0, 1.473, 1.61), Vector3(0.337, 0.286, 0.076), indigo, 4)
	for i: int in 5:
		var x := (i - 2.0) * 0.094
		_tube([Vector4(x, 2.116, 1.16, 0.089), Vector4(x, 2.063, 1.35, 0.093),
			Vector4(x - 0.036, 1.9 + 0.048 * sin(i * 8.0), 1.536, 0)], brow.lerp(wool, i * 0.17), Vector3.RIGHT, 1, 4)
	_tube([Vector4(0, 1.5, -1.12, 0.1), Vector4(0, 1.12, -1.42, 0.065),
		Vector4(0, 0.81, -1.48, 0.121), Vector4(0, 0.55, -1.45, 0)], brow, Vector3.RIGHT, 1.0, 2)
	for s: float in [-1.0, 1.0]:
		_oval(Vector3(s * 0.337, 1.798, 1.393), Vector3(0.068, 0.064, 0.055), hoof, 4)
		_oval(Vector3(s * 0.37, 1.819, 1.414), Vector3.ONE * 0.022, cream, 4)
		_oval(Vector3(s * 0.13, 1.445, 1.921), Vector3(0.054, 0.036, 0.017), brow, 4)
		_tube([Vector4(s * 0.27, 1.96, 1.11, 0.158), Vector4(s * 0.54, 2.032, 1.21, 0.145),
			Vector4(s * 0.744, 2.077, 1.05, 0.116), Vector4(s * 0.81, 2.12, 0.82, 0.078),
			Vector4(s * 0.754, 2.32, 0.63, 0)], cream, Vector3.UP, 1.0, 4)
		for i: int in 7:
			var f := float(i) / 6.0
			var x := (0.46 + sin(PI * f) * 0.14) * s
			_tube([Vector4(x, 1.68, 0.22 + f * 0.77, 0.108), Vector4(x * 1.116, 1.33, 0.22 + f * 0.77, 0.116),
				Vector4(x, 0.85 + 0.12 * sin(i * 8.5), 0.21 + f * 0.74, 0)],
				brow.lerp(wool, 0.1 * i), Vector3.RIGHT)
		for front: int in 2:
			var z := -0.67 if front == 0 else 0.645
			var x := s * 0.31
			var phase := float(front) * PI * 0.61 + s * PI * 0.5
			_tube([Vector4(x, 1.22, z, 0.243), Vector4(x, 0.72, z - 0.065, 0.153),
				Vector4(x, 0.38, z, 0.092), Vector4(x, 0.13, z, 0.094)], wool, Vector3.RIGHT, 1.0, 3, phase)
			_tube([Vector4(x, 0.21, z, 0.102), Vector4(x, 0.031, z + 0.04, 0.15),
				Vector4(x, 0, z + 0.045, 0)], hoof, Vector3.RIGHT, 1.22, 3, phase)
		_oval(Vector3(s * 0.574, 1.54, -0.435), Vector3(0.245, 0.367, 0.526), red)
		for d: float in [-1.0, 1.0]:
			_oval(Vector3(s * 0.575, 1.54, -0.435 + d * 0.225), Vector3(0.237, 0.359, 0.045), cream)
		_oval(Vector3(s * 0.824, 1.48, -0.435), Vector3(0.024, 0.15, 0.116), indigo)
		_oval(Vector3(s * 0.824, 1.29, -0.435), Vector3(0.039, 0.093, 0.039), cream)
		_tube([Vector4(s * 0.36, 2, -0.646, 0.181), Vector4(s * 0.417, 2, -0.646, 0.181)], brow, Vector3.UP)
		_tube([Vector4(s * 0.65, 2, -0.646, 0.176), Vector4(s * 0.69, 2, -0.646, 0.176),
			Vector4(s * 0.698, 2, -0.646, 0.139)], indigo, Vector3.UP)
		_oval(Vector3(s * 0.694, 2, -0.646), Vector3(0.014, 0.129, 0.129), wool)
	_oval(Vector3(0, 1.809, -0.385), Vector3(0.62, 0.18, 0.551), indigo)
	_tube([Vector4(-0.685, 2, -0.646, 0), Vector4(-0.675, 2, -0.646, 0.171),
		Vector4(0.675, 2, -0.646, 0.171), Vector4(0.685, 2, -0.646, 0)], cream, Vector3.UP)
