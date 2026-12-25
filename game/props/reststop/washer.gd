extends Prop
## A coin washer or dryer with a round door. Dryers are warm. One of them has
## somebody's load in it, finished.

@export var dries := false
@export var full := false
@export var running := false
@export var number := 1

const CYCLE := 48.0
const DRUM := Vector3(0, 0.62, 0.34)

var inside := false
var left := 0.0

const MODELS := "res://art/models/reststop_laundry/"
const LIFT := 2.1 ## How far round the drum carries a piece before it falls.
const REST: Array[Vector3] = [Vector3(0.0, -0.005, -0.18), Vector3(-0.075, -0.1, -0.2), Vector3(0.075, -0.1, -0.19)]

var _drum: MeshInstance3D
var _cloth: Node3D
var _pieces: Array[MeshInstance3D] = []
var _turned := 0.0
var _tumbling := 0.0 # 0 lying still, 1 going round.
var _door: Node3D
var _door_open := false
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _handle: Interactable
var _slot: Interactable


func _ready() -> void:
	remember()
	inside = full
	var kind := "dryer" if dries else "washer"
	_drum = part(model("parts", kind + "_drum"), DRUM)
	_cloth = pivot(DRUM)
	for id: String in ["a", "b", "c"]:
		_pieces.append(part(model("clothes", "tumble_" + id), Vector3.ZERO, _cloth))
	_door = pivot(DRUM + Vector3(-0.24, 0, 0))
	part(model("parts", kind + "_door"), Vector3.ZERO, _door)
	part(model("parts", kind + "_glass"), Vector3.ZERO, _door).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_handle = handle("", Vector3(0.5, 0.5, 0.1), DRUM + Vector3(0, 0, 0.05), _use_door)
	_slot = handle("", Vector3(0.5, 0.18, 0.1), Vector3(0, 1.0, 0.33), _start)
	_lamp = ball(0.0125, Vector3(0.2, 1.0, 0.33), "#ff7a30 g3")
	words(str(number), 0.07, Vector3(-0.22, 1.0, 0.3315), Color(0.07, 0.36, 0.36), "round")
	_hum = loop("loop_reststop_dryer" if dries else "loop_reststop_washer", DRUM, -14.0, 11.0)
	if running:
		left = CYCLE * randf_range(0.5, 1.0) * 6.0
		_tumbling = 1.0
	_tumble(0.0)
	_show()


## One of the shapes made by tools/reststop/models.
static func model(file: String, id: String) -> Mesh:
	var scene := (load(MODELS + file + ".glb") as PackedScene).instantiate()
	var mesh := (scene.get_node(id) as MeshInstance3D).mesh
	scene.free()
	return mesh


func capture() -> Variant:
	return {"inside": inside, "left": left}


func restore(state: Variant) -> void:
	inside = bool(state.inside)
	left = float(state.left)
	_show()


func _start(_player: Player) -> void:
	if left > 0.0:
		Captions.say(self, "There are 11 minutes left." if running else "It is nearly done.")
		return
	if _door_open:
		_swing(false)
	if RestStop.of(self).pay(self):
		left = CYCLE
		_show()


func _use_door(player: Player) -> void:
	if left > 0.0:
		Captions.say(self, "The glass is warm." if dries else "There is a load of clothes in it.")
		return
	var held := Hands.carried(self)
	if not _door_open:
		_swing(true)
	elif inside:
		inside = false
		Hands.of(player).take(load_of_laundry())
		Captions.say(self, "The clothes are dry. The name tapes say Ivy.")
	elif held != null and held.id == &"reststop_laundry":
		Hands.of(player).discard()
		inside = true
	else:
		_swing(false)
	_show()


static func load_of_laundry() -> Held:
	var made := Held.new(&"reststop_laundry", "Warm laundry", Vector3(0.4, 0.2, 0.3))
	made.pose = Transform3D(Basis.IDENTITY, Vector3(0.02, -0.42, -0.5))
	Blocks.add_mesh(made, "Load", model("clothes", "load"), Vector3.ZERO)
	return made


func _swing(now: bool) -> void:
	_door_open = now
	sound("reststop_toggle", DRUM, -8.0, 0.7)
	create_tween().tween_property(_door, "rotation:y", -1.9 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)


func _show() -> void:
	_cloth.visible = inside or running
	_lamp.visible = left > 0.0
	_slot.prompt = "%s %d" % ["Dryer" if dries else "Washer", number] if left > 0.0 else "Put in a quarter"
	if left > 0.0:
		_handle.prompt = "Look inside"
		if not _hum.playing:
			_hum.play(randf() * 2.0)
	else:
		_hum.stop()
		_handle.prompt = "Open the door" if not _door_open else ("Take the laundry" if inside else ("Put the laundry in" if Hands.has(self, "reststop_laundry") else "Close the door"))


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
		_pieces[i].position = REST[i].lerp(Vector3(at.x, at.y, REST[i].z), _tumbling)
		_pieces[i].rotation.z = lerp_angle(0.0, -way * TAU, _tumbling)


func _process(delta: float) -> void:
	if left > 0.0 or _tumbling > 0.0:
		_tumbling = move_toward(_tumbling, 1.0 if left > 0.0 else 0.0, delta * 2.5)
		_tumble(delta)
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			if running: # Somebody's. It never quite ends.
				left = CYCLE * 6.0
				return
			left = 0.0
			sound("reststop_buzzer", DRUM, -10.0)
			_show()
	elif _door_open:
		_show()
