class_name LullBoothSign
extends Prop
## The red lamp that says a record is being cut, or that the line to the radio station is
## open. All of them light together. While the club hides from a raid they ask for quiet, as
## a library would.

const GROUP := &"lull_booth_sign"

var reasons: Dictionary[StringName, bool] = {}

var _glass: MeshInstance3D
var _words: Label3D
var _glow: OmniLight3D


## Lights or darkens every sign for one reason. They go out when no reason is left.
static func light(from: Node, reason: StringName, on: bool) -> void:
	from.get_tree().call_group(GROUP, &"turn", reason, on)
	var club := Lull.of(from)
	if club != null:
		club.tell(&"recording", {"why": reason, "on": on})


func _ready() -> void:
	add_to_group(GROUP)
	_glass = rounded(Vector3(0.56, 0.14, 0.02), 0.006, Vector3(0, 0, 0.09), "#4a1712 r0.25")
	_words = words("ON AIR", 0.105, Vector3(0, 0, 0.1015), Color("8a4a40"), "deco")
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(func(_hiding: bool) -> void: _show())
	_show()


func turn(reason: StringName, on: bool) -> void:
	var before := is_lit()
	if on:
		reasons[reason] = true
	else:
		reasons.erase(reason)
	if is_lit() != before:
		sound("jazz_booth_relay", Vector3.ZERO, -14.0)
		_show()


func is_lit() -> bool:
	return not reasons.is_empty()


func _show() -> void:
	var on := is_lit()
	var club := Lull.of(self)
	_words.text = "SILENCE" if club != null and club.hiding else "ON AIR"
	_glass.set_surface_override_material(0, Blocks.material("#e0301c r0.3 g1.7" if on else "#4a1712 r0.25"))
	_words.modulate = Color("fff0dc") if on else Color("8a4a40")
	if on and _glow == null:
		_glow = lamp(Vector3(0, 0, 0.3), Color("ff5a40"), 0.5, 2.6)
	if _glow != null:
		_glow.visible = on
