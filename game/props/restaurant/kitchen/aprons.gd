extends Prop
## Waiters' aprons and white gloves. Wearing them changes nothing except what the mirror
## says, which is what uniforms are for. It is remembered in `Personne.memory.kitchen`.

var _aprons: Array[Node3D] = []
var _gloves: Node3D
var _apron: Interactable
var _glove: Interactable


func _ready() -> void:
	for i: int in 5:
		var hung := pivot(Vector3(-0.48 + 0.24 * i, 1.74, 0.07))
		part(RestKitchen.kept("apron", _apron_mesh), Vector3.ZERO, hung).rotation.y = 0.1 * sin(i * 2.0)
		_aprons.append(hung)
	_gloves = pivot(Vector3(0.0, 1.93, 0.09))
	for i: int in 4: # Folded in pairs, on the shelf.
		part(RestKitchen.block(Vector3(0.1, 0.018, 0.17), "#f6f3ea r0.95", 0.008), Vector3(-0.17 + 0.115 * i, 0.01, 0), _gloves)
		part(RestKitchen.block(Vector3(0.09, 0.014, 0.16), "#fbf9f2 r0.95", 0.007), Vector3(-0.168 + 0.115 * i, 0.026, 0.002), _gloves)
	_apron = handle("", Vector3(1.2, 0.9, 0.2), Vector3(0, 1.36, 0.1), func(_player: Player) -> void:
		var now := _toggle("apron")
		sound("hotel_curtain", Vector3(0, 1.4, 0.1), -16.0, 1.3)
		Captions.say(self, "Twice round, and tied in front. You feel taller." if now else "Back on its hook, with the others."))
	_glove = handle("", Vector3(0.6, 0.14, 0.24), Vector3(0, 1.98, 0.09), func(_player: Player) -> void:
		var now := _toggle("gloves")
		sound("hotel_sheet", Vector3(0, 1.95, 0.1), -18.0, 1.6)
		Captions.say(self, "White gloves. You have never touched anything in your life." if now else "Off, finger by finger."))
	FloorManager.when_complete(func() -> void:
		if Personne.of(self) != null:
			Personne.of(self).restored.connect(_show)
		_show())
	Blocks.light_from_probes(self)
	_show()


static func _apron_mesh() -> Mesh:
	# Long folds, narrow at the hook and wide at the hem.
	var parts: Array = []
	for i: int in 7:
		var x := (i - 3) * 0.027
		parts.append([RestKitchen.bar([Vector3(x * 0.25, -0.01, 0), Vector3(x * 0.8, -0.2, 0.012 * (i % 2)), Vector3(x * 1.1, -0.92, 0.024 * (i % 2))], 0.0175, "rest_linen", 6), Vector3.ZERO])
	parts.append([RestKitchen.bar([Vector3(-0.02, -0.02, 0.02), Vector3(-0.045, -0.2, 0.045), Vector3(-0.035, -0.5, 0.05)], 0.004, "rest_linen", 5), Vector3.ZERO])
	return RestKitchen.join(parts)


func _worn() -> Dictionary:
	var restaurant := Personne.of(self)
	return restaurant.memory.get_or_add("kitchen", {}) if restaurant != null else {}


func _toggle(what: String) -> bool:
	var worn := _worn()
	worn[what] = not bool(worn.get(what, false))
	_show()
	return worn[what]


func _show() -> void:
	var worn := _worn()
	var apron := bool(worn.get("apron", false))
	var gloves := bool(worn.get("gloves", false))
	_aprons[2].visible = not apron
	_gloves.get_child(2).set(&"visible", not gloves)
	_gloves.get_child(3).set(&"visible", not gloves)
	_apron.prompt = "Hang up the apron" if apron else "Tie on an apron"
	_glove.prompt = "Take off the gloves" if gloves else "Put on white gloves"
