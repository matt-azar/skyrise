class_name Office80PaperBall
extends Node3D
## A crumpled sheet. Hold F to put more into the throw, and let go.

const ID := &"office80_paper_ball"
const RADIUS := 0.036
const CHARGE := 1.15
## A light thing: at about 9 meters a second the air holds it back completely.
const AIR := 0.12

var _held: Held
var _by: Player
var _power := 0.0
var _dots: MultiMeshInstance3D


static func make() -> Held:
	var held := Held.new(ID, "Paper ball", Vector3.ONE * RADIUS * 1.8)
	held.verb = "Hold to throw"
	held.mass = 0.05
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.2, -0.42))
	var ball := Office80PaperBall.new()
	ball._held = held
	held.add_child(ball)
	held.on_use = ball.wind_up
	return held


static func mesh() -> ArrayMesh:
	var round_ball := SphereMesh.new()
	round_ball.radius = RADIUS
	round_ball.height = RADIUS * 2.0
	round_ball.radial_segments = 18
	round_ball.rings = 10
	var dents := FastNoiseLite.new()
	dents.seed = randi()
	dents.frequency = 27.0
	var arrays := round_ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1) # Every crease stays sharp.
	tool.set_material(Blocks.material("#ece6d4 r0.95"))
	for index: int in order:
		var point := points[index]
		tool.add_vertex(point * (0.94 + 0.55 * dents.get_noise_3dv(point)))
	tool.generate_normals()
	return tool.commit()


## Turns whatever paper the player holds into a ball, or gives them a new one.
static func crumple(player: Player) -> void:
	var hands := Hands.of(player)
	if not OfficePaper.sheet_of(hands.item).is_empty():
		hands.discard()
	Sounds.play(player.camera, "office80_crumple", Vector3(0.1, -0.2, -0.4), -5.0, randf_range(0.92, 1.1))
	hands.take(make())


func _ready() -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	node.position.y = RADIUS * 0.9
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	set_process(false)


func wind_up(by: Player) -> void:
	_by = by
	_power = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if not is_instance_valid(_by) or Hands.of(_by).item != _held or _by.station != null:
		_drop_dots()
		set_process(false)
		return
	if Input.is_action_pressed(Hands.USE):
		_power = minf(_power + delta / CHARGE, 1.0)
		position = Vector3(0.02, 0.05, 0.14) * smoothstep(0.0, 1.0, _power)
		_show_arc()
		return
	set_process(false)
	_drop_dots()
	throw_it(_by, _power)


static func pace(look: Basis, power: float) -> Vector3:
	var ahead := -look.z
	return ahead * lerpf(1.6, 7.6, power) + Vector3.UP * lerpf(1.0, 2.7, power)


static func fall(speed: Vector3, delta: float) -> Vector3:
	return speed + (Vector3.DOWN * 9.81 - speed * speed.length() * AIR) * delta


func throw_it(by: Player, power: float) -> void:
	var hands := Hands.of(by)
	var from := by.camera.global_transform * Vector3(0.12, -0.12, -0.3)
	var speed := pace(by.camera.global_basis, power)
	hands.discard()
	Sounds.play(by.camera, "office80_club_swing", Vector3(0, 0, -0.3), -20.0, 1.5)
	var flying := Office80Throw.new(from, speed, by)
	var floors := FloorManager.containing(by.get_tree().get_first_node_in_group(Office80Throw.BINS)) if by.get_tree().has_group(Office80Throw.BINS) else null
	(floors.floor_root as Node if floors != null else by.get_parent()).add_child(flying)


## Dots along the first part of the way it would go.
func _show_arc() -> void:
	if _dots == null:
		_dots = MultiMeshInstance3D.new()
		_dots.multimesh = MultiMesh.new()
		_dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_dots.multimesh.mesh = Shapes.sphere(Vector3.ONE * 0.017, Blocks.material("#fff4d8 r1 g0.6 a0.55"), 8)
		_dots.multimesh.instance_count = 12
		_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dots.top_level = true
		add_child(_dots)
	_dots.global_transform = Transform3D.IDENTITY
	var at := _by.camera.global_transform * Vector3(0.12, -0.12, -0.3)
	var speed := pace(_by.camera.global_basis, _power)
	for i: int in 12:
		for step: int in 5:
			speed = fall(speed, 0.01)
			at += speed * 0.01
		_dots.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.0 - i * 0.06)), at))


func _drop_dots() -> void:
	position = Vector3.ZERO
	if _dots != null:
		_dots.queue_free()
		_dots = null
