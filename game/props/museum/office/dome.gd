extends Prop
## A specimen on a turntable under a glass dome that lifts.

var lifted := false

var _glass: Node3D
var _table: Node3D
var _cover: Interactable
var _turning := false


func _ready() -> void:
	remember()
	_table = pivot(Vector3(0, 1.0, 0))
	lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.155, 0.012), Vector2(0.14, 0.025), Vector2(0, 0.025)], Vector3.ZERO, "museum_walnut", _table)
	tube([Vector3(0, 0.02, -0.02), Vector3(0, 0.09, -0.02)], 0.005, "museum_brass", _table)
	MuseumStores.model("museum_off_mandrill", _table, Vector3(0, 0.09, 0), 0.0)
	_glass = pivot(Vector3(0, 1.0, 0))
	var mesh := lathe([Vector2(0.175, 0), Vector2(0.175, 0.2), Vector2(0.16, 0.27), Vector2(0.12, 0.325), Vector2(0.06, 0.352), Vector2(0, 0.36)], Vector3.ZERO, "glass", _glass)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lathe([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.018, 0.015), Vector2(0.012, 0.03), Vector2(0, 0.034)], Vector3(0, 0.36, 0), "museum_brass", _glass)
	_cover = handle("", Vector3(0.36, 0.16, 0.36), Vector3(0, 0.31, 0), func(_player: Player) -> void: _lift(not lifted), _glass)
	handle("Turn the specimen", Vector3(0.36, 0.2, 0.36), Vector3(0, 1.11, 0), func(_player: Player) -> void: _turn())
	_lift(false, true)


func capture() -> Dictionary:
	return {"lifted": lifted, "turn": _table.rotation.y}


func restore(state: Dictionary) -> void:
	_table.rotation.y = float(state.get("turn", 0.0))
	_lift(bool(state.get("lifted", false)), true)


func _turn() -> void:
	if _turning:
		return
	_turning = true
	sound("museum_off_drawer", Vector3(0, 1, 0), -22.0, 1.6)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_table, "rotation:y", _table.rotation.y + PI / 3.0, 0.9)
	tween.tween_callback(func() -> void: _turning = false)


func _lift(up: bool, instant := false) -> void:
	lifted = up
	_cover.prompt = "Replace the dome" if up else "Lift the dome"
	# Set down on the shelf beside, or over the skull.
	var to := Vector3(0.42, 1.0, 0) if up else Vector3(0, 1.0, 0)
	if instant:
		_glass.position = to
		return
	sound("museum_off_glass", Vector3(0, 1.2, 0), -12.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_glass, "position", _glass.position + Vector3.UP * 0.42, 0.4)
	tween.tween_property(_glass, "position", to + Vector3.UP * 0.42, 0.4)
	tween.tween_property(_glass, "position", to, 0.4)
