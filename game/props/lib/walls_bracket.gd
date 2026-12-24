class_name LibWallsBracket
extends Prop
## An old gas bracket. `LibWallsGas` lights each one as somebody comes near, and
## turns it down again behind them. It can be turned by hand too.

const GROUP := &"lib_walls_brackets"
const FLAME_AT := Vector3(0, 0.115, 0.22)

var lit := false
## Turned off by hand. It stays off until the player has gone.
var is_refused := false

var _flame: MeshInstance3D
var _key: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	var fan: Array[Vector2] = [Vector2(0, 0), Vector2(0.007, 0.004), Vector2(0.016, 0.022), Vector2(0.014, 0.045), Vector2(0.005, 0.072), Vector2(0, 0.08)]
	_flame = lathe(fan, FLAME_AT, "#ffb45e g3")
	_flame.scale = Vector3(1.4, 1.0, 0.45)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.visibility_range_end = 0.0
	_key = handle("Turn up the gas", Vector3(0.16, 0.32, 0.26), Vector3(0, 0.03, 0.14), func(_player: Player) -> void:
		is_refused = lit
		light(not lit))
	_flame.hide()


func light(now: bool) -> void:
	if now == lit:
		return
	lit = now
	_flame.visible = now
	_key.prompt = "Turn down the gas" if now else "Turn up the gas"
	sound("lib_walls_gas_on" if now else "haunted_gas_off", FLAME_AT, -14.0 if now else -20.0, randf_range(0.94, 1.08))
	if now:
		_flame.scale.y = 0.2
		create_tween().tween_property(_flame, ^"scale:y", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Where its light comes from.
func light_at() -> Vector3:
	return to_global(FLAME_AT + Vector3(0, 0.06, 0.1))
