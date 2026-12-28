class_name HotelDoors
extends Prop
## Doors and drawers for a cupboard, icebox or range. Each entry in `doors` is
## "kind x y z width height", with kinds L and R (hinge side), D (drops down)
## and O (a drawer), at the middle of the door's face.

const HINGED := preload("res://game/props/hinged.gd")

@export var doors := ""
@export var material := "hotel_walnut"
@export var title := "door"
@export var drawer_depth := 0.4
## What lies in the drawers, one for each, split by "|".
@export var inside := ""

var _out: Array[bool] = []
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var contents := inside.split("|", false)
	var number := 0
	for entry: String in doors.split(";", false):
		number += 1
		var words_in := entry.strip_edges().split(" ", false)
		var at := Vector3(words_in[1].to_float(), words_in[2].to_float(), words_in[3].to_float())
		var size := Vector3(words_in[4].to_float(), words_in[5].to_float(), 0.024)
		if words_in[0] == "O":
			_add_drawer(at, size, contents[_drawers.size()] if _drawers.size() < contents.size() else "Empty, and lined with fresh paper.")
			continue
		var door := HINGED.new() as Prop
		door.name = "Door%d" % number
		door.set(&"door", size)
		door.set(&"at", at)
		door.set(&"material", material)
		door.set(&"right", words_in[0] == "R")
		door.set(&"drops", words_in[0] == "D")
		door.set(&"title", title)
		if words_in[0] == "D":
			door.set(&"angle", 85.0)
		add_child(door)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return _out


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _out.size()):
		_out[i] = bool(state[i])
		_drawers[i].position.z = drawer_depth * 0.8 if _out[i] else 0.0
		_handles[i].prompt = "Close the drawer" if _out[i] else "Open the drawer"


func _add_drawer(at: Vector3, size: Vector3, words_inside: String) -> void:
	var which := _drawers.size()
	var drawer := pivot(Vector3.ZERO)
	_drawers.append(drawer)
	_out.append(false)
	rounded(size, 0.006, at, material, drawer)
	_drawer_pull(minf(size.x * 0.4, 0.2), at + Vector3(0, 0, size.z / 2.0), drawer)
	var deep := drawer_depth
	box(Vector3(size.x - 0.04, 0.01, deep), at + Vector3(0, -size.y / 2.0 + 0.02, -deep / 2.0), "#c8b088 r0.9", drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, size.y * 0.7, deep), at + Vector3(side * (size.x / 2.0 - 0.02), -size.y * 0.1, -deep / 2.0), "#a88860 r0.8", drawer)
	for i: int in 7: # Spoons, mostly.
		box(Vector3(0.012, 0.004, 0.17), at + Vector3((i - 3) * size.x * 0.11, -size.y / 2.0 + 0.029, -deep * 0.45), "#dcd8cc r0.2 m0.6", drawer).rotation.y = 0.08 * sin(i * 2.4)
	_handles.append(handle("Open the drawer", size + Vector3(0, 0, 0.05), at, func(_player: Player) -> void:
		_out[which] = not _out[which]
		_handles[which].prompt = "Close the drawer" if _out[which] else "Open the drawer"
		sound("hotel_hatch", at, -14.0, 1.4)
		create_tween().tween_property(drawer, "position:z", deep * 0.8 if _out[which] else 0.0, 0.3).set_trans(Tween.TRANS_SINE)
		if _out[which]:
			Captions.say(self, words_inside), drawer))


## A bowed brass rod between two round plates.
func _drawer_pull(wide: float, foot: Vector3, drawer: Node3D) -> void:
	var brass := Blocks.material("hotel_brass")
	var half := wide / 2.0
	part(Shapes.tube(PackedVector3Array([Vector3(-half, 0, 0), Vector3(-half * 0.92, -0.004, 0.02), Vector3(-half * 0.5, -0.01, 0.03), Vector3(half * 0.5, -0.01, 0.03), Vector3(half * 0.92, -0.004, 0.02), Vector3(half, 0, 0)]), 0.0055, brass, 8), foot, drawer)
	for end: float in [-half, half]:
		part(Shapes.tube(PackedVector3Array([Vector3(end, 0, 0), Vector3(end, 0, 0.005)]), 0.012, brass, 10), foot, drawer)
