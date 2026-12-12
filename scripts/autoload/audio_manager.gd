extends Node
## Procedurally synthesized sound effects and ambience (no external audio files).

const RATE: int = 22050
const POOL: int = 24

var enabled: bool = true
var active_zone: String = ""
var listener_pos: Vector3 = Vector3.ZERO
var _cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last_played: Dictionary = {}
var _ambient: AudioStreamPlayer
var _loops: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		enabled = false
		return
	for i: int in POOL:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_ambient = AudioStreamPlayer.new()
	add_child(_ambient)
	for i2: int in 2:
		var mp: AudioStreamPlayer = AudioStreamPlayer.new()
		mp.volume_db = -80.0
		add_child(mp)
		_music.append(mp)
	_music_next("calm")

# ------------------------------------------------------------------ music
## CC0 orchestral tracks (see CREDITS.md). "calm" plays while building and exploring; "battle" takes over
## when there is fighting on the planet being viewed, and hands back about 15 s after the last shot.
const MUSIC: Dictionary = {
	"calm": ["march.ogg", "chest_of_adventure.mp3", "treasure_hunter.mp3"],
	"battle": ["war_theme.ogg", "war_theme_2.ogg"]}
const MUSIC_FADE: float = 2.5
const BATTLE_HOLD: float = 15.0

var _music: Array[AudioStreamPlayer] = []
var _music_cur: int = 0
var _music_mood: String = ""
var _music_idx: Dictionary = {"calm": -1, "battle": -1}
var _combat_t: float = 0.0
var _combat_hits: int = 0

## Called when something is hit: sustained fighting on the viewed planet switches to battle music.
func note_combat(zone_id: String) -> void:
	if zone_id != active_zone:
		return
	_combat_hits += 1
	if _combat_hits >= 4:
		_combat_t = BATTLE_HOLD

func music_mood() -> String:
	return _music_mood

func _music_next(mood: String) -> void:
	var list: Array = MUSIC[mood]
	_music_idx[mood] = (int(_music_idx[mood]) + 1) % list.size()
	var path: String = "res://assets/audio/music/" + str(list[_music_idx[mood]])
	if not ResourceLoader.exists(path):
		return
	var st: AudioStream = load(path)
	_music_mood = mood
	_music_cur = 1 - _music_cur
	var p: AudioStreamPlayer = _music[_music_cur]
	p.stream = st
	p.volume_db = -80.0
	p.play()

func _process(delta: float) -> void:
	if not enabled or _music.is_empty():
		return
	_combat_t = maxf(0.0, _combat_t - delta)
	if _combat_t <= 0.0:
		_combat_hits = 0
	var want: String = "battle" if _combat_t > 0.0 else "calm"
	var cur: AudioStreamPlayer = _music[_music_cur]
	if want != _music_mood or not cur.playing:
		_music_next(want)
		cur = _music[_music_cur]
	var target: float = Settings.music_volume * (0.5 if _music_mood == "calm" else 0.62)
	for i: int in 2:
		var p: AudioStreamPlayer = _music[i]
		var lin: float = db_to_linear(p.volume_db)
		var goal: float = target if i == _music_cur else 0.0
		lin = move_toward(lin, goal, delta * maxf(target, 0.2) / MUSIC_FADE)
		p.volume_db = linear_to_db(maxf(lin, 0.0001))
		if i != _music_cur and lin <= 0.0002 and p.playing:
			p.stop()

func play_ui(sound: String, vol: float = 1.0) -> void:
	_play(sound, vol, 1.0)

## Positional-ish playback: only audible on the active planet, attenuated by distance to the camera focus.
func play(sound: String, zone_id: String, pos: Vector3, vol: float = 1.0) -> void:
	if not enabled or zone_id != active_zone:
		return
	var d: float = Vector2(pos.x - listener_pos.x, pos.z - listener_pos.z).length()
	var att: float = clampf(1.0 - (d - 20.0) / 140.0, 0.0, 1.0)
	if att <= 0.02:
		return
	_play(sound, vol * att * att, _rng.randf_range(0.94, 1.06))

