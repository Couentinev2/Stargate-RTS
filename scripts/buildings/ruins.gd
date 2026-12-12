extends RefCounted
const StaticDetail := preload("res://scripts/world/static_detail.gd")
const Plume := preload("res://scripts/buildings/plume.gd")

## Height-sample each group of rubble around the former footprint. Seed by
## world location, independent of gameplay RNG and the order of restoration.
static func build(z: PlanetZone, p: Vector3, cells: Vector2i, faction: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Ruins"
	n.position = p
	z.decor.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([z.id,p,cells])
	var royal := faction=="goauld"
	var w := float(cells.x)*PlanetZone.CELL*.5
	var d := float(cells.y)*PlanetZone.CELL*.5
	var r := clampf(minf(w,d)*.24,.47,1.54)
	var dust := Kit.tmat("ruin_ash","volcanic_rock",Color("#695b52"),.6)
	var masonry := Kit.tmat("ruin_rock","concrete_wall",Color("#90867d"),.5)
	var stone := Kit.tmat("ruin_sand","sandstone_blocks",Color("#c68c62"),.45)
	var metal := Kit.tmat("ruin_metal","metal_plates",Color("#59616a"),.8,.55)
	var gold := Kit.tmat("ruin_gold","gold_worn",Color("#e1a749"),.63,.78)
	var trim := Kit.mat("ruin_line",Color("#ce803f"),.72,.54)
	var frame := stone if royal else metal
	var accent := gold if royal else trim
	# Scattered, flattened char and broken courses of masonry.
	for i in clampi(cells.x*cells.y*2,17,82):
		var q := Vector3(rng.randf_range(-.82,.82)*w,0,rng.randf_range(-.82,.82)*d)
		q.y = z.height_at(p.x+q.x,p.z+q.z)-p.y
		var s := snappedf(rng.randf_range(.26,.98)*r,.08)
		var roll := Vector3(rng.randf_range(-24.,24.),rng.randf()*360.,rng.randf_range(-24.,24.))
		Kit.box(n,Vector3(s*1.65,s*.59,s),q+Vector3.UP*(.18*s),[masonry,dust,frame][i%3],roll)
	# Recognisable fragments outline three corners. Leave the middle low so
	# infantry can still be seen crossing the former building.
	for side: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1)]:
		var q := Vector3(side.x*w*.69,0,side.y*d*.69)
		q.y = z.height_at(p.x+q.x,p.z+q.z)-p.y
		var h := snappedf(r*rng.randf_range(1.35,2.3),.1)
		var angle := rng.randf_range(-19.,19.)
		var post := Node3D.new()
		n.add_child(post)
		post.position = q
		post.rotation_degrees.z = angle
		if royal:
			Kit.pyramid(post,r*1.32,h,r*1.32,Vector3.UP*h*.43,stone,.78)
			Kit.box(post,Vector3(r*1.2,.127,r*1.2),Vector3.UP*h*.73,gold)
			Kit.pyramid(post,r*.95,r*.45,r*.91,Vector3.UP*h*.91,dust,.43,angle)
			Kit.cyl(post,.22*r,.08,Vector3(0,h*.43,r*.61),gold,12,.7,Vector3(90,0,0))
		else:
			for x in [-.11,.11]:
				Kit.box(post,Vector3(.063,h,.28),Vector3(x,h*.48,0),metal)
			Kit.box(post,Vector3(.21,h,.08),Vector3(0,h*.48,0),metal)
			Kit.box(post,Vector3(.31,.121,.32),Vector3(0,h*.73,0),accent)
			Kit.box(post,Vector3(r*1.74,h*.54,.11),Vector3(-side.x*r*.92,h*.27,0),masonry,Vector3(0,0,-side.x*14.))
			Kit.box(post,Vector3(.37*r,r*1.75,.083),Vector3(-side.x*r*.65,h*.44,0),metal,Vector3(17,5,-side.x*53.))
	StaticDetail.flatten(n)
	StaticDetail.batch(n)
	_burnt_ground(n,z,w,d)
	var fire := Node3D.new()
	fire.name = "Cinders"
	n.add_child(fire)
	Plume.add(fire,Vector3(w*.21,.12,-d*.08),r*4.5,.31)
	Plume.add(fire,Vector3(-w*.43,.16,d*.39),r*2.9,.45)
	return n

## A feathered ash stain follows the original ground. No decal projectors,
## texture dependencies, lighting or collision shapes remain at the site.
static var stain: StandardMaterial3D
static func _burnt_ground(n: Node3D,z: PlanetZone,w: float,d: float) -> void:
	if not stain:
		stain = StandardMaterial3D.new()
		stain.vertex_color_use_as_albedo = true
		stain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stain.roughness = 1.
		stain.cull_mode = BaseMaterial3D.CULL_DISABLED
	var size := Vector2i(ceili(w)+2,ceili(d)+2)
	var row_width := 2*size.x+1
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(-size.y,size.y+1):
		for x in range(-size.x,size.x+1):
			var u := n.position.x+x
			var v := n.position.z+y
			var fade := Vector2(float(x)/(w+2.), float(y)/(d+2.)).length()
			var grain := .58+.18*cos(u*3.7+v*1.1)+.17*sin(v*3.6-u)
			surface.set_color(Color(.038,.03,.026,grain*(1.-smoothstep(.57,1.,fade))))
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(x,z.height_at(u,v)-n.position.y+.054,y))
			if x==size.x or y==size.y:
				continue
			var i := (y+size.y)*row_width+x+size.x
			for offset: int in [0,1,row_width,1,row_width+1,row_width]:
				surface.add_index(i+offset)
	var ash := MeshInstance3D.new()
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ash.mesh = surface.commit()
	ash.material_override = stain
	n.add_child(ash)
