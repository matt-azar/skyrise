class_name GymRingProp
extends Prop
## Base for the things in the boxing room and the studio. They stand still, and
## cost nothing, until the player comes near.

const S := "gym_ring_"
const LOOK_EVERY := 0.35

var _wake_at := 0.0


## Runs `_process` only while the player is within `reach` meters or `is_busy()`.
func wake_within(reach: float) -> void:
	_wake_at = reach
	set_process(false)
	var timer := Timer.new()
	timer.wait_time = LOOK_EVERY
	timer.autostart = true
	timer.timeout.connect(_look_around)
	add_child(timer)


## Still moving, though nobody is near.
func is_busy() -> bool:
	return false


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## Meters along the floor to the player, or INF on another level.
func how_far() -> float:
	var who := player()
	if who == null:
		return INF
	var away := who.global_position - global_position
	return INF if absf(away.y) > 2.5 else Vector2(away.x, away.z).length()


func tell(text: String, seconds := 0.0) -> void:
	Captions.say(self, text, seconds)


## Joins parts, each [mesh, place], into one mesh with a surface for each material.
func joined(parts: Array[Array]) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for each: Array in parts:
		var mesh := each[0] as Mesh
		var place: Transform3D = each[1] if each[1] is Transform3D else Transform3D(Basis.IDENTITY, each[1])
		for i: int in mesh.get_surface_count():
			var paint := mesh.surface_get_material(i)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
				tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[paint].set_material(paint)
			var loose := SurfaceTool.new() # Meshes with and without an index do not mix.
			loose.create_from(mesh, i)
			loose.deindex()
			tools[paint].append_from(Shapes.loose(loose.commit()), 0, place)
	var made := ArrayMesh.new()
	for paint: Material in tools:
		tools[paint].commit(made)
	return made


func _look_around() -> void:
	var awake := how_far() < _wake_at or is_busy()
	if awake != is_processing():
		set_process(awake)
