class_name RomeHeavensFog
extends Prop
## The fog pot. With the lid off, it fills the boards round it, and falls through the trap.

const TOP := Vector3(0, 0.82, 0)

var running := false

var _lid: Node3D
var _layers: Array[ShaderMaterial] = []
var _sheets: Array[MeshInstance3D] = []
var _sound: AudioStreamPlayer3D
var _handle: Interactable
var _amount := 0.0


func _enter_tree() -> void:
	add_to_group(&"rome_heavens_fog")


func _ready() -> void:
	_lid = pivot(TOP)
	lathe([Vector2(0.3, 0), Vector2(0.3, 0.02), Vector2(0.2, 0.07), Vector2(0.03, 0.09), Vector2(0.02, 0.12), Vector2(0.05, 0.15), Vector2(0, 0.17)], Vector3.ZERO, "#34322f r0.6 m0.6", _lid)
	for i: int in 3:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://game/props/rome/heavens_fog.gdshader") as Shader
		paint.set_shader_parameter(&"layer", float(i))
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(9, 9)
		sheet.subdivide_width = 8
		sheet.subdivide_depth = 8
		sheet.material = paint
		var node := part(sheet, Vector3(0, 0.1 + 0.13 * i, 0))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		_layers.append(paint)
		_sheets.append(node)
	_sound = loop("loop_rome_heavens_pot", TOP, -10.0, 9.0)
	_handle = handle("", Vector3(0.7, 0.5, 0.7), TOP, func(_player: Player) -> void: work(not running))
	remember()
	work(running, false)


func work(now: bool, by_hand := true) -> void:
	running = now
	_handle.prompt = "Put the lid on the fog" if now else "Take the lid off the fog"
	_lid.position = Vector3(0.5, 0.52, 0.2) if now else TOP
	_lid.rotation.z = -1.25 if now else 0.0
	if now:
		_sound.play()
	else:
		_sound.stop()
	if by_hand:
		sound("rome_heavens_lid", TOP, -6.0)
		var heavens := RomeHeavens.of(self)
		if heavens != null:
			heavens.set_running(&"fog", now)
	set_process(true)


func _process(delta: float) -> void:
	_amount = move_toward(_amount, 1.0 if running else 0.0, delta / 9.0)
	for i: int in _layers.size():
		_layers[i].set_shader_parameter(&"amount", _amount)
		_sheets[i].visible = _amount > 0.01
	if _amount == (1.0 if running else 0.0):
		set_process(false)


func capture() -> Dictionary:
	return {"running": running}


func restore(state: Dictionary) -> void:
	work(bool(state.get("running", running)), false)
	_amount = 1.0 if running else 0.0
	set_process(true)
