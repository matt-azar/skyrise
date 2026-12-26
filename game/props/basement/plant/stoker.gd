class_name PlantStoker
extends Prop
## The coal feed: a trough along the fronts of all five boilers with a long screw in
## it. What the coal bucket tips into the hopper next door comes through the wall
## here, and a fifth of it drops into each boiler as it passes.

const LONG := 31.9
const SPEED := 2.7 # Meters a second.
const SPAN := 7.0 # Meters of trough a full bucket takes.
const PITCH := 0.55
const FIRST := 4.4 # From the wall to the first boiler.
const APART := 6.7
const BED := 0.45 # Height of the coal.
const STEAM := 0.05 # What a ton does to the pressure.
const LUMPS := 220
const FULL := 2.0 # Tons.

## Tons in the hopper, and on their way along the trough.
var waiting := 0.0
var moving := 0.0
var fed := 0

var _head := 0.0
var _screw: Node3D
var _lumps: MultiMesh
var _spots: Array[Transform3D] = []
var _noise: AudioStreamPlayer3D
var _works: PlantWorks
var _turning := 0.0


static func of(node: Node) -> PlantStoker:
	return FloorManager.containing(node).floor_root.get_node_or_null(^"Generated/Props/CoalFeed") as PlantStoker


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	_build_trough()
	_screw = pivot(Vector3(0, BED, 0.1))
	part(_flight(), Vector3.ZERO, _screw)
	var shaft := cylinder(0.035, LONG, Vector3(0, 0, LONG / 2.0), PlantKit.STEEL, _screw)
	shaft.rotation.x = PI / 2.0
	var lump := BowlingAssembly.new()
	lump.ball(Vector3(0.11, 0.08, 0.1), Vector3.ZERO, "#1b1b1e r0.3", Vector3(20, 40, 0), 6)
	_lumps = MultiMesh.new()
	_lumps.transform_format = MultiMesh.TRANSFORM_3D
	_lumps.mesh = lump.build()
	_lumps.instance_count = LUMPS
	_lumps.visible_instance_count = 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i: int in LUMPS:
		var across := dice.randf_range(-0.19, 0.19)
		var turned := Basis.from_euler(Vector3(dice.randf() * 6.0, dice.randf() * 6.0, 0)).scaled(Vector3.ONE * dice.randf_range(0.7, 1.5))
		_spots.append(Transform3D(turned, Vector3(across, BED + 0.06 - absf(across) * 0.3 + dice.randf_range(-0.05, 0.05), -SPAN * i / LUMPS)))
	var heap := MultiMeshInstance3D.new()
	heap.multimesh = _lumps
	heap.custom_aabb = AABB(Vector3(-0.4, 0, -1), Vector3(0.8, 1.2, LONG + 2.0))
	heap.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(heap)
	_noise = loop("loop_plant_screw", Vector3(0, BED, 0), -5.0, 30.0)
	set_process(false)


func capture() -> Variant:
	return {"waiting": waiting + moving * (5 - fed) / 5.0}


func restore(state: Variant) -> void:
	waiting = float(state.get("waiting", 0.0))
	set_process(waiting > 0.0)


## Coal arrives in the hopper.
func add(tons: float) -> void:
	waiting += tons
	set_process(true)


