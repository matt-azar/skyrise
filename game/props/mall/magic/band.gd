extends Prop
## The clockwork band. Each player has a switch, and they all keep one time,
## so any of them can sit out a verse.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const TRACKS: Array[String] = ["loop_mall_magic_band_chimes", "loop_mall_magic_band_tuba", "loop_mall_magic_band_drum", "loop_mall_magic_band_bells"]
const NAMES: Array[String] = ["the chimes", "the horn", "the drum", "the reindeer"]
const LOUD: Array[float] = [-6.0, -9.0, -12.0, -14.0]
const GAP := 0.95
const BEAT := 60.0 / 144.0

var playing: Array[bool] = [false, false, false, false]

var _speakers: Array[AudioStreamPlayer3D] = []
var _switches: Array[Interactable] = []
var _bodies: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _heads: Array[Node3D] = []


func _ready() -> void:
	add_to_group(Kit.WAND)
	set_meta(&"middle", Vector3(0, 0.9, 0.2))
	for i: int in 4:
		var body := pivot(Vector3(_x(i), 0.32, 0))
		_bodies.append(body)
		if i < 3:
			_make_elf(i, body)
		else:
			_make_reindeer(body)
		_speakers.append(loop(TRACKS[i], Vector3(_x(i), 0.9, 0.1), -80.0, 22.0))
		_switches.append(handle("", Vector3(0.7, 1.0, 0.6), Vector3(_x(i), 0.85, 0.1), func(_player: Player) -> void: _toggle(i)))
	_show()


func waved(_player: Player) -> void:
	var on := not playing.has(true)
	for i: int in 4:
		if playing[i] != on:
			_toggle(i)


static func _x(i: int) -> float:
	return (i - 1.5) * GAP


