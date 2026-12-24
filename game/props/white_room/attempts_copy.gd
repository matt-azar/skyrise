class_name WhiteRoomCopy
## Puts the suite's furniture in other places and sizes. Kinds that do not exist
## yet are left out.

const FOLDER := "res://game/props/generated/"
const QUILT := "#6f8f78 r0.8"


## A whole prop with everything in it that can be used. Null if there is none.
## Set what it needs in `with` before it starts.
static func whole(parent: Node3D, id: String, kind: String, at: Vector3, yaw := 0.0, times := 1.0, with: Dictionary = {}) -> Node3D:
	var path := FOLDER + kind + ".tscn"
	if not ResourceLoader.exists(path):
		return null
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.name = id
	node.position = at
	node.rotation.y = deg_to_rad(yaw)
	node.scale = Vector3.ONE * times
	for key: String in with:
		node.set(key, with[key])
	parent.add_child(node)
	Blocks.light_from_probes(node)
	return node


## Only how it looks: nothing solid, nothing to use.
static func looks(parent: Node3D, kind: String, at: Vector3, yaw := 0.0, times := 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = deg_to_rad(yaw)
	root.scale = Vector3.ONE * times
	parent.add_child(root)
	var path := FOLDER + kind + ".tscn"
	if not ResourceLoader.exists(path):
		return root
	var from := (load(path) as PackedScene).instantiate() as Node3D
	for node: Node in from.find_children("*", "MeshInstance3D", true, false):
		var old := node as MeshInstance3D
		var place := old.transform
		var above := old.get_parent() as Node3D
		while above != null and above != from:
			place = above.transform * place
			above = above.get_parent() as Node3D
		var copy := MeshInstance3D.new()
		copy.mesh = old.mesh
		copy.transform = place
		copy.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(copy)
	from.free()
	return root


## The suite's bed without what makes time pass, and a cover to go on it.
static func bed(parent: Node3D, id: String, at: Vector3, yaw: float, times := 1.0) -> Node3D:
	var path := FOLDER + "wr_bed.tscn"
	if not ResourceLoader.exists(path):
		return null
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.set_script(null)
	node.name = id
	node.position = at
	node.rotation.y = deg_to_rad(yaw)
	node.scale = Vector3.ONE * times
	parent.add_child(node)
	for piece: Array in [
		[Vector3(1.98, 0.09, 1.42), 0.04, Vector3(0, 0.62, 0.32), QUILT],
		[Vector3(0.03, 0.34, 1.42), 0.012, Vector3(-0.99, 0.47, 0.32), QUILT],
		[Vector3(0.03, 0.34, 1.42), 0.012, Vector3(0.99, 0.47, 0.32), QUILT],
		[Vector3(1.99, 0.03, 0.26), 0.014, Vector3(0, 0.675, -0.3), "#eef0ec r0.85"],
	]:
		var cloth := MeshInstance3D.new()
		cloth.mesh = Blocks.rounded_mesh(piece[0], piece[1], piece[3])
		cloth.position = piece[2]
		node.add_child(cloth)
	Blocks.light_from_probes(node)
	return node


## Somewhere to lie. `top` is the middle of the mattress in the parent, `yaw` is
## the bed's, whose head is at its -Z.
static func lying(parent: Node3D, id: String, top: Vector3, yaw: float, size: Vector2, head: float) -> WhiteRoomLying:
	var station := WhiteRoomLying.new()
	station.name = id
	station.prompt = "Lie down"
	station.hint = "[Esc]  Get up"
	station.position = top - Vector3.UP * 0.12
	station.rotation.y = deg_to_rad(yaw)
	parent.add_child(station)
	Blocks.add_shape(station, "Shape", Vector3(size.x, 0.5, size.y), Vector3.ZERO)
	station.view = Marker3D.new()
	station.add_child(station.view)
	station.view.position = Vector3(size.x * 0.18, 0.42, -head)
	station.rest = station.global_basis * Basis.looking_at(Vector3(-0.1, -0.05, 1.0))
	station.field_of_view = 78.0
	station.began.connect(func() -> void: Sounds.play(station, "white_room_sheets", Vector3.ZERO, -6.0))
	return station
