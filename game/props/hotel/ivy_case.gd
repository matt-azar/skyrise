class_name HotelIvyCase
extends HotelStory
## Ivy's train case. Everything a nine-year-old would keep, packed for a long
## stay. The origin is under the case, and its front is +Z.

const THINGS: Array[Array] = [
	["Look at the ticket", Vector3(-0.1, 0.1, 0.05), "A train ticket, one way. The place has been punched out."],
	["Look at the paper crown", Vector3(0.09, 0.11, -0.03), "A paper crown from a burger place. Somebody has worn it once."],
	["Look at the photo strip", Vector3(-0.1, 0.1, -0.06), "Four pictures of an empty booth. On the back it says: Me."],
	["Look at the candles", Vector3(0.1, 0.1, 0.07), "Nine birthday candles, never lit."],
]

var is_open := false

var _lid: Node3D
var _handle: Interactable
var _inside: Array[Interactable] = []


func _ready() -> void:
	_lid = pivot(Vector3(0, 0.15, -0.11))
	rounded(Vector3(0.36, 0.07, 0.24), 0.02, Vector3(0, 0.035, 0.11), "#2f5a6a r0.55", _lid)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.03, 0.072, 0.243), Vector3(side * 0.11, 0.035, 0.11), "leather", _lid)
	rounded(Vector3(0.05, 0.035, 0.01), 0.004, Vector3(0, 0.005, 0.234), "hotel_brass", _lid)
	tube([Vector3(-0.05, 0.068, 0.11), Vector3(-0.04, 0.095, 0.11), Vector3(0.04, 0.095, 0.11), Vector3(0.05, 0.068, 0.11)] as Array[Vector3], 0.006, "leather", _lid)
	words("IVY", 0.035, Vector3(0, 0.0712, 0.17), Color("e9cf94"), "deco", _lid).rotation.x = -PI / 2.0
	# What is inside.
	box(Vector3(0.09, 0.002, 0.045), Vector3(-0.1, 0.088, 0.05), "#d8a878 r0.8").rotation.y = 0.2
	box(Vector3(0.03, 0.002, 0.1), Vector3(-0.1, 0.089, -0.06), "#e8e4da r0.4").rotation.y = -0.15
	for i: int in 4:
		box(Vector3(0.02, 0.0025, 0.018), Vector3(-0.1, 0.0895, -0.06) + Vector3(0, 0, -0.033 + i * 0.022).rotated(Vector3.UP, -0.15), "#3a3532 r0.5").rotation.y = -0.15
	for i: int in 10:
		var way := Vector3(sin(TAU * i / 10.0), 0, cos(TAU * i / 10.0))
		var point := part(Shapes.prism(PackedVector2Array([Vector2(-0.02, 0), Vector2(0.02, 0), Vector2(0.02, 0.03), Vector2(0, 0.055), Vector2(-0.02, 0.03)]), 0.001, Blocks.material("#e0b030 r0.7")), Vector3(0.09, 0.085, -0.03) + way * 0.06)
		point.rotation.y = atan2(way.x, way.z)
	for i: int in 9:
		var candle := cylinder(0.003, 0.06, Vector3(0.075 + i * 0.0072, 0.09, 0.075), ["#e88098 r0.6", "#80b8d8 r0.6", "#e8d880 r0.6"][i % 3])
		candle.rotation.x = PI / 2.0
	for i: int in THINGS.size():
		var line: String = THINGS[i][2]
		var found := handle(THINGS[i][0], Vector3(0.14, 0.05, 0.1), THINGS[i][1], func(_by: Player) -> void:
			sound("page", Vector3(0, 0.1, 0), -20.0, 1.3)
			Captions.say(self, line))
		_inside.append(found)
	_handle = handle("", Vector3(0.38, 0.1, 0.27), Vector3(0, 0.03, 0.11), func(_by: Player) -> void: _swing(not is_open), _lid)
	begin_story()
	_swing(false, true)


func _show_kept() -> void:
	_swing(bool(kept.get("open", false)), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	kept["open"] = now
	_handle.prompt = "Close the case" if now else "Open the train case"
	for found: Interactable in _inside:
		found.enabled = now
		found.collision_layer = Interactable.LAYER if now else 0
	var turn := deg_to_rad(-100.0) if now else 0.0
	if instant:
		_lid.rotation.x = turn
		return
	sound("click", Vector3(0, 0.15, 0.1), -14.0, 0.8)
	create_tween().tween_property(_lid, "rotation:x", turn, 0.5).set_trans(Tween.TRANS_SINE)
