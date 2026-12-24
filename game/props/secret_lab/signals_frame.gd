class_name LabSignalsFrame
extends Prop
## A cabinet of the computer. The lamps behind the dark sheet follow its work. One of
## them opens, and the staff have found a use for the warmth.

@export var seed := 0.0
@export var opens := false

var is_open := false
var has_lunch := true
var _net: LabSignals
var _lamps: ShaderMaterial
var _door: Node3D
var _handle: Interactable
var _lunch: Node3D
var _lunch_handle: Interactable
var _glow: MultiMeshInstance3D
var _busy := 0.0


func _ready() -> void:
	_lamps = ShaderMaterial.new()
	_lamps.shader = load("res://game/props/secret_lab/signals_lamps.gdshader") as Shader
	_lamps.set_shader_parameter(&"cells", Vector2(24, 10))
	_lamps.set_shader_parameter(&"shape", Vector2(0.78, 0.36))
	_lamps.set_shader_parameter(&"seed", seed)
	part(LabSignalsKit.quad(Vector2(0.78, 0.36), _lamps), Vector3(0, 1.56, 0.3565))
	if opens:
		_build_door()
		remember()
	add_to_group(&"lab_signals_frame")


func _build_door() -> void:
	# Sixty valves on their chassis, warm as an oven.
	var valve := Shapes.lathe(PackedVector2Array([Vector2(0.011, 0), Vector2(0.013, 0.01), Vector2(0.013, 0.045), Vector2(0.007, 0.056), Vector2(0, 0.058)]), Blocks.material("#ffb870 r0.15 g0.8"), 10)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = valve
	many.instance_count = 60
	for i: int in 60:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-0.33 + (i % 12) * 0.06, 0.2 + (i / 12) * 0.2 + (0.0 if i < 36 else 0.045), 0.2 + 0.05 * (i % 2))))
	_glow = MultiMeshInstance3D.new()
	_glow.multimesh = many
	add_child(_glow)
	_lunch = pivot(Vector3(0.14, 0.79, 0.26))
	rounded(Vector3(0.15, 0.05, 0.12), 0.014, Vector3(0, 0.025, 0), "#c9cccd r0.25 m0.9", _lunch)
	rounded(Vector3(0.09, 0.012, 0.05), 0.005, Vector3(0.01, 0.053, 0.01), "#d8dadb r0.2 m0.9", _lunch)
	var tag := words("I.H.", 0.024, Vector3(0, 0.03, 0.062), Color("25356b"), "hand", _lunch)
	tag.rotation.z = 0.08
	_lunch_handle = handle("Take the foil packet", Vector3(0.2, 0.12, 0.18), Vector3(0.14, 0.82, 0.29), _take_lunch)
	_lunch_handle.name = "Lunch"
	_door = pivot(Vector3(-0.42, 0.1, 0.352))
	rounded(Vector3(0.84, 1.2, 0.024), 0.006, Vector3(0.42, 0.6, 0), "#b7a27c r0.45", _door)
	for i: int in 9:
		box(Vector3(0.6, 0.007, 0.004), Vector3(0.42, 0.12 + i * 0.022, 0.012), "#6d6045 r0.7", _door)
	rounded(Vector3(0.022, 0.13, 0.03), 0.008, Vector3(0.78, 0.66, 0.024), "#b9bcbd r0.3 m0.85", _door)
	part(LabSignalsKit.panel("volts"), Vector3(0.42, 0.92, 0.0135), _door)
	_handle = handle("Open the cabinet", Vector3(0.8, 0.9, 0.06), Vector3(0.42, 0.65, 0.01), func(_player: Player) -> void:
		set_open(not is_open), _door)
	_handle.name = "Door"
	_show()


func set_open(now: bool) -> void:
	is_open = now
	sound("lab_signals_door", Vector3(0, 0.8, 0.35), -5.0, 1.0 if now else 0.9)
	_show_things()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_door, "rotation:y", -1.9 if now else 0.0, 0.7)
	if not now:
		tween.tween_callback(_show)


func _show() -> void:
	_door.rotation.y = -1.9 if is_open else 0.0
	_glow.visible = is_open
	_lunch.visible = is_open and has_lunch
	_show_things()


func _show_things() -> void:
	_handle.prompt = "Shut the cabinet" if is_open else "Open the cabinet"
	if is_open:
		_glow.show()
		_lunch.visible = has_lunch
	_lunch_handle.enabled = is_open and has_lunch
	_lunch_handle.collision_layer = Interactable.LAYER if _lunch_handle.enabled else 0


func _take_lunch(player: Player) -> void:
	has_lunch = false
	var item := Held.new(&"lab_lunch", "Warm foil packet", Vector3(0.15, 0.05, 0.12))
	item.verb = "Eat"
	for piece: Node in _lunch.get_children():
		item.add_child(piece.duplicate())
	item.on_use = func(eater: Player) -> void:
		Captions.say(eater, "Cheese and pickle. It has been toasting since Tuesday.", 3.5)
		Sounds.play(eater, "lab_signals_foil", Vector3(0, 1.4, 0), -6.0)
		Hands.of(eater).discard()
	Hands.of(player).take(item)
	sound("lab_signals_foil", Vector3(0.14, 0.8, 0.3), -8.0)
	_show_things()


## Lets the lamps run for some seconds.
func work(seconds: float) -> void:
	_busy = 1.0
	_lamps.set_shader_parameter(&"busy", 1.0)
	await get_tree().create_timer(seconds, false).timeout
	_lamps.set_shader_parameter(&"busy", 0.0)


func capture() -> Variant:
	return {"open": is_open, "lunch": has_lunch}


func restore(state: Variant) -> void:
	is_open = bool(state.get("open", false))
	has_lunch = bool(state.get("lunch", true))
	if _door != null:
		_show()
