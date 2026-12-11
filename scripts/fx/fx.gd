class_name FX
extends RefCounted
## Lightweight visual effects built from shared meshes and tweens (visual only; never affects the simulation).

const MAX_FX: int = 260

static func _ok(z: PlanetZone) -> bool:
	return not GameState.headless and z.active and z.fx_root.get_child_count() < MAX_FX

static func _puff(z: PlanetZone, p: Vector3, size: float, m: Material, life: float, rise: float, squash: Vector3 = Vector3.ONE) -> void:
	var s: MeshInstance3D = Kit.sphere(z.fx_root, 0.5, p, m, squash)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.scale = Vector3.ONE * size * 0.25
	var tw: Tween = s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", squash * size, life * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(s, "position:y", p.y + rise, life)
	tw.chain().tween_property(s, "scale", Vector3.ZERO, life * 0.65).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)

static func smoke(z: PlanetZone, p: Vector3, size: float) -> void:
	if not _ok(z):
		return
	_puff(z, p, size * randf_range(0.8, 1.3), Kit.mat("fx_smoke", Color(0.12, 0.11, 0.1, 0.75), 1.0), 1.8, 2.6)

## Licking flame on a burning building (rises and shrinks, with a flicker light now and then).
static func fire(z: PlanetZone, p: Vector3, size: float) -> void:
	if not _ok(z):
		return
	var m: Material = Kit.unshaded("fx_flame", Color(1.0, 0.5, 0.12), 3.0)
	var m2: Material = Kit.unshaded("fx_flame_core", Color(1.0, 0.82, 0.4), 3.5)
	_puff(z, p, size * randf_range(0.7, 1.0), m, 0.7, 1.6, Vector3(0.8, 1.5, 0.8))
	_puff(z, p + Vector3(0, 0.2, 0), size * 0.5, m2, 0.45, 1.0, Vector3(0.7, 1.4, 0.7))
	if randf() < 0.25:
		var l: OmniLight3D = Kit.omni(z.fx_root, p + Vector3(0, 1, 0), Color(1.0, 0.5, 0.2), 2.5, 7.0)
		var tw: Tween = l.create_tween()
		tw.tween_property(l, "light_energy", 0.0, 0.6)
		tw.tween_callback(l.queue_free)

static func dust(z: PlanetZone, p: Vector3, size: float, color: Color = Color(0.8, 0.68, 0.48)) -> void:
	if not _ok(z):
		return
	var m: Material = Kit.mat("fx_dust_%s" % color.to_html(false), Color(color.r, color.g, color.b, 0.55), 1.0)
	for i: int in 3:
		_puff(z, p + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)) * size * 0.5, size * randf_range(0.6, 1.1), m, 1.2, 0.8)

static func spark(z: PlanetZone, p: Vector3, color: Color, size: float = 0.6) -> void:
	if not _ok(z):
		return
	var m: Material = Kit.unshaded("fx_spark_%s" % color.to_html(false), color, 3.0)
	var s: MeshInstance3D = Kit.sphere(z.fx_root, 0.5, p, m)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.scale = Vector3.ONE * size
	var tw: Tween = s.create_tween()
	tw.tween_property(s, "scale", Vector3.ZERO, 0.16)
	tw.tween_callback(s.queue_free)

static func scorch(z: PlanetZone, p: Vector3, size: float) -> void:
	if not _ok(z):
		return
	var g: Vector3 = z.snap(p)
	var q: MeshInstance3D = Kit.cyl(z.fx_root, size, 0.04, g + Vector3(0, 0.06, 0), Kit.mat("fx_scorch", Color(0.03, 0.025, 0.02, 0.8), 1.0), 9)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw: Tween = q.create_tween()
	tw.tween_interval(9.0)
	tw.tween_property(q, "scale", Vector3(0.01, 0.04, 0.01), 2.0)
	tw.tween_callback(q.queue_free)

static func explosion(z: PlanetZone, p: Vector3, size: float) -> void:
	if not _ok(z):
		return
	var core: Material = Kit.unshaded("fx_fire_core", Color(1.0, 0.85, 0.5), 4.0)
	var fire: Material = Kit.unshaded("fx_fire", Color(1.0, 0.42, 0.08), 2.5)
	_puff(z, p, size * 1.1, core, 0.28, 0.2)
	for i: int in 4:
		_puff(z, p + Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * size * 0.45, size * randf_range(0.6, 1.0), fire, 0.5, 0.8)
	for i: int in 4:
		_puff(z, p + Vector3(randf_range(-1, 1), randf_range(0.3, 1.2), randf_range(-1, 1)) * size * 0.5, size * randf_range(0.8, 1.3), Kit.mat("fx_smoke", Color(0.12, 0.11, 0.1, 0.75), 1.0), 2.0, 3.0)
	# debris
	var dm: Material = Kit.mat("fx_debris", Color(0.12, 0.1, 0.09), 0.9)
	for i: int in 5:
		var d: MeshInstance3D = Kit.box(z.fx_root, Vector3.ONE * randf_range(0.12, 0.3) * minf(size, 2.5), p, dm)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir: Vector3 = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(1.5, 4.0) * minf(size, 3.0) * 0.6
		var land: Vector3 = z.snap(p + dir) + Vector3(0, 0.1, 0)
		var tw: Tween = d.create_tween()
		tw.set_parallel(true)
		tw.tween_property(d, "position:x", land.x, 0.7)
		tw.tween_property(d, "position:z", land.z, 0.7)
		tw.tween_property(d, "position:y", p.y + size * 1.2, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(d, "rotation", Vector3(randf() * 9.0, randf() * 9.0, 0), 0.7)
		tw.chain().tween_property(d, "position:y", land.y, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_interval(3.0)
		tw.chain().tween_callback(d.queue_free)
	var l: OmniLight3D = Kit.omni(z.fx_root, p + Vector3(0, 1, 0), Color(1.0, 0.6, 0.25), 8.0 * minf(size, 3.0), 8.0 + size * 4.0)
	var lt: Tween = l.create_tween()
	lt.tween_property(l, "light_energy", 0.0, 0.45)
	lt.tween_callback(l.queue_free)
	scorch(z, p, size * 0.9)

static func rubble(z: PlanetZone, p: Vector3, radius: float) -> void:
	if GameState.headless or not z.active:
		return
	var n: Node3D = Node3D.new()
	n.position = z.snap(p)
	z.fx_root.add_child(n)
	var m: Material = Kit.tmat("fx_rubble", "concrete_wall", Color(0.3, 0.28, 0.26), 0.3)
	for i: int in 9:
		var b: MeshInstance3D = Kit.box(n, Vector3(randf_range(0.5, 1.6), randf_range(0.3, 0.9), randf_range(0.5, 1.6)), Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)) * radius * 0.7, m, Vector3(randf() * 40.0, randf() * 360.0, randf() * 40.0))
	var tw: Tween = n.create_tween()
	tw.tween_interval(25.0)
	tw.tween_property(n, "position:y", n.position.y - 1.5, 3.0)
	tw.tween_callback(n.queue_free)
	for i: int in 3:
		smoke(z, p + Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)) * radius * 0.5, 2.0)