func _play(sound: String, vol: float, pitch: float) -> void:
	if not enabled:
		return
	var now: int = Time.get_ticks_msec()
	if _last_played.has(sound) and now - int(_last_played[sound]) < 45:
		return
	_last_played[sound] = now
	var st: AudioStream = _stream(sound)
	if st == null:
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL
	p.stream = st
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(maxf(vol * Settings.sfx_volume, 0.0001))
	p.play()

func loop_start(key: String, sound: String, vol: float = 1.0) -> void:
	if not enabled or _loops.has(key):
		return
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	add_child(p)
	p.stream = _stream(sound)
	p.volume_db = linear_to_db(maxf(vol * Settings.sfx_volume, 0.0001))
	p.play()
	_loops[key] = p

func loop_stop(key: String) -> void:
	if _loops.has(key):
		(_loops[key] as AudioStreamPlayer).queue_free()
		_loops.erase(key)

func loops_stop_all() -> void:
	for k: String in _loops.keys():
		loop_stop(k)

func set_ambient(biome: String) -> void:
	if not enabled:
		return
	var st: AudioStream = _stream("amb_" + biome)
	if st == null:
		_ambient.stop()
		return
	_ambient.stream = st
	_ambient.volume_db = linear_to_db(maxf(0.5 * Settings.ambient_volume, 0.0001))
	_ambient.play()

func stop_ambient() -> void:
	if enabled:
		_ambient.stop()

## CC0 recordings that replace or add to the synth set (see CREDITS.md). Several files = random variant.
const RECORDED: Dictionary = {
	"hit": ["hit.ogg", "hit_2.ogg"], "build": ["build.ogg"],
	"place": ["place.ogg"], "thud": ["thud.ogg"], "blast_door": ["blast_door.ogg"], "iris": ["iris.ogg"],
	"staff": ["staff.mp3"], "glider": ["glider.mp3"], "hyperspace_rec": ["hyperspace_rec.mp3"], "promote": ["promote.mp3"],
	"x302": ["x302.mp3"], "capital_beam": ["capital_beam.mp3"],
}

func _stream(sound: String) -> AudioStream:
	if RECORDED.has(sound):
		var files: Array = RECORDED[sound]
		var f: String = str(files[_rng.randi_range(0, files.size() - 1)])
		var key: String = "rec_" + f
		if not _cache.has(key):
			var path: String = "res://assets/audio/" + f
			_cache[key] = load(path) if ResourceLoader.exists(path) else null
		if _cache[key] != null:
			return _cache[key]
	if _cache.has(sound):
		return _cache[sound]
	var st: AudioStreamWAV = _synth(sound)
	_cache[sound] = st
	return st

