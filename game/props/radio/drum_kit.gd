extends LiveInstrument
## A small kit and a pair of brushes. R leaves somebody keeping time, softly,
## two bars at 96, so there is something to play along with.

const BEAT := 0.625
const BAR := BEAT * 4.0
## Where each piece is struck, its sound, how loud, and its key.
const PIECES: Dictionary[String, Dictionary] = {
	"kick": {"at": Vector3(0, 0.3, -0.36), "sound": "radio_drum_kick", "db": 0.0, "key": KEY_SPACE, "reach": 0.24},
	"snare": {"at": Vector3(-0.2, 0.66, 0.2), "sound": "radio_drum_snare", "db": -3.0, "key": KEY_S, "reach": 0.19},
	"sweep": {"at": Vector3(-0.2, 0.66, 0.2), "sound": "radio_drum_sweep", "db": -8.0, "key": KEY_W, "reach": 0.0},
	"hat": {"at": Vector3(-0.58, 0.86, 0.02), "sound": "radio_drum_hat", "db": -9.0, "key": KEY_A, "reach": 0.18},
	"open": {"at": Vector3(-0.58, 0.86, 0.02), "sound": "radio_drum_open", "db": -9.0, "key": KEY_Q, "reach": 0.0},
	"tom": {"at": Vector3(0.02, 0.8, -0.18), "sound": "radio_drum_tom", "db": -3.0, "pitch": 1.25, "key": KEY_D, "reach": 0.17},
	"floor": {"at": Vector3(0.5, 0.6, 0.2), "sound": "radio_drum_tom", "db": -1.0, "pitch": 0.8, "key": KEY_F, "reach": 0.21},
	"ride": {"at": Vector3(0.6, 0.99, -0.22), "sound": "radio_drum_ride", "db": -8.0, "key": KEY_J, "reach": 0.27},
	"crash": {"at": Vector3(-0.42, 1.2, -0.38), "sound": "radio_drum_crash", "db": -7.0, "key": KEY_K, "reach": 0.23},
}
const CYMBALS: Dictionary[String, Array] = { # Middle, radius, lean.
	"hat": [Vector3(-0.58, 0.84, 0.02), 0.178, 0.0],
	"ride": [Vector3(0.6, 0.96, -0.22), 0.255, 0.22],
	"crash": [Vector3(-0.42, 1.17, -0.38), 0.215, 0.2],
}
const REST: Array[Vector3] = [Vector3(-0.26, 0.7, 0.24), Vector3(-0.1, 0.7, 0.26)]

var keeping := false

var _discs: Dictionary[String, Node3D] = {}
var _sway: Dictionary[String, float] = {}
var _swing := 0.0
var _hat_top: Node3D
var _beater: Node3D
var _heads: Dictionary[String, MeshInstance3D] = {}
var _brushes: Array[Node3D] = []
var _hops: Array[Tween] = [null, null]
var _hand := 0
var _time: AudioStreamPlayer3D
var _beat := -1
var _layers: PackedInt32Array = []


func _ready() -> void:
	set_up("drums", 14, Vector3(0, 0.7, 0))
	_layers.resize(14)
	var ids: Array[String] = []
	for piece: Dictionary in PIECES.values():
		if piece.sound not in ids:
			ids.append(piece.sound)
	ids.append("radio_drum_foot")
	load_sounds(ids)
	_time = loop("loop_radio_brushes", Vector3(0, 0.75, 0), -4.0, 24.0)
	for id: String in CYMBALS:
		_make_cymbal(id)
	_beater = pivot(Vector3(0.0, 0.06, -0.13))
	cylinder(0.005, 0.24, Vector3(0, 0.12, 0), "chrome", _beater)
	ball(0.026, Vector3(0, 0.25, 0), "#d8ccb0 r0.9", _beater)
	_beater.rotation.x = 0.35
	for side: int in 2:
		var brush := pivot(REST[side])
		brush.rotation = Vector3(0, 0.5 if side == 0 else -0.35, 0)
		var grip := cylinder(0.0065, 0.15, Vector3(0, 0.035, 0.18), "#1c1a18 r0.7", brush)
		grip.rotation.x = PI / 2.0 - 0.2
		for i: int in 7:
			var wire := cylinder(0.0009, 0.13, Vector3((i - 3) * 0.006, 0.01, 0.05), "#c8c8c8 r0.3 m0.9", brush)
			wire.rotation = Vector3(PI / 2.0 - 0.14, 0, 0)
			wire.rotation.y = (i - 3) * -0.09
		_brushes.append(brush)
	instrument("Sit in on drums", Vector3(1.1, 0.35, 0.65), Vector3(0, 0.72, 0.06), Vector3(0, 1.42, 0.98), Vector3(0, 0.76, -0.12))
	set_process(false)


