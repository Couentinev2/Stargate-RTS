extends "res://scripts/units/expedition_gear.gd"
## Six-wheeled expedition surveyor. Local +Z is the front. The rigid deck and
## one tyre are baked separately, leaving the six wheels free to animate.

const PANEL := Color("8c988d")
const RIM := Color("b3bfba")
const CARGO := Color("59614c")
const LAMP := Color("ffdfa1")
const LENS := Color("7ce1ff")

static func _lamp(n: Node3D, p: Vector3, radius: float, c: Color) -> void:
	_disc(n, p, radius*1.47, 4.5, BLACK)
	_disc(n, p+Vector3(0, 0, 1.8), radius*1.24, 3, RIM, true)
	var glass := _disc(n, p+Vector3(0, 0, 3.3), radius, 1.3, c, true)
	glass.material_override = Kit.mat("probe_lamp_" + c.to_html(), c, 0.12, 0.25, c, 1.55)

static func chassis(n: Node3D) -> void:
	# Sloped lower hull and raised, weather-sealed instrument compartments.
	_shell(n, STRAP, [[29, 42, 87], [45, 58, 109], [68, 58, 109], [76, 56, 102]], true, 12, 0.2)
	_shell(n, PANEL, [[51, 56, 108], [70, 60, 110], [85, 58, 97]], false, 12, 0.21)
	_pad(n, Vector3(118, 7, 201), Vector3(0, 86, 0), RIM, Vector3.ZERO, true)
	_pad(n, Vector3(114, 4, 199), Vector3(0, 90, 0), STRAP)
	_pad(n, Vector3(99, 30, 87), Vector3(0, 103, -39), CARGO)
	_pad(n, Vector3(101, 7, 89), Vector3(0, 118, -39), PANEL)
	_pad(n, Vector3(95, 20, 70), Vector3(0, 99, 52), PANEL)
	for s: float in SIDES:
		# Suspension pivots, latches and guards.
		for i: int in 3:
			var z := float(i-1)*79
			_rod(n, Vector3(s*43, 61, z-14), Vector3(s*72, 36, z), 6.5, STRAP, true)
			_rod(n, Vector3(s*43, 61, z+14), Vector3(s*72, 36, z), 6.5, STRAP, true)
		_pad(n, Vector3(31, 6, 209), Vector3(s*69, 78, 0), PANEL)
		_box(n, Vector3(3, 3, 207), Vector3(s*84, 77, 0), BLACK)
		_box(n, Vector3(3.5, 4, 43), Vector3(s*84, 78, 48), OCHRE)
		for z: int in [-73, -18]:
			_box(n, Vector3(5, 18, 7), Vector3(s*50, 108, z), BLACK)
			_box(n, Vector3(6, 6, 6.5), Vector3(s*51, 108, z), RIM, Vector3.ZERO, true)
		_rod(n, Vector3(s*59, 93, -84), Vector3(s*59, 93, 83), 2.6, STRAP, true)
		for z: int in [-84, 0, 83]:
			_rod(n, Vector3(s*59, 80, z), Vector3(s*59, 93, z), 2.4, STRAP, true)
		_lamp(n, Vector3(s*38, 66, 108), 6, LAMP)
		_pad(n, Vector3(9, 13, 12), Vector3(s*35, 43, 108), OCHRE)
		_rod(n, Vector3(s*55, 37, 116), Vector3(s*55, 52, 116), 3, BLACK, true)
	_rod(n, Vector3(-56, 40, 116), Vector3(56, 40, 116), 4.3, BLACK, true)
	_pad(n, Vector3(42, 17, 4), Vector3(0, 65, 110), STRAP)
	for i: int in 5:
		_box(n, Vector3(2.3, 15, 3), Vector3((i-2)*7.5, 65, 112), PANEL)
	# A compact hinged camera mast and two independent optical apertures.
	_disc(n, Vector3(13, 111, 53), 21, 8, STRAP, true, Vector3.ZERO)
	_disc(n, Vector3(13, 118, 53), 17, 8, RIM, true, Vector3.ZERO)
	for s: float in SIDES:
		_rod(n, Vector3(13+s*8, 118, 44), Vector3(13+s*8, 167, 23), 4.2, PANEL, true)
		_rod(n, Vector3(13+s*8, 167, 23), Vector3(13+s*8, 213, 39), 3.7, RIM, true)
		_disc(n, Vector3(13+s*8, 167, 23), 8, 8.5, BLACK, true, Vector3(0, 0, 90))
		_disc(n, Vector3(13+s*12, 167, 23), 4.8, 2, OCHRE, false, Vector3(0, 0, 90))
	_rod(n, Vector3(13, 114, 58), Vector3(13, 168, 31), 3.1, STRAP)
	_rod(n, Vector3(13, 168, 31), Vector3(13, 216, 43), 3.1, STRAP)
	_pad(n, Vector3(51, 28, 37), Vector3(13, 219, 46), STRAP)
	_pad(n, Vector3(54, 9, 41), Vector3(13, 231, 47), RIM)
	_lamp(n, Vector3(5, 218, 65), 7.4, LENS)
	_lamp(n, Vector3(26, 218, 65), 4.4, LAMP)
	_pad(n, Vector3(36, 3, 18), Vector3(13, 235, 45), PANEL)
	# Folded manipulator and grabber on the opposite side of the deck.
	_disc(n, Vector3(-32, 116, 32), 12, 16, BLACK, true, Vector3.ZERO)
	for s: float in SIDES:
		_rod(n, Vector3(-32+s*5, 125, 32), Vector3(-32+s*5, 148, 82), 3.2, RIM, true)
		_rod(n, Vector3(-32+s*5, 148, 82), Vector3(-32+s*5, 156, 50), 2.8, OCHRE)
		_rod(n, Vector3(-32+s*5, 156, 50), Vector3(-32+s*9, 160, 33), 2.4, STRAP, true)
		_rod(n, Vector3(-32+s*9, 160, 33), Vector3(-32+s*5, 159, 22), 2.1, STRAP, true)
	_disc(n, Vector3(-32, 148, 82), 6.5, 17, STRAP, true, Vector3(0, 0, 90))
	# Antenna dish, braces, whip and caution beacon.
	_rod(n, Vector3(-8, 116, -47), Vector3(-8, 150, -52), 6, STRAP, true)
	var base := Vector3(-8, 153, -52)
	var tilt := Vector3(39, -38, 0)
	var frame := Basis.from_euler(tilt*PI/180.0)
	_shell(n, PANEL, [[-5, 7, 7], [-3, 17, 17], [5, 32, 32], [6.4, 32, 32]], true, 20, 1, base, tilt)
	_disc(n, base+frame.y*6.6, 30.6, 0.8, RIM, false, tilt)
	for i: int in 3:
		var a := TAU*float(i)/3.0
		_rod(n, base+frame*Vector3(cos(a)*26, 7, sin(a)*26), base+frame.y*22, 1.2, STRAP, true)
	_disc(n, base+frame.y*22, 4.6, 9, BLACK, false, tilt)
	_rod(n, Vector3(42, 119, -68), Vector3(50, 232, -85), 1.25, BLACK)
	_rod(n, Vector3(50, 232, -85), Vector3(50.4, 238, -86), 1.7, OCHRE)
	_disc(n, Vector3(-42, 126, -67), 7, 12, BLACK, false, Vector3.ZERO)
	var beacon := _disc(n, Vector3(-42, 136, -67), 6, 11, OCHRE, false, Vector3.ZERO)
	beacon.material_override = Kit.mat("probe_beacon", OCHRE, 0.2, 0, OCHRE, 2.1)

static func tyre(n: Node3D) -> void:
	_shell(n, BLACK, [[-15, 22, 22], [-14, 30, 30], [-10, 34, 34], [10, 34, 34], [14, 30, 30], [15, 22, 22]], false, 20)
	for s: float in SIDES:
		_disc(n, Vector3(0, 15*s, 0), 22, 2, STRAP, false, Vector3.ZERO)
		_disc(n, Vector3(0, 16*s, 0), 17, 3, PANEL, true, Vector3.ZERO)
		_disc(n, Vector3(0, 17*s, 0), 13, 3, BLACK, true, Vector3.ZERO)
		_disc(n, Vector3(0, 19*s, 0), 8, 4, STEEL, true, Vector3.ZERO)
		_disc(n, Vector3(0, 21*s, 0), 4, 3, OCHRE, false, Vector3.ZERO)
		for i: int in 16:
			var a := TAU*float(i)/16.0
			_box(n, Vector3(8, 14, 4.3), Vector3(34*sin(a), s*6, 34*cos(a)), Color("20252a"), Vector3(0, rad_to_deg(a), s*22))