class_name CathedralChoirStandard
extends Prop
## A tall candle on the sanctuary step. Light it or put it out.

@export var lit := true
@export var height := 1.52

var _flame: MeshInstance3D
var _wick: Interactable


func _ready() -> void:
	remember()
	_flame = part(CathedralChoirFlames.mesh(), Vector3(0, height, 0))
	_flame.scale = Vector3.ONE * 1.6
	_flame.visibility_range_end = 0.0
	_wick = handle("", Vector3(0.24, 0.7, 0.24), Vector3(0, height - 0.2, 0), func(_player: Player) -> void:
		_burn(not lit)
		sound("cathedral_choir_light", Vector3(0, height, 0), -6.0))
	_burn(lit)


func _burn(now: bool) -> void:
	lit = now
	_flame.visible = now
	_wick.prompt = "Put out the candle" if now else "Light the candle"


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_burn(bool(state))