## Weapon fire visual from `from` to `to`; `delay` is the projectile travel time (0 = hitscan).
static func shot(z: PlanetZone, weapon: String, from: Vector3, to: Vector3, delay: float) -> void:
	if not _ok(z):
		return
	match weapon:
		"pistol", "smg", "mg":
			# jitter the visible tracer a little around the true target
			var end: Vector3 = to + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
			var len: float = from.distance_to(end)
			var m: Material = Kit.unshaded("fx_tracer", Color(1.0, 0.9, 0.55), 2.5)
			var tr: MeshInstance3D = Kit.box(z.fx_root, Vector3(0.05, 0.05, minf(len, 5.0)), from, m)
			tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tr.look_at_from_position(from, end, Vector3.UP if absf((end - from).normalized().y) < 0.95 else Vector3.RIGHT)
			var tw: Tween = tr.create_tween()
			tw.tween_property(tr, "position", end, clampf(len / 180.0, 0.04, 0.14))
			tw.tween_callback(tr.queue_free)
			if randf() < 0.5:
				spark(z, end, Color(1.0, 0.85, 0.5), 0.35)
		"staff", "glider":
			var pm: Material = Kit.unshaded("fx_plasma", Color(1.0, 0.55, 0.12), 4.0)
			var b: MeshInstance3D = Kit.sphere(z.fx_root, 0.5, from, pm, Vector3(1, 1, 3.2))
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sz: float = 0.42 if weapon == "staff" else 0.55
			b.scale = Vector3(sz, sz, sz * 3.4)
			b.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
			var glow: OmniLight3D = Kit.omni(b, Vector3.ZERO, Color(1.0, 0.5, 0.15), 2.5, 5.0)
			var tw2: Tween = b.create_tween()
			tw2.tween_property(b, "position", to, maxf(delay, 0.05))
			tw2.tween_callback(func() -> void:
				spark(z, to, Color(1.0, 0.6, 0.2), 1.1)
				if randf() < 0.4:
					scorch(z, to, 0.7)
				b.queue_free())
		"missile":
			var mm: Material = Kit.mat("fx_missile", Color(0.75, 0.76, 0.72), 0.4, 0.6)
			var ms: MeshInstance3D = Kit.cyl(z.fx_root, 0.09, 0.8, from, mm, 6)
			ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ms.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
			ms.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			var flame: MeshInstance3D = Kit.sphere(ms, 0.2, Vector3(0, 0.55, 0), Kit.unshaded("fx_fire", Color(1.0, 0.42, 0.08), 2.5), Vector3(1, 2.2, 1))
			var tw3: Tween = ms.create_tween()
			tw3.set_parallel(true)
			tw3.tween_property(ms, "position", to, maxf(delay, 0.05))
			var steps: int = int(maxf(delay, 0.05) / 0.06)
			for i: int in steps:
				tw3.tween_callback(func() -> void:
					if is_instance_valid(ms):
						_puff(z, ms.position, 0.5, Kit.mat("fx_trail", Color(0.85, 0.85, 0.85, 0.6), 1.0), 0.7, 0.3)).set_delay(float(i) * 0.06)
			tw3.chain().tween_callback(func() -> void:
				explosion(z, to, 1.3)
				Audio.play("boom_small", z.id, to, 0.7)
				ms.queue_free())

## Faint dust kicked up by walking units (Abydos etc.).
static func footstep(z: PlanetZone, p: Vector3) -> void:
	if not _ok(z):
		return
	var col: Color = Color(0.85, 0.72, 0.5)
	match z.biome:
		"volcanic": col = Color(0.3, 0.27, 0.26)
		"storm": col = Color(0.6, 0.68, 0.72)
		"forest": col = Color(0.5, 0.45, 0.32)
	_puff(z, p + Vector3(0, 0.15, 0), 0.7, Kit.mat("fx_step_%s" % z.biome, Color(col.r, col.g, col.b, 0.35), 1.0), 0.9, 0.5)
