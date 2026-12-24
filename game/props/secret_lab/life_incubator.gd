class_name LabLifeIncubator
extends LabLife
## An incubator with a crank that turns its eggs. The cabinet is in the prop's
## data. `batch` 0 has a dozen hen's eggs, and 1 has Specimen 8, which is not an egg.

@export var batch := 0

const RACK := Vector3(0, 1.08, 0.02)
const DOOR := Vector3(-0.31, 1.13, 0.262)

var turns := 0
var is_open := false

var _rack: Node3D
var _eggs: Array[Node3D] = []
var _crank: Node3D
var _door: Node3D
var _door_handle: Interactable
var _hum: AudioStreamPlayer3D
var _rock := 0.0


func _ready() -> void:
	remember()
	_rack = pivot(RACK)
	rounded(Vector3(0.5, 0.012, 0.34), 0.004, Vector3(0, -0.03, 0), "#b9bcbd r0.35 m0.85", _rack)
	for i: int in 6 if batch == 0 else 0:
		box(Vector3(0.008, 0.02, 0.34), Vector3(-0.22 + i * 0.088, -0.018, 0), "#b9bcbd r0.35 m0.85", _rack)
	var shell := _egg_mesh()
	for i: int in 12 if batch == 0 else 1:
		var egg := pivot(Vector3(-0.176 + (i % 4) * 0.117, 0.004, -0.1 + floori(i / 4.0) * 0.1) if batch == 0 else Vector3(0, 0.03, 0), _rack)
		if batch == 0:
			part(shell, Vector3.ZERO, egg).rotation.z = 1.35
		else:
			part(Shapes.sphere(Vector3(0.14, 0.11, 0.19), Blocks.material("#c4b8d0 r0.3"), 24), Vector3.ZERO, egg)
			for k: int in 7: # Seven faint lines, evenly.
				var line: Array[Vector3] = []
				for step: int in 13:
					var a := PI * (step / 12.0) * 0.8 + PI * 0.1
					line.append(Vector3(sin(a) * sin(TAU * k / 7.0) * 0.0705, sin(a) * cos(TAU * k / 7.0) * 0.0555, cos(a) * 0.0955))
				tube(line, 0.0012, "#a89ac0 r0.3", egg)
			var nest := Flora.new(11)
			for k: int in 60:
				nest.leaf(Flora.aim(Vector3(cos(k * 0.7) * 0.1, -0.022, sin(k * 0.7) * 0.12), nest.vary(0, 180), nest.vary(28, 22)), 0.07, 0.005, 75.0, nest.shade(Color("e6dcc6")), Color(0, 0, 0, 0), [1.0, 1.0, 0.4], 0.0, 0.0)
			part(nest.mesh(), Vector3.ZERO, _rack)
		_eggs.append(egg)
	ball(0.022, Vector3(0.2, 1.3, -0.1), "#ffca84 g3")
	# The crank on the right
	_crank = pivot(Vector3(0.36, 1.05, 0.1))
	_crank.rotation.z = -PI / 2.0
	cylinder(0.016, 0.03, Vector3.ZERO, "#7f8486 r0.4 m0.8", _crank)
	rounded(Vector3(0.016, 0.008, 0.1), 0.003, Vector3(0, 0.015, 0.04), "#7f8486 r0.4 m0.8", _crank)
	cylinder(0.011, 0.05, Vector3(0, 0.04, 0.08), "#17130f r0.35", _crank)
	handle("Turn the eggs" if batch == 0 else "Turn it, gently", Vector3(0.16, 0.24, 0.26), Vector3(0.42, 1.05, 0.1), _turn).name = "Crank"
	_door = pivot(DOOR)
	for bar: Array in [[Vector3(0.62, 0.035, 0.02), Vector3(0.31, 0.21, 0)], [Vector3(0.62, 0.035, 0.02), Vector3(0.31, -0.21, 0)], [Vector3(0.035, 0.42, 0.02), Vector3(0.018, 0, 0)], [Vector3(0.035, 0.42, 0.02), Vector3(0.602, 0, 0)]]:
		rounded(bar[0], 0.006, bar[1], "#e4dfcd r0.4", _door)
	box(Vector3(0.56, 0.39, 0.004), Vector3(0.31, 0, 0), "glass", _door)
	rounded(Vector3(0.02, 0.1, 0.03), 0.006, Vector3(0.6, 0, 0.022), "#b9bcbd r0.3 m0.9", _door)
	_door_handle = handle("Open the incubator", Vector3(0.6, 0.44, 0.05), Vector3(0.31, 0, 0.01), func(_player: Player) -> void: _swing(not is_open), _door)
	_door_handle.name = "Door"
	_hum = loop("loop_lab_life_incubator", RACK, -16.0, 6.0)
	every(1.0, func() -> void:
		var near := away() < 6.5
		if near != _hum.playing:
			if near:
				_hum.play()
			else:
				_hum.stop())
	set_process(false)


static func _egg_mesh() -> ArrayMesh:
	const KEY := "lab life egg"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var outline: Array[Vector2] = []
	for i: int in 13:
		var a := PI * i / 12.0
		outline.append(Vector2(sin(a) * 0.0225 * (1.0 + 0.1 * cos(a)), 0.029 - cos(a) * 0.029))
	return Ironwork.join([[Ironwork.spun(outline, "#e9d9c0 r0.6", 16), Vector3(0, -0.029, 0)]], KEY)


func capture() -> Variant:
	return {"turns": turns, "open": is_open}


func restore(state: Variant) -> void:
	turns = int((state as Dictionary).get("turns", 0))
	_swing(bool((state as Dictionary).get("open", false)), true)


func _turn(_player: Player) -> void:
	turns += 1
	noise("lab_life_rod", _crank.position, -9.0, 0.8)
	var tween := create_tween().set_parallel()
	tween.tween_property(_crank, ^"rotation:x", _crank.rotation.x + TAU, 0.8).set_trans(Tween.TRANS_SINE)
	for egg: Node3D in _eggs:
		tween.tween_property(egg, ^"rotation:x", egg.rotation.x + PI / 2.0, 0.8).set_trans(Tween.TRANS_SINE)
	if batch == 0:
		if turns % 3 == 0: # Someone in there has an opinion.
			after(1.1, func() -> void:
				_rock = 1.6
				set_process(true)
				sound("lab_life_nine_chirp", RACK, -16.0, 1.9)
				say("One of them says something."))
		else:
			say("Turned. They keep the other one company.")
	else:
		after(1.2, func() -> void:
			var egg := _eggs[0]
			create_tween().tween_property(egg, ^"rotation:x", egg.rotation.x - PI / 2.0, 2.6).set_trans(Tween.TRANS_SINE)
			sound("lab_life_rod", RACK, -20.0, 0.5)
			say("It turns itself back. Not an egg."))


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_door_handle.prompt = "Close the incubator" if now else "Open the incubator"
	if instant:
		_door.rotation.y = -1.9 if now else 0.0
		return
	noise("door_open" if now else "door_close", DOOR, -16.0, 1.6)
	create_tween().tween_property(_door, ^"rotation:y", -1.9 if now else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	if now:
		say("Warm air, and a smell of straw." if batch == 0 else "Specimen 8. The label says NOT AN EGG, underlined twice.")


func _process(delta: float) -> void:
	_rock -= delta
	_eggs[6].rotation.z = sin(_rock * 26.0) * 0.16 * clampf(_rock, 0.0, 1.0)
	if _rock <= 0.0:
		set_process(false)
