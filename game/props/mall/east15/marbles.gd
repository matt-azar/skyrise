extends Prop
## A marble run whose chimes play an old round. Every ramp is one bar long. Let
## another marble go when the lamp blinks and it comes in as the second voice.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const BAR := 1.7 # Seconds.
const BARS := 8
const HALF := 0.76
const HIGH := 2.12 # The upper end of the first ramp.
const DROP := 0.205 # From ramp to ramp.
const FALL := 0.07 # Along one ramp.
const OUT := 0.075 # From the board.
const TURN := 0.1 # The part of a bar spent dropping to the next ramp.
const SLACK := 0.4
## Frere Jacques. [beat, note counted from C]. Each line is played twice.
const TUNE: Array[Array] = [
	[[0, 0], [1, 2], [2, 4], [3, 0]],
	[[0, 4], [1, 5], [2, 7]],
	[[0, 7], [0.5, 9], [1, 7], [1.5, 5], [2, 4], [3, 0]],
	[[0, 0], [1, -5], [2, 0]],
]
const TINTS: Dictionary[int, String] = {-5: "#6a3a8a", 0: "#d8443c", 2: "#f07830", 4: "#f0b040", 5: "#5aa860", 7: "#1f8a86", 9: "#3a5fb0"}

var voices := 0 # Marbles that came in on time, one after another.

var _marbles: Array[Array] = [] # Node, seconds, next chime.
var _chimes: Array[Array] = [] # Seconds, note, number.
var _many: MultiMesh
var _lit: Dictionary[int, float] = {}
var _last := -100.0
var _clock := 0.0
var _lamp: MeshInstance3D
var _roll: AudioStreamPlayer3D
var _in_tray := 6
var _tray: MultiMesh
var _gate: Node3D


func _ready() -> void:
	Kit.gather(self)
	var kit := Kit.new()
	for bar: int in BARS:
		var a := path(bar * BAR + 0.001)
		var b := path((bar + 1.0 - TURN) * BAR)
		var middle := (a + b) / 2.0
		var slope := rad_to_deg(atan2(b.y - a.y, b.x - a.x))
		var place := Kit.turned(middle.x, middle.y - 0.02, OUT, Vector3(0, 0, slope))
		kit.box(Vector3(a.distance_to(b) + 0.04, 0.012, 0.05), place, ["#f4e3cc", "#eaa888"][bar % 2])
		kit.box(Vector3(a.distance_to(b) + 0.04, 0.02, 0.006), place * Kit.at(0, 0.008, 0.026), "#d86c9c")
		var side := 1.0 if bar % 2 == 0 else -1.0
		if bar < BARS - 1: # A cheek that catches the marble and turns it round.
			kit.box(Vector3(0.012, 0.17, 0.05), Kit.at(side * (HALF + 0.035), b.y - 0.04, OUT), "#d86c9c")
		for note: Array in TUNE[bar / 2]:
			_chimes.append([(bar + float(note[0]) / 4.0 * (1.0 - TURN)) * BAR + 0.04, int(note[1]), _chimes.size()])
	part(kit.mesh(0.4), Vector3.ZERO)
	_many = _set_of(_chimes.size(), 0.0)
	_tray = _set_of(8, 0.02)
	_gate = pivot(Vector3(-HALF - 0.02, HIGH + 0.07, OUT))
	box(Vector3(0.012, 0.09, 0.05), Vector3.ZERO, "#f0b040 r0.3", _gate)
	_lamp = ball(0.03, Vector3(0.62, 2.3, 0.06), "#ffffff")
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	_lamp.mesh.surface_set_material(0, glow)
	_roll = loop("loop_mall_toys_rolling", Vector3(0, 1.4, 0.1), -22.0, 8.0)
	handle("Let a marble go", Vector3(1.9, 1.75, 0.05), Vector3(0, 1.45, 0.14), func(_player: Player) -> void: _release())
	_paint()


func _set_of(count: int, _size: float) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var kit := Kit.new()
	if _size > 0.0:
		kit.ball(Vector3.ONE * _size * 1.7, Transform3D.IDENTITY, "#ffffff", 10)
	else:
		kit.box(Vector3(0.026, 1.0, 0.012), Transform3D.IDENTITY, "#ffffff")
	many.mesh = kit.mesh(0.25, 0.1)
	many.instance_count = count
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	return many


