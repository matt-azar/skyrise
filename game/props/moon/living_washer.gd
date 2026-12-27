extends Prop
## A washing machine or a dryer for seven. The case is in the data.

const DRUM := Vector3(0, 0.62, 0.34)
const CYCLE := 40.0
const LIFT := 2.1 ## How far round the drum carries a piece before it falls.
const REST: Array[Vector3] = [Vector3(0.0, -0.005, -0.18), Vector3(-0.075, -0.1, -0.2), Vector3(0.075, -0.1, -0.19)]
const MODELS := "res://art/models/reststop_laundry/"

@export var dries := false

var left := 0.0

var _drum: MeshInstance3D
var _pieces: Array[MeshInstance3D] = []
var _door: Node3D
var _door_open := false
var _door_use: Interactable
var _start_use: Interactable
var _lamp: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _turned := 0.0
var _tumbling := 0.0 # 0 lying still, 1 going round.


func _ready() -> void:
	remember()
	_drum = part(_model("parts", "washer_drum"), DRUM)
	for id: String in ["a", "b", "c"]:
		_pieces.append(part(_model("clothes", "tumble_" + id), DRUM))
	_door = pivot(DRUM + Vector3(-0.24, 0, 0))
	part(_model("parts", "washer_door"), Vector3.ZERO, _door)
	part(_model("parts", "washer_glass"), Vector3.ZERO, _door).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door_use = handle("Open the door", Vector3(0.5, 0.5, 0.1), DRUM + Vector3(0, 0, 0.05), func(_player: Player) -> void: _swing(not _door_open))
	_start_use = handle("", Vector3(0.5, 0.18, 0.1), Vector3(0, 1.0, 0.33), func(_player: Player) -> void: _start(left <= 0.0))
	_lamp = ball(0.0125, Vector3(0.2, 1.0, 0.33), "#ff7a30 g3")
	words("DRYER" if dries else "WASHER", 0.032, Vector3(-0.19, 1.0, 0.3315), Color("23302a"), "sign")
	_hum = loop("loop_reststop_dryer" if dries else "loop_reststop_washer", DRUM, -19.0, 9.0)
	_tumble(0.0)
	_show()


static func _model(file: String, id: String) -> Mesh:
	var scene := (load(MODELS + file + ".glb") as PackedScene).instantiate()
	var mesh := (scene.get_node(id) as MeshInstance3D).mesh
	scene.free()
	return mesh


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = float(state)
	_show()


func _start(on: bool) -> void:
	sound("click", Vector3(0, 1.0, 0.33), -8.0)
	if on and _door_open:
		_swing(false)
	left = CYCLE if on else 0.0
	_show()


func _swing(now: bool) -> void:
	if now and left > 0.0:
		_start(false)
	_door_open = now
	sound("cupboard_open" if now else "cupboard_close", DRUM, -8.0, 0.8)
	MoonLivingKit.swing(_door, "y", -1.9 if now else 0.0, 0.4)
	_door_use.prompt = "Close the door" if now else "Open the door"


func _show() -> void:
	_lamp.visible = left > 0.0
	_start_use.prompt = ("Stop the %s" if left > 0.0 else "Start the %s") % ("dryer" if dries else "washer")
	if left > 0.0 and is_inside_tree():
		_hum.play(randf() * 2.0)
	else:
		_hum.stop()
	set_process(left > 0.0 or _tumbling > 0.0)


## The drum carries each piece up one side, and from there it falls back to the foot.
func _tumble(delta: float) -> void:
	_turned = fposmod(_turned + delta * (4.4 if dries else 3.1), TAU * 6.0)
	_drum.rotation.z = -_turned
	for i: int in _pieces.size():
		var way := fposmod(_turned / (LIFT * 1.5) + i / 3.0, 1.0)
		var at: Vector2
		if way < 0.67:
			var angle := lerpf(-0.3, LIFT, way / 0.67)
			at = Vector2(-sin(angle), -cos(angle)) * 0.108
		else:
			var fall := (way - 0.67) / 0.33
			at = Vector2(lerpf(-sin(LIFT), sin(0.3), fall), lerpf(-cos(LIFT), -cos(0.3), fall * fall)) * 0.108
		_pieces[i].position = DRUM + REST[i].lerp(Vector3(at.x, at.y, REST[i].z), _tumbling)
		_pieces[i].rotation.z = lerp_angle(0.0, -way * TAU, _tumbling)


func _process(delta: float) -> void:
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			left = 0.0
			sound("moon_living_ding", DRUM, -10.0)
			_show()
	_tumbling = move_toward(_tumbling, 1.0 if left > 0.0 else 0.0, delta * 2.5)
	_tumble(delta)
	if left <= 0.0 and _tumbling <= 0.0:
		set_process(false)
