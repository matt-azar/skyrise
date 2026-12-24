class_name HauntedStringLight
extends HauntedSleep
## One bare bulb on a wire, with a string to pull. The builders ran it up in
## 1926. Moths go round it while it is lit. The origin is on the ceiling.

@export var lit := true
@export var drop := 0.55

var _bulb: MeshInstance3D
var _light: OmniLight3D
var _string: Node3D
var _use: Interactable
var _wings: Array[Node3D] = []


func _ready() -> void:
	remember()
	var still := pivot(Vector3.ZERO)
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.045, -0.02), Vector2(0, -0.024)] as Array[Vector2], Vector3.ZERO, "#2a201a r0.6", still)
	tube([Vector3.ZERO, Vector3(0, -drop, 0)] as Array[Vector3], 0.004, "#3a2c20 r0.9", still)
	lathe([Vector2(0, 0.0), Vector2(0.018, -0.002), Vector2(0.021, -0.03), Vector2(0.021, -0.06), Vector2(0, -0.062)] as Array[Vector2], Vector3(0, -drop, 0), "haunted_brass", still)
	fuse(still)
	_bulb = part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.016, -0.02), Vector2(0.032, -0.055), Vector2(0.03, -0.078), Vector2(0.012, -0.094), Vector2(0, -0.1)]), Blocks.material("#ffcf90 g3"), 20), Vector3(0, -drop - 0.06, 0))
	_string = pivot(Vector3(0.03, -drop - 0.04, 0))
	tube([Vector3.ZERO, Vector3(0, -0.42, 0)] as Array[Vector3], 0.0018, "#b8ac90 r1", _string)
	ball(0.009, Vector3(0, -0.425, 0), "haunted_bone", _string)
	fuse(_string)
	_light = lamp(Vector3(0, -drop - 0.12, 0), Color(1, 0.74, 0.46), 1.2, 5.0)
	for i: int in 3:
		var moth := pivot(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			var wing := pivot(Vector3.ZERO, moth)
			part(HauntedShapes.prism(PackedVector2Array([Vector2(0, -0.004), Vector2(0.02 * side, 0.004), Vector2(0.015 * side, 0.016), Vector2(0, 0.008)]), 0.0006, Blocks.material("#a89470 r1")), Vector3.ZERO, wing)
		_wings.append(moth)
	_use = handle("", Vector3(0.14, 0.5, 0.14), _string.position + Vector3(0, -0.24, 0), func(_player: Player) -> void:
		_set_lit(not lit)
		sound("hotel_plug", _string.position, -8.0, 1.2)
		var tug := create_tween().set_trans(Tween.TRANS_SINE)
		tug.tween_property(_string, "position:y", -drop - 0.08, 0.08)
		tug.tween_property(_string, "position:y", -drop - 0.04, 0.2))
	_set_lit(lit)
	tend(8.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))


func _set_lit(now: bool) -> void:
	lit = now
	_use.prompt = "Pull the string"
	_light.visible = now
	_bulb.transparency = 0.0 if now else 0.75
	for moth: Node3D in _wings:
		moth.visible = now


func _process(_delta: float) -> void:
	if not lit:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i: int in _wings.size():
		var a := t * (1.7 + 0.5 * i) + i * 2.0
		var moth := _wings[i]
		moth.position = Vector3(cos(a) * (0.11 + 0.05 * sin(a * 1.7)), -drop - 0.12 + 0.07 * sin(a * 2.3 + i), sin(a) * (0.12 + 0.03 * i))
		moth.rotation.y = -a
		(moth.get_child(0) as Node3D).rotation.y = 0.9 * sin(t * 38.0 + i)
		(moth.get_child(1) as Node3D).rotation.y = -0.9 * sin(t * 38.0 + i)