## Where a marble is, that many seconds after it was let go.
static func path(seconds: float) -> Vector3:
	var bar := clampi(floori(seconds / BAR), 0, BARS - 1)
	var along := clampf(seconds / BAR - bar, 0.0, 1.0)
	var side := 1.0 if bar % 2 == 0 else -1.0
	var top := HIGH - bar * DROP
	if along < 1.0 - TURN:
		var share := along / (1.0 - TURN)
		return Vector3(side * lerpf(-HALF, HALF, share), top - FALL * share, OUT)
	var fall := (along - 1.0 + TURN) / TURN
	return Vector3(side * HALF, top - FALL - (DROP - FALL) * fall * fall, OUT)


func _release() -> void:
	if _marbles.size() >= 6:
		Captions.say(self, "All the marbles are out. Give them a moment.")
		return
	var since := _clock - _last
	var beats := since / (2.0 * BAR)
	if _marbles.is_empty() or since > 2.0 * BAR + SLACK:
		voices = 1
	elif absf(beats - 1.0) * 2.0 * BAR < SLACK:
		voices += 1
		Captions.say(self, ["", "", "Two voices.", "Three voices. Hold your nerve.", "Four voices. A perfect round, and nobody singing."][clampi(voices, 0, 4)])
		if voices == 4:
			sound("mall_toys_prize", Vector3(0, 2.2, 0.1), -10.0)
			Facts.put("mall_toys.round")
	else:
		voices = 1
	_last = _clock
	var tints: Array[String] = ["#d8443c", "#3a5fb0", "#5aa860", "#f0b040", "#d86c9c", "#58e0d8"]
	var marble := ball(0.017, path(0.0), tints[_marbles.size()] + " r0.1")
	marble.visibility_range_end = 0.0
	_marbles.append([marble, 0.0, 0])
	sound("mall_toys_marble", Vector3(-HALF, HIGH, 0.1), -8.0)
	var tween := create_tween()
	tween.tween_property(_gate, "position:y", HIGH + 0.14, 0.08)
	tween.tween_property(_gate, "position:y", HIGH + 0.07, 0.25)
	if not _roll.playing:
		_roll.play()


func _process(delta: float) -> void:
	if _marbles.is_empty() and _lit.is_empty():
		return
	_clock += delta
	for run: Array in _marbles.duplicate():
		run[1] += delta
		(run[0] as Node3D).position = path(run[1])
		(run[0] as Node3D).rotation.z -= delta * 20.0
		while run[2] < _chimes.size() and run[1] >= _chimes[run[2]][0]:
			var chime := _chimes[run[2]]
			_lit[chime[2]] = 1.0
			sound("mall_toys_chime", path(chime[0]), -9.0, pow(2.0, float(chime[1]) / 12.0))
			run[2] += 1
		if run[1] >= BARS * BAR:
			(run[0] as Node).queue_free()
			_marbles.erase(run)
			sound("mall_toys_marble", Vector3(-0.6, 0.55, 0.1), -10.0, 0.9)
			if _marbles.is_empty():
				_roll.stop()
	for i: int in _lit.keys():
		_lit[i] -= delta * 1.6
		if _lit[i] <= 0.0:
			_lit.erase(i)
	_paint()


func _paint() -> void:
	for i: int in _chimes.size():
		var note: int = _chimes[i][1]
		var long := 0.105 - note * 0.0035
		var at := path(_chimes[i][0])
		var lit: float = _lit.get(i, 0.0)
		var swing := sin(lit * 26.0) * lit * 0.2
		_many.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, swing).scaled(Vector3(1, long, 1)), Vector3(at.x, at.y + 0.028 + long / 2.0, OUT - 0.035)))
		_many.set_instance_color(i, Color(TINTS[note]) * (1.0 + lit * 1.6))
	for i: int in _tray.instance_count:
		var there := i < _tray.instance_count - _marbles.size()
		_tray.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.0 if there else 0.001)), Vector3(-0.7 + i * 0.036, 0.505, OUT)))
		_tray.set_instance_color(i, Color(["#d8443c", "#3a5fb0", "#5aa860", "#f0b040", "#d86c9c", "#58e0d8"][i % 6]))
	var since := _clock - _last
	var now := not _marbles.is_empty() and absf(since - 2.0 * BAR) < SLACK
	var paint := _lamp.mesh.surface_get_material(0) as StandardMaterial3D
	paint.albedo_color = Color("50e878") if now else Color("5a4a40")
	paint.emission = paint.albedo_color
	paint.emission_energy_multiplier = 3.0 if now else 0.15