func _make_elf(i: int, body: Node3D) -> void:
	var coat: String = ["#a8282c r0.9", "#2c6a48 r0.9", "#d8902c r0.9"][i]
	var hat: String = ["#2c6a48 r0.9", "#a8282c r0.9", "#1f8a86 r0.9"][i]
	var skin := "#f0c8a4 r0.5"
	var join := Kit.Join.new()
	join.lathe([Vector2(0.14, 0.18), Vector2(0.15, 0.22), Vector2(0.1, 0.42), Vector2(0.05, 0.5), Vector2(0.0, 0.5)], Vector3.ZERO, coat)
	join.tube(_ring(0.145, 0.2), 0.022, "#f6f2ea r1", 6)
	join.cylinder(0.118, 0.03, Vector3(0, 0.34, 0), "#1d1f24 r0.5")
	join.box(Vector3(0.04, 0.036, 0.01), Vector3(0, 0.34, 0.118), "brass")
	for side: float in [-1.0, 1.0]:
		join.cylinder(0.034, 0.19, Vector3(side * 0.06, 0.1, 0), ["#f6f2ea r0.9", "#f0b040 r0.9", "#f6f2ea r0.9"][i])
		join.tube([Vector3(side * 0.06, 0.03, -0.03), Vector3(side * 0.06, 0.025, 0.08), Vector3(side * 0.06, 0.045, 0.14), Vector3(side * 0.06, 0.08, 0.15)], 0.028, hat, 7)
	match i:
		0: # Chime bars on a stand.
			join.box(Vector3(0.5, 0.02, 0.05), Vector3(0, 0.36, 0.24), "walnut")
			join.box(Vector3(0.4, 0.02, 0.05), Vector3(0, 0.36, 0.34), "walnut")
			for side: float in [-1.0, 1.0]:
				join.cylinder(0.012, 0.36, Vector3(side * 0.2, 0.18, 0.29), "walnut")
			for k: int in 8:
				join.box(Vector3(0.045, 0.012, 0.22 - k * 0.012), Vector3(-0.21 + k * 0.06, 0.38, 0.29), ["#ff6a5a r0.25 m0.3", "#ffc050 r0.25 m0.3", "#60d880 r0.25 m0.3", "#60a8ff r0.25 m0.3"][k % 4])
		1: # A horn, wrapped round.
			join.tube([Vector3(0.02, 0.6, 0.17), Vector3(0.08, 0.52, 0.2), Vector3(0.1, 0.36, 0.2), Vector3(0.0, 0.29, 0.2), Vector3(-0.1, 0.36, 0.2), Vector3(-0.12, 0.55, 0.18), Vector3(-0.14, 0.7, 0.14)], 0.024, "brass")
			join.lathe([Vector2(0.024, 0.0), Vector2(0.045, 0.08), Vector2(0.12, 0.17), Vector2(0.115, 0.17), Vector2(0.03, 0.06)], Vector3(-0.14, 0.7, 0.14), "brass", 20, Vector3(0.45, 0, 0.12))
		2: # A drum on a strap.
			join.cylinder(0.14, 0.17, Vector3(0, 0.33, 0.25), "#a8282c r0.4")
			join.cylinder(0.142, 0.008, Vector3(0, 0.418, 0.25), "#f6ead8 r0.7")
			for y: float in [0.25, 0.41]:
				join.tube(_ring(0.143, y, Vector3(0, 0, 0.25)), 0.009, "brass", 6)
	part(join.done(), Vector3.ZERO, body).visibility_range_end = 0.0
	var head := pivot(Vector3(0, 0.6, 0), body)
	var face := Kit.Join.new()
	face.ball(Vector3(0.2, 0.2, 0.19), Vector3(0, 0, 0), skin)
	face.ball(Vector3(0.036, 0.034, 0.04), Vector3(0, -0.005, 0.098), "#e89a80 r0.5")
	for side: float in [-1.0, 1.0]:
		face.ball(Vector3(0.025, 0.036, 0.016), Vector3(side * 0.038, 0.028, 0.085), "#1d1410 r0.1")
		face.ball(Vector3(0.05, 0.036, 0.02), Vector3(side * 0.06, -0.03, 0.076), "#e88a80 r0.6")
		face.lathe([Vector2(0.024, 0.0), Vector2(0.018, 0.05), Vector2(0.0, 0.1)], Vector3(side * 0.09, 0, 0), skin, 10, Vector3(0, 0, -side * 1.2))
	face.tube([Vector3(-0.035, -0.045, 0.084), Vector3(0, -0.058, 0.083), Vector3(0.035, -0.045, 0.084)], 0.004, "#8a2c30 r0.6", 5)
	face.lathe([Vector2(0.108, 0.05), Vector2(0.09, 0.13), Vector2(0.045, 0.23), Vector2(0.0, 0.3)], Vector3.ZERO, hat)
	face.tube(_ring(0.105, 0.055), 0.022, "#f6f2ea r1", 6)
	face.ball(Vector3.ONE * 0.05, Vector3(0, 0.31, 0), "brass")
	part(face.done(), Vector3.ZERO, head)
	_heads.append(head)
	for side: float in [-1.0, 1.0]:
		var arm := pivot(Vector3(side * 0.1, 0.45, 0.02), body)
		var sleeve := Kit.Join.new()
		sleeve.tube([Vector3.ZERO, Vector3(side * 0.05, -0.05, 0.08), Vector3(side * 0.02, -0.03, 0.17)], 0.028, coat, 7)
		sleeve.ball(Vector3.ONE * 0.055, Vector3(side * 0.015, -0.025, 0.19), "#f6f2ea r0.9")
		if i != 1:
			sleeve.tube([Vector3(side * 0.015, -0.02, 0.18), Vector3(side * 0.005, 0.0, 0.29)], 0.006, "wood", 5)
			sleeve.ball(Vector3.ONE * 0.026, Vector3(side * 0.005, 0.0, 0.295), "#f6ead8 r0.6")
		part(sleeve.done(), Vector3.ZERO, arm)
		_arms.append(arm)


