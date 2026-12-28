class_name InfernoB15Drawers
extends Prop
## The drawers of B15 that can be pulled out. Each holds something small that was somebody's, and fire burns behind it.

const MODEL := "res://art/models/inferno_b15/drawers.glb"
const PLACES := "res://data/finale/inferno_b15.json"
const OUT := 0.31
const OUT_HIGH := 0.2 ## Of those by a ladder, which rolls past them.
## What lies in them: the model, how it is turned, and how high its middle is over the bottom.
const THINGS: Array[Array] = [
	["round_spectacles/round_spectacles.gltf", Vector3(0, 24, 0), 0.023],
	["vintage_pocket_watch/vintage_pocket_watch.gltf", Vector3(-90, 30, 0), 0.008],
	["seadogs_compass/seadogs_compass.gltf", Vector3(0, -20, 0), 0.001],
	["basement_glove_child/basement_glove_child.gltf", Vector3(0, 160, 0), 0.004],
	["reststop_key/key.glb", Vector3(0, 40, 0), 0.01],
	["lambis_shell/lambis_shell.gltf", Vector3(0, 35, 0), 0.001],
	["round_spectacles/round_spectacles.gltf", Vector3(0, -50, 0), 0.023],
	["magnifying_glass_01/magnifying_glass_01.gltf", Vector3(-90, 0, 70), 0.014],
	["basement_glove_kid/basement_glove_kid.gltf", Vector3(0, 20, 0), 0.004],
	["vintage_pocket_watch/vintage_pocket_watch.gltf", Vector3(-90, -65, 0), 0.008],
]

var _drawers: Array[Node3D] = []
var _open: Array[bool] = []
var _glow: OmniLight3D


func _ready() -> void:
	remember()
	add_to_group(&"inferno_b15_drawers") # For the picture of an open one.
	var parts := InfernoParts.of(MODEL)
	var places: Array = (Building.read_json(PLACES) as Dictionary).drawers
	_glow = lamp(Vector3.ZERO, Color(1.0, 0.5, 0.2), 0.0, 1.0)
	_glow.visible = false
	for i: int in places.size():
		var place: Dictionary = places[i]
		var stand := pivot(InfernoB15Files.vector(place.at))
		stand.rotation_degrees.y = float(place.yaw)
		var drawer := pivot(Vector3.ZERO, stand)
		part(parts["drawer_%d" % i], Vector3.ZERO, drawer)
		var thing: Array = THINGS[i]
		var inside := (load("res://art/models/" + String(thing[0])) as PackedScene).instantiate() as Node3D
		inside.position = Vector3(0, float((place.size as Array)[1]) * 0.5 + 0.013 + float(thing[2]), -0.19 if stand.position.y < 1.5 else -0.1)
		inside.rotation_degrees = thing[1]
		drawer.add_child(inside)
		inside.visible = false
		drawer.set_meta(&"inside", inside)
		_drawers.append(drawer)
		_open.append(false)
		var wide := float((place.size as Array)[0])
		var high := float((place.size as Array)[1])
		var grip := handle("Open", Vector3(wide, high, 0.1), Vector3(0, high / 2.0, 0.05), func(_who: Player) -> void: slide(i), drawer)
		drawer.set_meta(&"grip", grip)


## Pulls a drawer out or pushes it in.
func slide(i: int) -> void:
	_open[i] = not _open[i]
	var drawer := _drawers[i]
	(drawer.get_meta(&"grip") as Interactable).prompt = "Close" if _open[i] else "Open"
	var inside: Node3D = drawer.get_meta(&"inside")
	inside.visible = true
	var place := drawer.get_parent() as Node3D
	sound("office80_drawer_open" if _open[i] else "office80_drawer_close", place.position, -5.0, 0.86)
	var move := create_tween()
	move.tween_property(drawer, ^"position:z", _out(i) if _open[i] else 0.0, 0.9 if _open[i] else 0.6).set_trans(Tween.TRANS_SINE)
	if _open[i]:
		_glow.position = place.transform * Vector3(0, 0.34, 0.16)
		_glow.visible = true
		create_tween().tween_property(_glow, ^"light_energy", 0.7, 0.9)
	else:
		move.tween_callback(func() -> void: inside.visible = _open[i])
		if not _open.has(true):
			create_tween().tween_property(_glow, ^"light_energy", 0.0, 0.5)


func _out(i: int) -> float:
	return OUT if (_drawers[i].get_parent() as Node3D).position.y < 1.5 else OUT_HIGH


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	var saved: Array = state
	for i: int in mini(saved.size(), _open.size()):
		_open[i] = saved[i]
		_drawers[i].position.z = _out(i) if _open[i] else 0.0
		(_drawers[i].get_meta(&"inside") as Node3D).visible = _open[i]
		(_drawers[i].get_meta(&"grip") as Interactable).prompt = "Close" if _open[i] else "Open"