func play(data: Array, layer: int) -> void:
	var id := String(data[0])
	if not PIECES.has(id):
		return
	var piece: Dictionary = PIECES[id]
	var how_loud := float(data[1])
	var voice := sing(piece.sound, float(piece.db) + linear_to_db(how_loud), float(piece.get("pitch", 1.0)))
	_pool[voice].position = piece.at
	_layers[voice] = layer
	match id:
		"kick":
			_beater.rotation.x = -0.1
			create_tween().tween_property(_beater, "rotation:x", 0.35, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"open":
			_lift_hat(0.02)
			_sway["hat"] = 0.11
		"hat":
			_lift_hat(0.003)
			_sway["hat"] = 0.03
		"ride", "crash":
			_sway[id] = (0.1 if id == "ride" else 0.24) * how_loud
	if layer < 0 and id != "kick":
		_reach(id)
	set_process(true)


func hush(layer: int) -> void:
	for voice: int in _pool.size():
		if _layers[voice] == layer and _pool[voice].playing:
			damp(voice, 0.4)


func keep_time(now: bool) -> void:
	keeping = now
	if keeping:
		_time.bus = room_bus()
		_time.play()
		set_process(true)
	else:
		_time.stop()
		for side: int in 2:
			_settle(side)
	describe()


func _finish() -> void:
	for side: int in 2:
		_settle(side)


func _keys() -> String:
	return "[Space] Kick  [S] Snare  [W] Stir  [A] [Q] Hat  [D] [F] Toms  [J] Ride  [K] Crash   [R]  %s" % ("Stop the time" if keeping else "Keep time")


func _played(event: InputEvent) -> void:
	var code := key(event)
	if code == KEY_R:
		keep_time(not keeping)
	elif code != 0:
		for id: String in PIECES:
			if PIECES[id].key == code:
				perform([id, snappedf(randf_range(0.8, 1.0), 0.01)])
	elif clicked(event):
		var id := piece_under(event as InputEventMouse)
		if not id.is_empty():
			perform([id, snappedf(randf_range(0.8, 1.0), 0.01)])


func piece_under(event: InputEventMouse) -> String:
	var best := ""
	var nearest := INF
	for id: String in PIECES:
		var reach: float = PIECES[id].reach
		var at := under_mouse(event, Plane(Vector3.UP, (PIECES[id].at as Vector3).y))
		if id == "kick":
			at = under_mouse(event, Plane(Vector3.BACK, 0.0))
			at.z = -0.36
		var away := at.distance_to(PIECES[id].at) / maxf(reach, 0.001)
		if at != Vector3.INF and away < 1.0 and away < nearest:
			nearest = away
			best = id
	return best


func _process(delta: float) -> void:
	_swing += delta
	var busy := keeping
	if keeping:
		var beat := floori(_time.get_playback_position() / BEAT)
		if beat != _beat:
			_beat = beat
			_sway["ride"] = maxf(_sway.get("ride", 0.0), 0.05)
			if beat % 2 == 1:
				_lift_hat(0.012)
		if not played.in_use():
			var turn := TAU * _time.get_playback_position() / (BEAT * 2.0)
			for side: int in 2:
				var way := 1.0 if side == 0 else -1.0
				var middle: Vector3 = PIECES.snare.at
				_brushes[side].position = middle + Vector3(way * -0.045 + cos(turn * way) * 0.05, 0.0, 0.03 + sin(turn * way) * 0.045)
	for id: String in _sway.keys():
		_sway[id] = _sway[id] * exp(-1.7 * delta)
		_discs[id].rotation.x = _sway[id] * sin(_swing * 8.5)
		_discs[id].rotation.z = _sway[id] * 0.6 * cos(_swing * 7.3)
		if _sway[id] < 0.002:
			_sway.erase(id)
		else:
			busy = true
	if not busy:
		set_process(false)


## A thin bowed disc with a raised cup, on its stand's tilt.
func _make_cymbal(id: String) -> void:
	var facts: Array = CYMBALS[id]
	var radius: float = facts[1]
	var lean := pivot(facts[0])
	lean.rotation.x = facts[2]
	var disc := pivot(Vector3.ZERO, lean)
	var outline: Array[Vector2] = [Vector2(radius, -0.012), Vector2(radius * 0.6, 0.002), Vector2(radius * 0.24, 0.008), Vector2(radius * 0.2, 0.018), Vector2(radius * 0.1, 0.026), Vector2(0, 0.028)]
	var under := outline.duplicate()
	under.reverse()
	var full: Array[Vector2] = []
	for point: Vector2 in under:
		full.append(point - Vector2(0, 0.0025))
	full.append_array(outline)
	full = [Vector2(0, 0.024), Vector2(radius * 0.24, 0.005), Vector2(radius, -0.0145), Vector2(radius, -0.012), Vector2(radius * 0.6, 0.002), Vector2(radius * 0.24, 0.008), Vector2(radius * 0.18, 0.02), Vector2(0, 0.028)]
	lathe(full, Vector3.ZERO, "#c89a48 r0.28 m0.85", disc)
	for ring: float in [0.45, 0.62, 0.8]: # Lathe marks.
		lathe([Vector2(radius * ring + 0.001, 0.0), Vector2(radius * ring, 0.0012), Vector2(radius * ring - 0.001, 0.0)], Vector3(0, lerpf(0.0068, -0.0055, (ring - 0.24) / 0.76) - 0.0002, 0), "#8a6428 r0.4 m0.8", disc)
	cylinder(0.009, 0.02, Vector3(0, 0.036, 0), "#2a2320 r0.9", disc)
	_discs[id] = disc
	if id == "hat":
		_hat_top = disc
		var bottom := lathe(full, Vector3(0, -0.006, 0), "#b88a3c r0.32 m0.85", lean)
		bottom.rotation.x = PI


func _lift_hat(by: float) -> void:
	_hat_top.position.y = by
	create_tween().tween_property(_hat_top, "position:y", 0.0, 0.2)


## One hand after the other. The left keeps to the left side where it can.
func _reach(id: String) -> void:
	var at: Vector3 = PIECES[id].at
	_hand = 1 - _hand
	if id in ["ride", "floor"]:
		_hand = 1
	elif id in ["hat", "open"]:
		_hand = 0
	var brush := _brushes[_hand]
	if _hops[_hand] != null:
		_hops[_hand].kill()
	brush.position = at + Vector3(0, 0.005, 0)
	_hops[_hand] = create_tween().set_trans(Tween.TRANS_SINE)
	if id == "sweep":
		_hops[_hand].tween_method(func(part: float) -> void:
			brush.position = at + Vector3(cos(part * TAU) * 0.08, 0.005, sin(part * TAU) * 0.06), 0.0, 1.0, 0.42)
	else:
		_hops[_hand].tween_property(brush, "position", at + Vector3(0, 0.09, 0.03), 0.14)


func _settle(side: int) -> void:
	if _hops[side] != null:
		_hops[side].kill()
	if is_inside_tree():
		_hops[side] = create_tween().set_trans(Tween.TRANS_SINE)
		_hops[side].tween_property(_brushes[side], "position", REST[side], 0.3)
