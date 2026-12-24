class_name MobyChapelStove
extends Prop
## The box stove. Its door is on the +Z end. Open it, put in a log from the box
## beside it, and warm your hands. It burns down, but never goes out by itself.

const LOGS := 4
const BARS := "#1b1c1d r0.55 m0.5"
const FIRE := Vector3(0, 0.36, 0.30)

var is_open := false
var fuel := 2.0 ## Logs' worth, from 0.4 up to LOGS.

var _hinge: Node3D
var _door: Interactable
var _add: Interactable
var _embers: MeshInstance3D
var _light: OmniLight3D
var _roar: AudioStreamPlayer3D
var _logs: Array[Node3D] = []
var _warmed := 0


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-0.12, 0.42, 0.475))
	rounded(Vector3(0.25, 0.23, 0.022), 0.006, Vector3(0.12, 0, 0), BARS, _hinge)
	for y: float in [-0.055, 0.0, 0.055]: # Slots that show the fire
		box(Vector3(0.13, 0.012, 0.004), Vector3(0.12, y, 0.0115), "#ff7a2a g2.2", _hinge)
	tube([Vector3(0.215, 0.02, 0.011), Vector3(0.222, 0.02, 0.045), Vector3(0.222, -0.03, 0.05)], 0.008, "#8d8a84 r0.35 m0.8", _hinge)
	_door = handle("", Vector3(0.28, 0.27, 0.08), Vector3(0.12, 0, 0.02), func(_player: Player) -> void: set_open(not is_open, true), _hinge)
	_embers = box(Vector3(0.2, 0.05, 0.3), Vector3(0, 0.325, 0.28), "#ff5a18 g1.6")
	for i: int in LOGS:
		var log := pivot(Vector3([-0.05, 0.05, 0.0, 0.03][i], [0.36, 0.365, 0.41, 0.44][i], 0.27))
		log.rotation = Vector3(PI / 2.0 + 0.06 * i, 0, [0.1, -0.16, 0.3, -0.3][i])
		cylinder(0.032, 0.26, Vector3.ZERO, "#2a1a12 r1", log)
		_logs.append(log)
	_light = lamp(Vector3(0, 0.42, 0.62), Color("ff9a4a"), 0.0, 3.2)
	_roar = loop("loop_moby_chapel_fire", Vector3(0, 0.4, 0.4), -12.0, 9.0)
	_roar.play()
	_add = handle("Put on a log", Vector3(0.42, 0.42, 0.44), Vector3(0.62, 0.24, 0.1), func(_player: Player) -> void: add_log())
	handle("Warm your hands", Vector3(0.44, 0.2, 0.66), Vector3(0, 0.74, 0.1), func(_player: Player) -> void:
		_warmed += 1
		sound("moby_chapel_wool", Vector3(0, 0.7, 0.2), -10.0)
		Captions.say(self, ["Warm on one side. The other side stays outdoors.", "“...the one warm spark in the heart of an arctic crystal.”", "Somebody has scratched a very small whale into the lid."][(_warmed - 1) % 3]))
	var clock := Timer.new()
	clock.wait_time = 2.0
	clock.timeout.connect(_burn)
	add_child(clock)
	clock.start()
	set_open(false)


func set_open(now: bool, heard := false) -> void:
	is_open = now
	_door.prompt = "Shut the stove" if now else "Open the stove"
	if heard:
		sound("moby_chapel_stove_door", _hinge.position, -6.0, 1.0 if now else 0.93)
		create_tween().tween_property(_hinge, ^"rotation:y", deg_to_rad(-112.0) if now else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	else:
		_hinge.rotation.y = deg_to_rad(-112.0) if now else 0.0
	set_process(now)
	_show_fire()


func add_log() -> void:
	if not is_open:
		set_open(true, true)
	elif fuel > LOGS - 0.6:
		Captions.say(self, "It is as full as it will go.")
	else:
		fuel = minf(fuel + 1.0, LOGS)
		sound("moby_chapel_log", FIRE, -3.0, randf_range(0.94, 1.06))
		_show_fire()


func _show_fire() -> void:
	for i: int in LOGS:
		_logs[i].visible = fuel > i + 0.3
	var hot := clampf(fuel / LOGS, 0.1, 1.0)
	_embers.scale.y = 0.6 + hot * 0.7
	_light.light_energy = (0.5 + hot * 0.9) if is_open else 0.18
	_roar.volume_db = lerpf(-20.0, -10.0, hot) + (5.0 if is_open else 0.0)


func _process(_delta: float) -> void: # Only while it is open
	if Engine.get_process_frames() % 6 == 0:
		_light.light_energy = (0.5 + clampf(fuel / LOGS, 0.1, 1.0) * 0.9) * randf_range(0.86, 1.08)


func _burn() -> void:
	if fuel > 0.5:
		fuel -= 2.0 / 240.0 # Four minutes to a log
		_show_fire()


func capture() -> Variant:
	return {"open": is_open, "fuel": fuel}


func restore(state: Variant) -> void:
	fuel = clampf(float((state as Dictionary).get("fuel", fuel)), 0.4, LOGS)
	set_open(bool((state as Dictionary).get("open", false)))
