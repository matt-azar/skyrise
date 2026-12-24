class_name FreightCrate
extends Prop
## A nailed crate. A crowbar takes the lid off in three pulls.

const ID := &"freight_crowbar"
const SIZE := Vector3(0.9, 0.62, 0.7)

## An entry of "crates" in data/basement_freight/mail.json.
@export var inside := "hand"
@export var mark := "KEEP DRY"

var pulls := 0

var _lid: Node3D
var _spot: FreightSpot
var _data: Dictionary


func _ready() -> void:
	remember()
	_data = Building.read_json("res://data/basement_freight/mail.json").crates[inside]
	var m := FreightMesh.new()
	for side: float in [-1.0, 1.0]:
		m.look(0.0, 0.85).box(Vector3(SIZE.x, SIZE.y, 0.025), Vector3(0, 0, side * (SIZE.z / 2.0 - 0.0125)), "#a07c4e").box(Vector3(0.025, SIZE.y, SIZE.z - 0.05), Vector3(side * (SIZE.x / 2.0 - 0.0125), 0, 0), "#96744a")
		for y: float in [0.0, SIZE.y - 0.08]:
			m.box(Vector3(SIZE.x + 0.03, 0.08, 0.02), Vector3(0, y, side * (SIZE.z / 2.0 + 0.008)), "#84643c").box(Vector3(0.02, 0.08, SIZE.z), Vector3(side * (SIZE.x / 2.0 + 0.008), y, 0), "#84643c")
	for i: int in 26: # Straw.
		var way := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (0.08 + 0.011 * i)
		m.look(0.0, 0.95).box(Vector3(0.2, 0.02, 0.03), way + Vector3(0, 0.24 + 0.02 * (i % 4), 0), "#c2a660" if i % 3 else "#a98d4c", Vector3((i * 37) % 30 - 15, i * 41, (i * 53) % 30 - 15))
	m.box(Vector3(SIZE.x - 0.06, 0.24, SIZE.z - 0.06), Vector3.ZERO, "#8d7440")
	part(m.mesh(), Vector3.ZERO)
	Blocks.add_shape(self, "Solid", SIZE, Vector3(0, SIZE.y / 2.0, 0))
	var label := words(mark, 0.075, Vector3(0, 0.33, SIZE.z / 2.0 + 0.002), Color("2a211a"), "bold")
	label.visibility_range_end = 14.0
	_lid = pivot(Vector3(0, SIZE.y, -SIZE.z / 2.0))
	var lid := FreightMesh.new()
	for i: int in 5:
		lid.look(0.0, 0.85).box(Vector3(SIZE.x + 0.02, 0.022, SIZE.z / 5.0 - 0.004), Vector3(0, 0, SIZE.z * (i + 0.5) / 5.0), "#a98456" if i % 2 else "#a07c4e")
	for x: float in [-0.36, 0.36]:
		lid.box(Vector3(0.08, 0.02, SIZE.z), Vector3(x, 0.022, SIZE.z / 2.0), "#84643c")
	part(lid.mesh(), Vector3.ZERO, _lid)
	_spot = FreightSpot.add(self, Vector3(0, 0.33, 0), Vector3(0.7, 0.36, 0.5), "Put %s in the crate")
	_spot.locked = true
	FreightHandle.add(self, SIZE + Vector3(0.06, 0.1, 0.06), Vector3(0, SIZE.y / 2.0 + 0.02, 0), func(_player: Player) -> String:
		if pulls >= 3:
			return ""
		return "Pry up the lid" if Hands.has(self, ID) else "Nailed shut", func(_player: Player) -> void: _pry())
	_fill()


func capture() -> Variant:
	return {"pulls": pulls, "spot": _spot.capture()}


func restore(state: Variant) -> void:
	pulls = int(state.pulls)
	_spot.restore(state.spot)
	if pulls >= 3:
		_lid.transform = _aside()
		_open_up()
	else:
		_lid.rotation.x = -0.07 * pulls


func is_open() -> bool:
	return pulls >= 3


func _fill() -> void:
	if _data.has("find"):
		var find: Dictionary = _data.find
		_spot.put(FreightGoods.find({"kind": find.kind, "tint": find.tint, "tag": find.tag}))
	elif _data.has("slip"):
		_spot.put(FreightGoods.slip(_data.slip))


func _pry() -> void:
	if not Hands.has(self, ID):
		sound("freight_knock_wood", Vector3(0, SIZE.y, 0), -8.0)
		Captions.say(self, "It needs a crowbar.")
		return
	pulls += 1
	sound("freight_pry" if pulls < 3 else "freight_pry_off", Vector3(0, SIZE.y, 0.3), -4.0, randf_range(0.92, 1.08))
	var move := create_tween()
	if pulls < 3:
		move.tween_property(_lid, "rotation:x", -0.07 * pulls - 0.05, 0.12)
		move.tween_property(_lid, "rotation:x", -0.07 * pulls, 0.15)
		return
	move.tween_property(_lid, "rotation:x", -1.2, 0.3).set_ease(Tween.EASE_OUT)
	move.tween_property(_lid, "transform", _aside(), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	move.tween_callback(func() -> void: sound("freight_thud", Vector3(0, 0, -0.4), -4.0))
	_open_up()
	Captions.say(self, _data.say)


func _open_up() -> void:
	_spot.locked = false


## The lid leans against the back.
func _aside() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 - 0.2), Vector3(0, 0.72, -SIZE.z / 2.0 - 0.04))
