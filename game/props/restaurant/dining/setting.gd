extends Prop
## The napkins on a laid table. The china and silver come from data. A napkin can be
## shaken out and folded again.

const TOP := 0.76

## Where the guests sit, in degrees around the table, such as "0 180".
@export var covers := "0"
@export var fold := "mitre"
## From the middle of the table to the middle of a plate.
@export var away := 0.27
## The guests whose napkin lies beside the plate, so that something can be served there.
@export var beside := ""

var loose: Array[int] = []

var _napkins: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var aside := beside.split(" ", false)
	for word: String in covers.split(" ", false):
		var i := _napkins.size()
		var turned := Basis(Vector3.UP, deg_to_rad(float(word)))
		var at := turned * (Vector3(-0.285, 0, away + 0.03) if word in aside else Vector3(0, 0.007, away)) + Vector3.UP * TOP
		var node := part(RestDiningCloth.napkin(fold), at)
		node.basis = turned
		_napkins.append(node)
		_handles.append(handle("", Vector3(0.12, 0.14, 0.12), at + Vector3.UP * 0.07, func(_player: Player) -> void: _toggle(i)))
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return loose


func restore(state: Variant) -> void:
	loose.clear()
	for i: Variant in state as Array:
		if int(i) < _napkins.size():
			loose.append(int(i))
	_show()


func _show() -> void:
	for i: int in _napkins.size():
		_napkins[i].mesh = RestDiningCloth.napkin("loose" if i in loose else fold)
		_handles[i].prompt = "Fold the napkin" if i in loose else "Shake out the napkin"


func _toggle(i: int) -> void:
	if i in loose:
		loose.erase(i)
	else:
		loose.append(i)
	sound("restaurant_dining_cloth", _napkins[i].position, -6.0)
	_show()
