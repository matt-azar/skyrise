class_name HauntedTrapdoor
extends HauntedProp
## A trapdoor to a cellar that is not on any plan. Something knocks on it from
## below, until it is opened.

const KNOCKS: Array[String] = ["It is dark, and a long way down.", "Something at the bottom looks up, and is embarrassed.", "\"Sorry,\" says the cellar. \"Wrong house.\""]

var is_open := false

var _lid: Node3D
var _hole: ShaderMaterial
var _handle: Interactable
var _body: AnimatableBody3D
var _looks := 0
var _wait := 14.0


func _ready() -> void:
	remember()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.96, 0.96)
	_hole = ShaderMaterial.new()
	_hole.shader = load("res://game/props/haunted/table/shaft.gdshader") as Shader
	sheet.material = _hole
	part(sheet, Vector3(0, 0.006, 0))
	_lid = pivot(Vector3(0, 0.03, -0.48))
	for i: int in 5:
		box(Vector3(0.188, 0.03, 0.96), Vector3(-0.384 + 0.192 * i, 0, 0.48), "#2e2218 r0.95", _lid)
	for z: float in [0.18, 0.78]:
		box(Vector3(0.94, 0.02, 0.07), Vector3(0, -0.02, z), "#241a12 r0.95", _lid)
		box(Vector3(0.05, 0.006, 0.36), Vector3(-0.35 if z < 0.5 else 0.35, 0.017, 0.2), "haunted_iron", _lid)
	tube([Vector3(-0.05, 0.02, 0.84), Vector3(-0.05, 0.035, 0.88), Vector3(0, 0.035, 0.9), Vector3(0.05, 0.035, 0.88), Vector3(0.05, 0.02, 0.84)], 0.007, "haunted_iron", _lid)
	_handle = handle("", Vector3(0.96, 0.08, 0.96), Vector3(0, 0, 0.48), func(_by: Player) -> void: open(not is_open), _lid)
	handle("Call down", Vector3(0.8, 0.02, 0.8), Vector3(0, 0.01, 0.0), func(_by: Player) -> void:
		sound("hotel_knock_back", Vector3(0, -1.0, 0), -14.0, 0.7)
		Captions.say(self, KNOCKS[_looks % KNOCKS.size()])
		_looks += 1)
	open(false, 0.0)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	open(bool(state), 0.0)


func open(now: bool, seconds := 0.9) -> void:
	is_open = now
	_handle.prompt = "Shut the trapdoor" if now else "Open the trapdoor"
	_hole.set_shader_parameter(&"opened", 1.0 if now else 0.0)
	var angle := -1.9 if now else 0.0
	if seconds > 0.0:
		sound("greenhouse_creak" if now else "thud", Vector3.ZERO, -8.0, 0.7)
		create_tween().tween_property(_lid, ^"rotation:x", angle, seconds).set_trans(Tween.TRANS_SINE)
	else:
		_lid.rotation.x = angle


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(18.0, 45.0)
	var house := HauntedHouse.of(self)
	if is_open or house == null or not house.is_restless() or house.distance(global_position) > 6.0:
		return
	sound("hotel_knock", Vector3(0, 0, 0.2), -10.0, 0.7)
	var bump := create_tween() # The lid lifts a little.
	for i: int in 3:
		bump.tween_property(_lid, ^"rotation:x", -0.035, 0.06)
		bump.tween_property(_lid, ^"rotation:x", 0.0, 0.1)
		bump.tween_interval(0.12)
	house.tell(&"knock", {"at": global_position})
