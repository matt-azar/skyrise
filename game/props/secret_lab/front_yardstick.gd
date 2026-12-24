extends Prop
## The yard of record on two brass brackets. Taken down, it measures how far away
## anything is.

const LONG := 0.9144
const REACH := 40.0

var _stick: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	_stick = part(_make_stick(), Vector3(0, 0, 0.05))
	_handle = handle("Take down the yardstick", Vector3(1.0, 0.16, 0.1), Vector3(0, 0, 0.05), _on_used)


func _process(_delta: float) -> void: # Cheap, and only while somebody carries it.
	if _stick.visible:
		set_process(false)
		return
	_handle.prompt = "Put the yardstick back" if Hands.has(self, "yardstick") else "Look for the yard"


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if _stick.visible:
		var held := Held.new(&"yardstick", "The yard of record", Vector3(LONG, 0.01, 0.036))
		held.verb = "Measure"
		held.pose = Transform3D(Basis.from_euler(Vector3(0.0, 1.25, 0.0)) * Basis.from_euler(Vector3(-0.5, 0, 0.1)), Vector3(0.34, -0.25, -0.62))
		var mesh := MeshInstance3D.new()
		mesh.mesh = _stick.mesh
		held.add_child(mesh)
		held.on_use = _measure
		_stick.hide()
		sound("lab_front_tick", Vector3.ZERO, -8.0, 0.8)
		hands.take(held)
		set_process(true)
	elif Hands.has(self, "yardstick"):
		hands.discard()
		_stick.show()
		_handle.prompt = "Take down the yardstick"
		sound("lab_front_tick", Vector3.ZERO, -8.0)
	else:
		Captions.say(self, "It is out. Wherever it is, it is one yard long.")


func _measure(player: Player) -> void:
	var camera := player.camera
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * REACH, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	Sounds.play(player, "lab_front_tick", Vector3(0, 1.3, 0), -10.0)
	Captions.say(player, "That is %s away." % in_feet(from.distance_to(hit.position)) if not hit.is_empty() else "That is too far away for one yard.")


## "7 ft 4 in"
static func in_feet(meters: float) -> String:
	var inches := roundi(meters / 0.0254)
	return "%d ft %d in" % [inches / 12, inches % 12] if inches >= 12 else "%d in" % inches


static func _make_stick() -> ArrayMesh:
	var face := LabFrontKit.picture("yardstick")
	var mesh := LabFrontKit.join([[Blocks.box_mesh(Vector3(LONG, 0.034, 0.007), "#cdab6c r0.5"), Transform3D.IDENTITY],
		[Blocks.box_mesh(Vector3(0.012, 0.035, 0.008), "brass"), LabFrontKit.at(LONG / 2.0 - 0.005, 0, 0)], [Blocks.box_mesh(Vector3(0.012, 0.035, 0.008), "brass"), LabFrontKit.at(-LONG / 2.0 + 0.005, 0, 0)]])
	var arrays := Shapes.arrays_of(face)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i].z = 0.0042
	arrays[Mesh.ARRAY_VERTEX] = points
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, Blocks.material("lab_front_sheet"))
	return mesh
