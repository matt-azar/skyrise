extends Prop
## A linen napkin folded into a fan. It can be opened and folded again.

const REMARKS: PackedStringArray = [
	"Embroidered in one corner: a very small 4.",
	"Ironed this evening.",
	"A name was unpicked here, stitch by stitch.",
]

@export var remark := -1

var _open := false
var _fan: Node3D
var _flat: Node3D
var _handle: Interactable


func _ready() -> void:
	_fan = pivot(Vector3.ZERO)
	for i: int in 13: # Pleats, spread from the ring.
		var turn := lerpf(-1.28, 1.28, i / 12.0)
		var pleat := MeshInstance3D.new()
		pleat.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.004, 0.0), Vector2(0.004, 0.0), Vector2(0.0155, 0.112), Vector2(0.0, 0.12), Vector2(-0.0155, 0.112)]), 0.004, Blocks.material("hotel_linen"))
		pleat.position = Vector3(0, 0.03, 0.007 * (1 if i % 2 == 0 else -1))
		pleat.rotation = Vector3(-0.08, 0.35 * (1 if i % 2 == 0 else -1), turn)
		_fan.add_child(pleat)
	lathe([Vector2(0.02, 0), Vector2(0.023, 0.002), Vector2(0.023, 0.03), Vector2(0.02, 0.032)], Vector3(0, 0, 0), "hotel_gold", _fan)
	rounded(Vector3(0.05, 0.03, 0.03), 0.01, Vector3(0, 0.02, 0), "hotel_linen", _fan)
	_flat = pivot(Vector3.ZERO)
	for i: int in 2:
		rounded(Vector3(0.2, 0.004, 0.2), 0.0018, Vector3(0.004 * i, 0.007 + i * 0.004, -0.004 * i), "hotel_linen", _flat).rotation.y = 0.2 + i * 0.05
	words("4" if _which() == 0 else "E", 0.02, Vector3(0.075, 0.0145, 0.075), Color("8a6a30"), "script", _flat).rotation = Vector3(-PI / 2.0, 0.22, 0)
	_flat.hide()
	_handle = handle("Unfold the napkin", Vector3(0.24, 0.17, 0.16), Vector3(0, 0.08, 0), _on_used)
	Blocks.light_from_probes(self)


func _which() -> int:
	return remark if remark >= 0 else String(name).md5_text().left(4).hex_to_int() % REMARKS.size()


func _on_used(_player: Player) -> void:
	_open = not _open
	_fan.visible = not _open
	_flat.visible = _open
	_handle.prompt = "Fold it into a fan" if _open else "Unfold the napkin"
	sound("page", Vector3.ZERO, -14.0, 0.7)
	if _open:
		Captions.say(self, REMARKS[_which()])
