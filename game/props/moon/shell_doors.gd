class_name MoonDoors
extends Prop
## Gives the inside doors the station's own leaf: pressed steel with a frosted window. The doors
## themselves are the building's, made from the walls in tools/floors/moon_base.py.

const MODEL := "res://art/models/moon_shell/door.glb"
const LEAF := 0.95 # The width the model was made for.
const INK := Color("2c3a32")
## What a door says on the side toward the wall's left and right, as one walks along the wall.
const NAMES: Dictionary[String, String] = {
	"bunks": "BUNKS", "galley": "GALLEY", "works": "WORKS", "control": "CONTROL", "observatory": "OBSERVATORY",
	"west_tube": "TUBE 1", "east_tube": "TUBE 2", "laboratory": "LABORATORY", "suit_room": "SUITS",
}

var _model: PackedScene


func _ready() -> void:
	_model = load(MODEL) as PackedScene
	FloorManager.when_complete(_dress)


func _dress() -> void:
	if not is_inside_tree():
		return
	var base := MoonBase.of(self)
	for node: Node in get_node(^"../../Walls").find_children("*", "Door", true, false):
		var door := node as Door
		if door.get_child_count() == 0:
			continue
		var hinge := door.get_child(0) as Node3D
		for part: Node in hinge.get_children():
			if part is MeshInstance3D:
				(part as MeshInstance3D).hide()
		var leaf := _model.instantiate() as Node3D
		leaf.name = "StationLeaf"
		leaf.position.x = door.width / 2.0
		leaf.scale.x = door.width / LEAF
		hinge.add_child(leaf)
		Blocks.light_from_probes(leaf)
		if base == null:
			continue
		for side: float in [-1.0, 1.0]:
			var behind := base.place_of(door.to_global(Vector3(0, 1, -side * 0.4)))
			if NAMES.has(behind):
				var face := pivot(Vector3(door.width / 2.0, 1.03, side * 0.0235), hinge)
				face.rotation.y = 0.0 if side > 0.0 else PI
				words(NAMES[behind], 0.075, Vector3(-side * 0.13, 0, 0), INK, "sign", face).visibility_range_end = 14.0