func _make_reindeer(body: Node3D) -> void:
	var hide_paint := "#8a5a34 r1"
	var join := Kit.Join.new()
	join.ball(Vector3(0.26, 0.28, 0.52), Vector3(0, 0.42, -0.04), hide_paint)
	join.ball(Vector3(0.16, 0.18, 0.1), Vector3(0, 0.4, 0.2), "#e8d8c0 r1")
	for x: float in [-0.08, 0.08]:
		for z: float in [-0.2, 0.13]:
			join.cylinder(0.026, 0.34, Vector3(x, 0.17, z), hide_paint)
			join.cylinder(0.032, 0.05, Vector3(x, 0.025, z), "#2a1c14 r0.6")
	join.tube([Vector3(0, 0.46, 0.14), Vector3(0, 0.58, 0.2), Vector3(0, 0.7, 0.23)], 0.07, hide_paint)
	join.tube(_ring(0.082, 0.56, Vector3(0, 0, 0.19)), 0.014, "#a8282c r0.7", 6)
	for i: int in 6:
		join.ball(Vector3.ONE * 0.036, Vector3(sin(i * 1.047) * 0.092, 0.55, 0.19 + cos(i * 1.047) * 0.092), "brass")
	join.box(Vector3(0.3, 0.02, 0.26), Vector3(0, 0.56, -0.08), "#a8282c r0.9")
	part(join.done(), Vector3.ZERO, body).visibility_range_end = 0.0
	var head := pivot(Vector3(0, 0.76, 0.23), body)
	var face := Kit.Join.new()
	face.ball(Vector3(0.15, 0.15, 0.17), Vector3(0, 0.02, 0), hide_paint)
	face.ball(Vector3(0.1, 0.09, 0.16), Vector3(0, -0.02, 0.1), "#a87850 r1")
	face.ball(Vector3(0.05, 0.046, 0.04), Vector3(0, 0.0, 0.18), "#2a1c18 r0.2")
	for side: float in [-1.0, 1.0]:
		face.ball(Vector3.ONE * 0.026, Vector3(side * 0.055, 0.05, 0.06), "#140c08 r0.1")
		face.ball(Vector3(0.1, 0.045, 0.03), Vector3(side * 0.11, 0.05, -0.03), hide_paint, Vector3(0, 0, side * 0.3))
		face.tube([Vector3(side * 0.04, 0.08, -0.02), Vector3(side * 0.1, 0.2, -0.04), Vector3(side * 0.13, 0.32, 0.0)], 0.011, "#e0c8a0 r0.7", 6)
		face.tube([Vector3(side * 0.09, 0.18, -0.04), Vector3(side * 0.17, 0.24, 0.0)], 0.009, "#e0c8a0 r0.7", 6)
		face.tube([Vector3(side * 0.115, 0.26, -0.02), Vector3(side * 0.07, 0.33, 0.02)], 0.008, "#e0c8a0 r0.7", 6)
	part(face.done(), Vector3.ZERO, head)
	_heads.append(head)


static func _ring(radius: float, y: float, middle := Vector3.ZERO) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for i: int in 21:
		points.append(middle + Vector3(sin(TAU * i / 20.0) * radius, y, cos(TAU * i / 20.0) * radius))
	return points


func _toggle(i: int) -> void:
	sound("mall_magic_wind", Vector3(_x(i), 0.6, 0.2), -14.0)
	if not playing.has(true): # The first one in starts the tune for all.
		for speaker: AudioStreamPlayer3D in _speakers:
			speaker.play()
	playing[i] = not playing[i]
	_speakers[i].volume_db = LOUD[i] if playing[i] else -80.0
	if not playing.has(true):
		for speaker: AudioStreamPlayer3D in _speakers:
			speaker.stop()
	_show()


func _show() -> void:
	for i: int in 4:
		_switches[i].prompt = ("Switch off " if playing[i] else "Wind up ") + NAMES[i]
	set_process(playing.has(true))


func _process(_delta: float) -> void:
	if Kit.distance(self) > 14.0:
		return
	var beat := _speakers[0].get_playback_position() / BEAT
	var tap := 1.0 - absf(fposmod(beat, 1.0) - 0.5) * 2.0 # 0 on each beat.
	var side := 1.0 if int(beat) % 2 == 0 else -1.0
	for i: int in 4:
		var on := 1.0 if playing[i] else 0.0
		_heads[i].rotation = Vector3(0.12 * (1.0 - tap), 0, side * 0.1) * on
		_bodies[i].rotation.y = sin(beat * PI / 3.0) * 0.16 * on
		_bodies[i].position.y = 0.32 + tap * 0.012 * on
		if i == 3:
			_heads[i].rotation = Vector3(0.35 * (1.0 - tap), 0.12 * side, 0) * on
			continue
		for arm: int in 2:
			var up := tap if (arm == 0) == (side > 0.0) else 1.0
			_arms[i * 2 + arm].rotation.x = (-0.55 * up if i != 1 else -0.9 + 0.05 * tap) * (on if i != 1 else 1.0)
