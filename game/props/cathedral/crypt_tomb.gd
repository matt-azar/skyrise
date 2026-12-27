class_name CathedralCryptTombCandle
extends Prop
## The candle that stands beside a bishop's tomb. Lighting all four is one of the verger's duties.

const GROUP := &"cathedral_crypt_tomb"
const WHO: Dictionary[String, String] = {
	"arden": "Bishop Thomas Arden began this cathedral in 1908.",
	"lisle": "Bishop Edward Lisle consecrated this cathedral in 1931.",
	"wray": "Bishop Henry Wray gave the cathedral its great Bible.",
	"margaret": "Margaret Arden founded the choir school.",
}

@export var bishop := "arden"
@export var flames: Array = []
@export var thing := "candle"

var lit := false

var _fire: MultiMeshInstance3D
var _halo: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var at := Vector3(flames[0][0], flames[0][1], flames[0][2])
	var wick: Array[Vector3] = [at]
	_fire = CathedralCryptFlames.add(self, wick, 1.8)
	_halo = CathedralCryptFlames.halo(self, at + Vector3(0, 0.03, 0), 0.4)
	_handle = handle("", Vector3(0.24, 0.42, 0.24), at - Vector3(0, 0.1, 0), func(_player: Player) -> void: _use())
	_show()


func _use() -> void:
	lit = not lit
	sound("cathedral_crypt_light" if lit else "cathedral_crypt_out", _handle.position, -8.0, randf_range(0.94, 1.06))
	_show()
	if not lit:
		return
	Captions.say(self, WHO[bishop])
	if get_tree().get_nodes_in_group(GROUP).all(func(each: CathedralCryptTombCandle) -> bool: return each.lit):
		Cathedral.keep(self, "crypt")


func _show() -> void:
	_fire.visible = lit
	_halo.visible = lit
	_handle.prompt = ("Put out the " if lit else "Light the ") + thing


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()
