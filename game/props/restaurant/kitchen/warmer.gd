extends Prop
## The plate warmer: a copper cabinet over a spirit lamp.

var lit := true
var open: Array[bool] = [false, false]

var _flame: MeshInstance3D
var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _lamp: Interactable


func _ready() -> void:
	remember()
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var door := pivot(Vector3(side * 0.49, 0.585, 0.25))
		part(RestKitchen.kept("warmer_door", func() -> Mesh:
			return RestKitchen.join([[RestKitchen.block(Vector3(0.48, 0.81, 0.018), RestKitchen.COPPER, 0.006), Vector3(0.24, 0, 0)], [RestKitchen.bar([Vector3(0.05, -0.33, 0.012), Vector3(0.04, 0.1, 0.012), Vector3(0.14, 0.33, 0.012), Vector3(0.24, 0.22, 0.012), Vector3(0.34, 0.33, 0.012), Vector3(0.44, 0.1, 0.012), Vector3(0.43, -0.33, 0.012), Vector3(0.05, -0.33, 0.012)], 0.007, RestKitchen.BRASS), Vector3.ZERO],
				[RestKitchen.bar([Vector3(0.44, 0.03, 0.012), Vector3(0.44, 0.03, 0.035), Vector3(0.44, -0.07, 0.035), Vector3(0.44, -0.07, 0.012)], 0.006, RestKitchen.BRASS), Vector3.ZERO]])), Vector3.ZERO, door).scale.x = -side
		_doors.append(door)
		_handles.append(handle("", Vector3(0.48, 0.8, 0.06), Vector3(-side * 0.24, 0, 0), func(_player: Player) -> void:
			open[i] = not open[i]
			sound("cupboard_open" if open[i] else "cupboard_close", door.position, -12.0, 1.2)
			if open[i]:
				Captions.say(self, "The plates are warm." if lit else "The plates are cold. The lamp under the cabinet is out.")
			_show(), door))
	part(RestKitchen.turned([0, 0, 0.06, 0, 0.065, 0.03, 0.02, 0.045, 0.014, 0.06, 0, 0.06], RestKitchen.BRASS, 18), Vector3(0, 0.0, 0.14))
	_flame = part(RestKitchen.turned([0, 0, 0.011, 0.01, 0.007, 0.03, 0, 0.055], "#6a9cff r1 g2.6 a0.7", 8), Vector3(0, 0.058, 0.14))
	_lamp = handle("", Vector3(0.24, 0.16, 0.16), Vector3(0, 0.08, 0.22), func(_player: Player) -> void:
		lit = not lit
		sound("hotel_match" if lit else "hotel_snuff", Vector3(0, 0.06, 0.2), -10.0)
		_show())
	Blocks.light_from_probes(self)
	_show(true)


func capture() -> Variant:
	return {"lit": lit, "open": open}


func restore(state: Variant) -> void:
	lit = bool((state as Dictionary).get("lit", true))
	for i: int in 2:
		open[i] = bool(((state as Dictionary).get("open", open) as Array)[i])
	_show(true)


func _show(at_once := false) -> void:
	_flame.visible = lit
	_lamp.prompt = "Snuff the spirit lamp" if lit else "Light the spirit lamp"
	for i: int in 2:
		_handles[i].prompt = "Close the plate warmer" if open[i] else "Open the plate warmer"
		var turned := (-1.8 if i == 0 else 1.8) if open[i] else 0.0
		if at_once:
			_doors[i].rotation.y = turned
		else:
			create_tween().tween_property(_doors[i], "rotation:y", turned, 0.45).set_trans(Tween.TRANS_SINE)
