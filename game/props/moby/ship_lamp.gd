class_name MobyShipLamp
extends Prop
## A deck lantern that burns whale oil. It hangs from a crook on the rail or a line from the
## rigging, swings when she leans, and can be put out.

const GROUP := &"moby_ship_lamps"
const TALL := 0.31 # From the ring down to the flame.

## "crook" stands on the rail, "line" hangs down from the origin, "none" hangs by itself.
@export var hung := "crook"
@export var line := 1.0 ## How long the line is.
@export var on := true
@export var shines := false ## Whether it is a real light. Few are: each costs speed.

var _swing: Node3D
var _flame: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable
var _lean := 0.0
var _tilt := Vector2.ZERO # Angle and speed.


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(MobyShipGear.SWAYS)
	remember()
	var ring := Vector3.ZERO
	if hung == "crook":
		tube([Vector3(0, 0, 0), Vector3(0, 0.62, 0), Vector3(0.02, 0.76, 0), Vector3(0.10, 0.84, 0), Vector3(0.19, 0.82, 0), Vector3(0.215, 0.74, 0)], 0.012, "#26282a r0.6 m0.6")
		cylinder(0.035, 0.03, Vector3(0, 0.015, 0), "#26282a r0.6 m0.6")
		ring = Vector3(0.215, 0.755, 0)
	_swing = pivot(ring)
	var hook := Vector3.ZERO
	if hung == "line":
		hook = Vector3.DOWN * line
		tube([Vector3.ZERO, hook], 0.008, "#8f7a55 r0.95", _swing)
	part(MobyShipGear.mesh("Lantern"), hook, _swing)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://game/props/moby/ship_flame.gdshader")
	glow.set_shader_parameter(&"offset", fposmod(position.x * 3.7, 10.0))
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.10, 0.12)
	sheet.material = glow
	_flame = part(sheet, hook + Vector3(0, -TALL + 0.055, 0), _swing)
	_flame.visibility_range_end = 0.0
	if shines:
		_light = lamp(hook + Vector3(0, -TALL + 0.03, 0), Color("ffb870"), 1.1, 6.5, _swing)
	_handle = handle("Put out the lamp", Vector3(0.24, 0.42, 0.24), ring + hook + Vector3(0, -0.24, 0), func(_player: Player) -> void:
		sound("moby_ship_wick" if on else "moby_ship_match", ring, -8.0)
		_show(not on))
	set_process(false)
	_show(on)


func flame_at() -> Vector3:
	return _flame.global_position


## She leans, and it hangs true for a while, and then doesn't.
func sway(lean: float) -> void:
	_lean = lean
	set_process(true)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var pull := (9.8 / maxf(0.35, line if hung == "line" else 0.35)) * 0.35
	_tilt.y += (-(_tilt.x - _lean) * pull - _tilt.y * 0.7) * delta
	_tilt.x += _tilt.y * delta
	_swing.rotation = Vector3(_tilt.x, 0, _tilt.x * 0.3)
	if absf(_tilt.x) + absf(_tilt.y) < 0.002 and absf(_lean) < 0.002:
		_swing.rotation = Vector3.ZERO
		set_process(false)


func _show(now: bool) -> void:
	on = now
	_flame.visible = now
	if _light != null:
		_light.visible = now
	_handle.prompt = "Put out the lamp" if now else "Light the lamp"
	get_tree().call_group(&"moby_ship_water", &"light_lamps")


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("on", on)))
