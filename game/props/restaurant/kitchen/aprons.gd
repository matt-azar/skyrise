extends Prop
## Waiters' aprons and white gloves. Wearing them only changes what the mirror says. It is
## remembered in `Personne.memory.kitchen`.

var _aprons: Array[Node3D] = []
var _gloves: Node3D
var _apron: Interactable
var _glove: Interactable


func _ready() -> void:
	for i: int in 5:
		var hung := pivot(Vector3(-0.48 + 0.24 * i, 1.74, 0.07))
		part(RestShapes.mesh("Apron"), Vector3.ZERO, hung).rotation.y = 0.1 * sin(i * 2.0)
		_aprons.append(hung)
	_gloves = pivot(Vector3(0.0, 1.93, 0.09))
	for i: int in 4: # Folded in pairs, on the shelf.
		part(RestShapes.mesh("Gloves"), Vector3(-0.18 + 0.12 * i, 0, 0), _gloves).rotation.y = 0.05 * sin(i * 2.0)
	_apron = handle("", Vector3(1.2, 0.9, 0.2), Vector3(0, 1.36, 0.1), func(_player: Player) -> void:
		_toggle("apron")
		sound("hotel_curtain", Vector3(0, 1.4, 0.1), -16.0, 1.3))
	_glove = handle("", Vector3(0.6, 0.14, 0.24), Vector3(0, 1.98, 0.09), func(_player: Player) -> void:
		_toggle("gloves")
		sound("hotel_sheet", Vector3(0, 1.95, 0.1), -18.0, 1.6))
	FloorManager.when_complete(func() -> void:
		if Personne.of(self) != null:
			Personne.of(self).restored.connect(_show)
		_show())
	Blocks.light_from_probes(self)
	_show()


func _worn() -> Dictionary:
	var restaurant := Personne.of(self)
	return restaurant.memory.get_or_add("kitchen", {}) if restaurant != null else {}


func _toggle(what: String) -> void:
	var worn := _worn()
	worn[what] = not bool(worn.get(what, false))
	_show()


func _show() -> void:
	var worn := _worn()
	var apron := bool(worn.get("apron", false))
	var gloves := bool(worn.get("gloves", false))
	_aprons[2].visible = not apron
	_gloves.get_child(2).set(&"visible", not gloves)
	_apron.prompt = "Hang up the apron" if apron else "Tie on an apron"
	_glove.prompt = "Take off the gloves" if gloves else "Put on white gloves"