func _make(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	for i: int in n:
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var st: AudioStreamWAV = AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = bytes
	if loop:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = n
	return st

## Generic layered generator: noise through a one-pole lowpass + pitched oscillator with envelopes.
func _gen(dur: float, f0: float, f1: float, tone: float, noise: float, lp0: float, lp1: float, attack: float, decay_pow: float, square: bool = false) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var ph: float = 0.0
	var lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / float(n)
		var env: float = minf(t / maxf(attack, 0.0001), 1.0) * pow(1.0 - t, decay_pow)
		var f: float = lerpf(f0, f1, t)
		ph += f / RATE
		var osc: float = sin(ph * TAU)
		if square:
			osc = 1.0 if osc > 0.0 else -1.0
		var a: float = lerpf(lp0, lp1, t)
		lp += a * (_rng.randf_range(-1.0, 1.0) - lp)
		out[i] = (osc * tone + lp * noise) * env
	return out

func _mix(a: PackedFloat32Array, b: PackedFloat32Array, offset_s: float = 0.0, gain: float = 1.0) -> PackedFloat32Array:
	var off: int = int(offset_s * RATE)
	if a.size() < off + b.size():
		a.resize(off + b.size())
	for i: int in b.size():
		a[off + i] += b[i] * gain
	return a

func _loopify(s: PackedFloat32Array) -> PackedFloat32Array:
	# crossfade the tail into the head so the loop is seamless
	var n: int = s.size()
	var f: int = mini(n / 4, RATE / 2)
	for i: int in f:
		var k: float = float(i) / float(f)
		s[i] = s[i] * k + s[n - f + i] * (1.0 - k)
	s.resize(n - f)
	return s

func _synth(sound: String) -> AudioStreamWAV:
	_rng.seed = hash(sound)
	match sound:
		"chevron":
			var s: PackedFloat32Array = _gen(0.55, 95.0, 48.0, 0.9, 0.5, 0.25, 0.02, 0.01, 2.2)
			return _make(_mix(s, _gen(0.12, 900.0, 300.0, 0.25, 0.7, 0.6, 0.2, 0.005, 2.0), 0.0, 0.6))
		"chevron_lock":
			var s2: PackedFloat32Array = _gen(0.9, 80.0, 38.0, 1.0, 0.6, 0.3, 0.02, 0.01, 2.0)
			return _make(_mix(s2, _gen(0.2, 1200.0, 200.0, 0.3, 0.8, 0.7, 0.2, 0.005, 2.0), 0.05, 0.7))
		"ring":
			return _make(_loopify(_gen(2.0, 62.0, 62.0, 0.25, 0.9, 0.06, 0.06, 0.2, 0.0)), true)
		"kawoosh":
			var k: PackedFloat32Array = _gen(2.2, 60.0, 30.0, 0.5, 1.0, 0.02, 0.5, 0.25, 1.4)
			return _make(_mix(k, _gen(1.2, 300.0, 900.0, 0.12, 0.7, 0.5, 0.05, 0.3, 1.5), 0.25, 0.8))
		"hum":
			var h: PackedFloat32Array = _gen(3.0, 82.0, 82.0, 0.3, 0.35, 0.03, 0.03, 0.1, 0.0)
			h = _mix(h, _gen(3.0, 123.5, 123.0, 0.18, 0.0, 0.1, 0.1, 0.1, 0.0))
			return _make(_loopify(_mix(h, _gen(3.0, 329.0, 331.0, 0.05, 0.2, 0.4, 0.4, 0.1, 0.0))), true)
		"splash":
			return _make(_gen(0.45, 500.0, 1400.0, 0.12, 0.8, 0.1, 0.6, 0.08, 1.5))
		"shutdown":
			return _make(_gen(1.3, 700.0, 40.0, 0.25, 0.9, 0.5, 0.01, 0.05, 1.2))
		"klaxon":
			var kl: PackedFloat32Array = PackedFloat32Array()
			for i: int in 3:
				kl = _mix(kl, _gen(0.42, 380.0, 520.0, 0.32, 0.0, 0.1, 0.1, 0.05, 0.25, true), float(i) * 0.5)
			return _make(kl)
		"pistol":
			return _make(_gen(0.14, 420.0, 120.0, 0.3, 1.0, 0.9, 0.1, 0.003, 2.5))
		"smg":
			return _make(_gen(0.11, 300.0, 90.0, 0.35, 1.0, 0.95, 0.12, 0.002, 2.2))
		"mg":
			return _make(_gen(0.16, 190.0, 60.0, 0.5, 1.0, 0.8, 0.08, 0.002, 2.0))
		"staff":
			return _make(_gen(0.42, 950.0, 130.0, 0.5, 0.55, 0.5, 0.05, 0.01, 1.6, true), false)
		"glider":
			return _make(_gen(0.3, 1500.0, 500.0, 0.4, 0.4, 0.5, 0.1, 0.01, 1.4, true))
		"missile":
			return _make(_gen(0.9, 140.0, 320.0, 0.2, 1.0, 0.1, 0.5, 0.05, 1.2))
		"explosion":
			return _make(_gen(1.3, 70.0, 28.0, 0.9, 1.0, 0.35, 0.01, 0.004, 1.8))
		"boom_small":
			return _make(_gen(0.5, 110.0, 40.0, 0.7, 1.0, 0.4, 0.02, 0.004, 2.0))
		"hit":
			return _make(_gen(0.09, 220.0, 90.0, 0.3, 0.8, 0.5, 0.1, 0.002, 2.0))
		"death":
			return _make(_gen(0.35, 240.0, 110.0, 0.35, 0.25, 0.15, 0.05, 0.03, 1.5))
		"click":
			return _make(_gen(0.05, 1300.0, 900.0, 0.4, 0.2, 0.5, 0.5, 0.002, 2.0))
		"order":
			# a radio key-up: a short burst of static and a confirmation beep
			return _make(_mix(_gen(0.13, 900.0, 900.0, 0.0, 0.45, 0.55, 0.55, 0.002, 0.5), _gen(0.05, 1500.0, 1500.0, 0.25, 0.0, 0.5, 0.5, 0.003, 1.2), 0.09, 0.9))
		"error":
			return _make(_gen(0.25, 160.0, 120.0, 0.4, 0.0, 0.1, 0.1, 0.01, 0.6, true))
		"alert":
			var al: PackedFloat32Array = _gen(0.16, 880.0, 880.0, 0.35, 0.0, 0.1, 0.1, 0.01, 0.8)
			return _make(_mix(al, _gen(0.22, 660.0, 660.0, 0.35, 0.0, 0.1, 0.1, 0.01, 1.0), 0.18))
		"discovery":
			var d: PackedFloat32Array = PackedFloat32Array()
			var notes: Array = [392.0, 523.3, 659.3, 784.0, 1046.5]
			for i: int in notes.size():
				d = _mix(d, _gen(0.9, float(notes[i]), float(notes[i]), 0.22, 0.0, 0.1, 0.1, 0.01, 2.0), float(i) * 0.13)
			return _make(d)
		"promote":
			var pr: PackedFloat32Array = _gen(0.12, 880.0, 880.0, 0.25, 0.0, 0.2, 0.2, 0.005, 1.5)
			return _make(_mix(pr, _gen(0.25, 1320.0, 1320.0, 0.25, 0.0, 0.2, 0.2, 0.005, 1.5), 0.09))
		"fanfare":
			# rising brass-like triads over a low drum roll
			var ff: PackedFloat32Array = _gen(2.6, 65.0, 55.0, 0.35, 0.8, 0.1, 0.05, 0.05, 0.9)
			var chords: Array = [[261.6, 329.6, 392.0], [293.7, 370.0, 440.0], [392.0, 493.9, 587.3, 784.0]]
			for ci: int in chords.size():
				for nf: float in chords[ci]:
					var ln: float = 0.55 if ci < 2 else 1.6
					ff = _mix(ff, _gen(ln, nf, nf, 0.13, 0.05, 0.35, 0.2, 0.02, 1.4 if ci < 2 else 0.9), 0.25 + float(ci) * 0.42)
			return _make(ff)
		"rings":
			# five falling metallic chimes over a rising hum
			var rg: PackedFloat32Array = _gen(1.4, 180.0, 420.0, 0.35, 0.15, 0.3, 0.5, 0.1, 1.0)
			for ri: int in 5:
				rg = _mix(rg, _gen(0.35, 1400.0 - float(ri) * 120.0, 900.0 - float(ri) * 80.0, 0.3, 0.1, 0.6, 0.4, 0.005, 1.8), 0.05 + float(ri) * 0.09)
			return _make(rg)
		"thunder":
			# distant rolling thunder: low noise rumble with a crack at the start
			var th: PackedFloat32Array = _gen(3.2, 70.0, 35.0, 0.15, 1.0, 0.12, 0.03, 0.01, 0.7)
			return _make(_mix(th, _gen(0.4, 300.0, 120.0, 0.1, 1.0, 0.5, 0.2, 0.002, 2.0), 0.0))
		"hyperspace":
			var hy: PackedFloat32Array = _gen(1.8, 60.0, 520.0, 0.5, 0.6, 0.15, 0.6, 0.15, 0.8)
			return _make(_mix(hy, _gen(0.9, 900.0, 140.0, 0.25, 0.5, 0.5, 0.1, 0.02, 1.2), 0.7))
		"complete":
			var c: PackedFloat32Array = _gen(0.18, 523.0, 523.0, 0.3, 0.0, 0.1, 0.1, 0.01, 1.2)
			return _make(_mix(c, _gen(0.3, 784.0, 784.0, 0.3, 0.0, 0.1, 0.1, 0.01, 1.5), 0.12))
		"build":
			return _make(_gen(0.12, 520.0, 260.0, 0.4, 0.7, 0.7, 0.2, 0.002, 2.5))
		"place":
			return _make(_gen(0.25, 120.0, 60.0, 0.7, 0.6, 0.3, 0.05, 0.005, 2.0))
		"iris":
			return _make(_gen(0.9, 900.0, 1500.0, 0.1, 0.9, 0.7, 0.3, 0.1, 0.8, true))
		"thud":
			return _make(_gen(0.4, 75.0, 35.0, 1.0, 0.7, 0.3, 0.02, 0.003, 2.2))
		"grind":
			var gr: PackedFloat32Array = _gen(4.6, 48.0, 40.0, 0.45, 0.9, 0.06, 0.04, 0.3, 0.15)
			return _make(_mix(gr, _gen(4.6, 160.0, 120.0, 0.15, 0.4, 0.2, 0.15, 0.3, 0.2, true), 0.0, 0.5))
		"collapse":
			return _make(_gen(1.8, 50.0, 30.0, 0.5, 1.0, 0.2, 0.02, 0.02, 1.2))
		"amb_desert":
			return _make(_loopify(_wind(6.0, 0.035, 0.5)), true)
		"amb_forest":
			return _make(_loopify(_birds(_wind(7.0, 0.02, 0.3))), true)
		"amb_bunker":
			var b: PackedFloat32Array = _gen(4.0, 60.0, 60.0, 0.12, 0.25, 0.015, 0.015, 0.1, 0.0)
			return _make(_loopify(_mix(b, _gen(4.0, 120.0, 120.0, 0.05, 0.0, 0.1, 0.1, 0.1, 0.0))), true)
		"amb_volcanic":
			return _make(_loopify(_mix(_wind(6.0, 0.012, 0.6), _gen(6.0, 38.0, 42.0, 0.2, 0.0, 0.1, 0.1, 0.2, 0.0))), true)
		"amb_storm":
			return _make(_loopify(_mix(_wind(6.0, 0.06, 0.5), _gen(6.0, 100.0, 100.0, 0.0, 0.3, 0.7, 0.7, 0.1, 0.0))), true)
	return null

func _wind(dur: float, lp_base: float, gain: float) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var gust: float = 0.6 + 0.4 * sin(t * 0.9) * sin(t * 0.37 + 1.0)
		lp += lp_base * (0.6 + gust) * (_rng.randf_range(-1.0, 1.0) - lp)
		out[i] = lp * gain * gust * 3.0
	return out

func _birds(base: PackedFloat32Array) -> PackedFloat32Array:
	for i: int in 9:
		var f: float = _rng.randf_range(2200.0, 4200.0)
		var chirp: PackedFloat32Array = _gen(_rng.randf_range(0.07, 0.16), f, f * _rng.randf_range(0.7, 1.4), 0.06, 0.0, 0.1, 0.1, 0.2, 1.0)
		base = _mix(base, chirp, _rng.randf_range(0.2, 5.5))
	return base
