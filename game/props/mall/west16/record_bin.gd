extends Prop
## A bin of records to flip through. Whatever is in front can be taken, and a
## carried record goes back in wherever the browsing had got to.

const Records := preload("res://game/props/mall/west16/records.gd")
const DEEP := 0.42
const FLIP_SPEED := 7.0

@export var records: Array = []
## The card at the back, by its place on the small sheet.
@export var genre := 0

var at := 0 # How many have been flipped toward the player.

var _station: PropStation
var _stack: MultiMesh
var _turned := PackedFloat32Array()


func _ready() -> void:
	records = records.map(func(value: Variant) -> int: return int(value))
	var card := BoxMesh.new()
	card.size = Vector3(0.31, 0.31, 0.0045)
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/mall/west16/sleeves.gdshader")
	look.set_shader_parameter(&"covers", Records.Prints.picture("sleeves"))
	card.material = look
	_stack = MultiMesh.new()
	_stack.transform_format = MultiMesh.TRANSFORM_3D
	_stack.use_custom_data = true
	_stack.mesh = card
	var pile := MultiMeshInstance3D.new()
	pile.multimesh = _stack
	pile.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	pile.custom_aabb = AABB(Vector3(-0.2, 0.4, -0.45), Vector3(0.4, 0.6, 0.9))
	add_child(pile)
	_station = station("Flip through the records", "[A] [D]  Flip      [Space]  Take it      [Esc]  Leave", Vector3(0.4, 0.42, 0.56), Vector3(0, 0.8, 0.0), Vector3(0, 1.44, 0.66), Vector3(0, 0.76, 0.02))
	_station.pressed.connect(_on_key)
	_station.began.connect(_begin)
	at = records.size() / 3
	_fill()
	set_process(false)


func current() -> int:
	return int(records[at]) if at < records.size() else -1


func flip(step: int) -> void:
	var next := clampi(at + step, 0, maxi(records.size() - 1, 0))
	if next == at:
		sound("click", Vector3(0, 0.8, 0), -16.0, 0.6)
		return
	at = next
	var pitch := randf_range(0.92, 1.1)
	sound("mall_flip", Vector3(0, 0.8, 0), -8.0, pitch)
	Records.overheard("mall_flip", pitch)
	set_process(true)
	_say()


func take() -> void:
	if current() < 0 or not _station.in_use():
		return
	var which := current()
	var player := _station.player
	records.remove_at(at)
	at = clampi(at, 0, maxi(records.size() - 1, 0))
	_station.leave()
	sound("page", Vector3(0, 0.9, 0), -8.0, 0.8)
	Hands.of(player).take(Records.held(which))
	_fill()


func _begin() -> void:
	if Hands.has(self, Records.ID): # It goes back where they are looking.
		records.insert(at, int(Hands.carried(self).data.record))
		Hands.of(_station.player).discard()
		sound("mall_flip", Vector3(0, 0.8, 0), -6.0, 0.8)
		_fill()
	_say()


func _say() -> void:
	if current() >= 0:
		Captions.say(self, Records.name_of(current()), 3.5)
	else:
		Captions.say(self, "You have them all.")


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right", true) or event.is_action_pressed(&"back", true):
		flip(1)
	elif event.is_action_pressed(&"left", true) or event.is_action_pressed(&"forward", true):
		flip(-1)
	elif event.is_action_pressed(&"fire"):
		take()


func _fill() -> void:
	_stack.instance_count = records.size()
	_turned.resize(records.size())
	for i: int in records.size():
		_stack.set_instance_custom_data(i, Color(records[i], 0, 0))
		_turned[i] = 1.0 if i < at else 0.0
		_place(i)


func _process(delta: float) -> void:
	var moving := false
	for i: int in records.size():
		var goal := 1.0 if i < at else 0.0
		if _turned[i] != goal:
			_turned[i] = move_toward(_turned[i], goal, delta * FLIP_SPEED)
			_place(i)
			moving = true
	set_process(moving)


func _place(i: int) -> void:
	var z := 0.17 - DEEP * i / maxf(records.size() - 1, 12.0)
	var lean := lerpf(-0.24, 0.82, smoothstep(0.0, 1.0, _turned[i]))
	var tilt := Basis(Vector3.RIGHT, lean)
	var uneven := (int(records[i]) * 7 + i * 13) % 5 * 0.0022
	_stack.set_instance_transform(i, Transform3D(tilt, Vector3(uneven - 0.004, 0.56, z) + tilt * Vector3(0, 0.155, 0)))
