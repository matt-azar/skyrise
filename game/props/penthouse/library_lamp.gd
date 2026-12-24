extends Prop
## A lamp with a switch. The stand comes from data and the shade is made here,
## so that it can glow. `shade` is one of the outlines below.

const SHADES: Dictionary[String, Array] = {
	"floor": [[0.235, 0.0], [0.24, 0.012], [0.19, 0.19], [0.185, 0.2]],
	"table": [[0.17, 0.0], [0.174, 0.01], [0.125, 0.14], [0.12, 0.15]],
	"sconce": [[0.02, 0.0], [0.05, 0.03], [0.1, 0.24], [0.104, 0.26]],
}

@export var shade := "table"
## Lists of three, as floor data has no other way to write a place.
@export var shade_at: Array = [0, 0.42, 0]
@export var switch_at: Array = [0, 0.25, 0]
@export var switch_size: Array = [0.24, 0.5, 0.24]
@export var energy := 1.2
@export var reach := 5.0
@export var is_on := true

var _shade: MeshInstance3D
var _light: OmniLight3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var outline: Array[Vector2] = []
	for point: Array in SHADES[shade]:
		outline.append(Vector2(point[0], point[1]))
	_shade = lathe(outline, _vector(shade_at), "pent_cream")
	_light = lamp(_vector(shade_at) + Vector3(0, 0.1, 0.12 if shade == "sconce" else 0.0), Color("ffc07a"), energy, reach)
	_switch = handle("", _vector(switch_size), _vector(switch_at), func(_player: Player) -> void:
		sound("click", _vector(switch_at), -9.0, 0.9)
		_set_on(not is_on))
	_set_on(is_on)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	_set_on(bool(state))


func _set_on(now: bool) -> void:
	is_on = now
	_light.visible = now
	_shade.material_override = Blocks.material("#ffd79a g1.5" if now else "#d8c8a4 r0.9")
	_switch.prompt = "Turn off the lamp" if now else "Turn on the lamp"


func _vector(list: Array) -> Vector3:
	return Vector3(list[0], list[1], list[2])
