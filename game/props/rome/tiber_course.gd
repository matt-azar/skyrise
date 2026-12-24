extends Prop
## A mark in the road with Calpurnia's name on it: "Stand you directly in Antonius' way, /
## When he doth run his course." Whoever does stand there is touched in passing.

const HERE := 0.55
const FROM := 8.4
const TO := -8.7
const RUN := 5.6

var touched := 0

var _voice: Voice
var _stood := 0.0
var _running := 0.0
var _ready_again := true
var _feet: AudioStreamPlayer3D
var _strap: Node3D


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(1.5, 1.7, -2.0))
	_feet = loop("rome_tiber_runner", Vector3(0.5, 0.3, FROM), 3.0, 22.0)
	_strap = pivot(Vector3(0.0, 0.012, 0.0))
	var ways: Array[Vector3] = [Vector3(-0.22, 0.004, 0.30), Vector3(-0.10, 0.008, 0.36), Vector3(0.03, 0.004, 0.31), Vector3(0.15, 0.008, 0.37), Vector3(0.24, 0.004, 0.33)]
	tube(ways, 0.009, "#8c7650 r1", _strap)
	_strap.visible = false
	remember()
	var watch := Timer.new()
	watch.wait_time = 0.2
	watch.autostart = true
	watch.timeout.connect(_look)
	add_child(watch)
	set_process(false)


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _running > 0.0:
		return
	var off := to_local(player.global_position)
	if Vector2(off.x, off.z).length() > HERE or absf(off.y) > 0.5:
		_stood = 0.0
		_ready_again = true
		return
	if not _ready_again:
		return
	_stood += 0.2
	if _stood > 0.5 and _stood < 0.75:
		_voice.speak("rome_tiber/stand")
	elif _stood > 4.2:
		_ready_again = false
		_running = 0.001
		_feet.play()
		set_process(true)


func _process(delta: float) -> void:
	var before := _running
	_running += delta
	_feet.position.z = lerpf(FROM, TO, _running / RUN)
	if before < 2.75 and _running >= 2.75:
		_touch()
	if _running > RUN:
		_running = 0.0
		_feet.stop()
		set_process(false)


func _touch() -> void:
	touched += 1
	_strap.visible = true
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var off := to_local(player.global_position)
	if Vector2(off.x, off.z).length() < 1.2:
		player.rumble = 0.016
		get_tree().create_timer(0.35, false).timeout.connect(func() -> void: player.rumble = 0.0)
		Captions.say(self, "Something light touches your sleeve. It is meant to be lucky.", 4.0)
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"course", {"touched": touched})


func capture() -> Dictionary:
	return {"touched": touched}


func restore(state: Dictionary) -> void:
	touched = int(state.get("touched", touched))
	_strap.visible = touched > 0