func _build_trough() -> void:
	var made := BowlingAssembly.new()
	var iron := "#3a4142 r0.5 m0.35"
	var u := PackedVector2Array([Vector2(-0.27, 0.66), Vector2(-0.27, 0.34), Vector2(-0.16, 0.22), Vector2(0.16, 0.22), Vector2(0.27, 0.34), Vector2(0.27, 0.66), Vector2(0.24, 0.66), Vector2(0.24, 0.35), Vector2(0.15, 0.25), Vector2(-0.15, 0.25), Vector2(-0.24, 0.35), Vector2(-0.24, 0.66)])
	made.prism(u, LONG, Vector3(0, 0, LONG / 2.0), PlantKit.GREEN)
	for x: float in [-0.275, 0.275]: # A rolled edge.
		made.box(Vector3(0.05, 0.03, LONG), Vector3(x, 0.665, LONG / 2.0), iron)
	made.box(Vector3(0.8, 0.72, 0.05), Vector3(0, 0.45, 0.03), iron) # Where it comes through the wall.
	for x: float in [-0.35, 0.35]:
		for y: float in [0.16, 0.45, 0.74]:
			made.cylinder(0.018, 0.03, Vector3(x, y, 0.06), PlantKit.STEEL, Vector3(90, 0, 0), 6)
	made.box(Vector3(0.56, 0.46, 0.05), Vector3(0, 0.44, LONG + 0.02), iron)
	for i: int in 10: # Brackets from the edge of the walk, and straps under the trough.
		var z := 1.6 + i * 3.2
		made.box(Vector3(0.58, 0.05, 0.06), Vector3(0.6, 0.2, z), iron)
		made.box(Vector3(0.05, 0.3, 0.06), Vector3(0.87, 0.07, z), iron)
		made.box(Vector3(0.62, 0.05, 0.08), Vector3(0, 0.205, z), iron)
		made.box(Vector3(0.52, 0.025, 0.04), Vector3(0, 0.655, z), iron)
	for i: int in 5: # A spout into each boiler.
		var z := FIRST + APART * i
		made.tube([Vector3(-0.2, 0.42, z), Vector3(-0.6, 0.4, z), Vector3(-1.0, 0.33, z)], 0.115, iron, 14)
		made.cylinder(0.16, 0.05, Vector3(-0.31, 0.415, z), PlantKit.BRASS, Vector3(0, 0, 90), 18)
		made.cylinder(0.17, 0.06, Vector3(-0.95, 0.34, z), PlantKit.BRASS, Vector3(0, 0, 90), 18)
	# The motor at the far end.
	made.cylinder(0.12, 0.16, Vector3(0, BED, LONG + 0.12), PlantKit.BLACK, Vector3(90, 0, 0), 20)
	made.rounded(Vector3(0.42, 0.44, 0.34), 0.05, Vector3(0, BED, LONG + 0.36), PlantKit.GREEN)
	made.cylinder(0.19, 0.46, Vector3(0, BED + 0.02, LONG + 0.76), "#2f3a36 r0.4", Vector3(90, 0, 0), 22)
	for i: int in 5:
		made.cylinder(0.2, 0.02, Vector3(0, BED + 0.02, LONG + 0.6 + i * 0.08), PlantKit.GREEN, Vector3(90, 0, 0), 22)
	made.box(Vector3(0.9, 0.06, 0.8), Vector3(0.42, 0.2, LONG + 0.62), iron)
	made.box(Vector3(0.05, 0.3, 0.8), Vector3(0.87, 0.07, LONG + 0.62), iron)
	part(made.build(), Vector3.ZERO)


## The screw's blade, winding along +Z.
func _flight() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := Blocks.material("#8c9290 r0.35 m0.7").duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	var steps := int(LONG / PITCH * 14.0)
	for i: int in steps:
		var around: Array[Vector3] = []
		for k: int in 2:
			var a := TAU * (i + k) / 14.0
			var z := LONG * (i + k) / steps
			around.append(Vector3(cos(a) * 0.03, sin(a) * 0.03, z))
			around.append(Vector3(cos(a) * 0.2, sin(a) * 0.2, z))
		for corner: int in [0, 1, 2, 2, 1, 3]:
			tool.add_vertex(around[corner])
	tool.generate_normals()
	return tool.commit()


func _process(delta: float) -> void:
	if moving <= 0.0:
		if waiting <= 0.0:
			_stop(delta)
			return
		moving = minf(waiting, FULL)
		waiting -= moving
		_head = 0.0
		fed = 0
	_turning = move_toward(_turning, 1.0 if _works.basement.power() else 0.0, delta * 1.2)
	_turn(delta)
	_head += SPEED * _turning * delta
	while fed < 5 and _head > FIRST + APART * fed + 0.3:
		_drop(fed)
		fed += 1
	var span := SPAN * moving / FULL
	var shown := 0
	for i: int in LUMPS:
		var where := _spots[i]
		where.origin.z += _head
		# What has passed a spout is thinner by a fifth.
		var passed := clampi(floori((where.origin.z - FIRST) / APART) + 1, 0, 5)
		if where.origin.z < 0.1 or _head - where.origin.z > span or i % 5 < passed:
			continue
		_lumps.set_instance_transform(shown, where)
		shown += 1
	_lumps.visible_instance_count = shown
	if fed == 5 and shown == 0:
		moving = 0.0


func _drop(i: int) -> void:
	var boiler := FloorManager.containing(self).floor_root.get_node_or_null(NodePath("Generated/Props/Boiler%d" % (i + 1))) as PlantBoiler
	if boiler != null:
		boiler.stoke(moving / 5.0)
	_works.pressure = minf(_works.pressure + STEAM * moving / 5.0, 0.98)
	sound("plant_throw", Vector3(-0.6, 0.4, FIRST + APART * i), 0.0, randf_range(0.85, 0.95))


func _stop(delta: float) -> void:
	_turning = move_toward(_turning, 0.0, delta * 0.8)
	_turn(delta)
	if _turning == 0.0:
		_noise.stop()
		set_process(false)


func _turn(delta: float) -> void:
	_screw.rotation.z = fmod(_screw.rotation.z - TAU * SPEED / PITCH * 0.3 * _turning * delta, TAU)
	if _turning > 0.0 and not _noise.playing:
		_noise.play(randf() * 3.0)
	_noise.pitch_scale = maxf(0.05, 0.4 + 0.6 * _turning)
	_noise.volume_db = lerpf(-30.0, -5.0, _turning)
	# Heard from the nearest part of the trough.
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null:
		_noise.position.z = clampf(to_local(player.global_position).z, 0.0, LONG)
