class_name LibWallsPassage
extends Prop
## Counts the player's visits between the walls and keeps the marks of them: a
## chalk tally that is always one ahead, and footprints the size of their own
## shoes, with a second pair beside them from the second visit on.

const VISITS := "walls_visits"
const PRINT := "res://art/grand_library/walls/print.webp"
const TALLY_AT := Vector3(-2.59, 1.5, -4.05) # On the brick beside the way to the lost books.
const PATH: Array[Vector3] = [Vector3(5, 0, 0.9), Vector3(6.4, 0, 0.62), Vector3(7.3, 0, 0.2), Vector3(7.35, 0, -2.6), Vector3(6.7, 0, -3.1), Vector3(2.0, 0, -3.2), Vector3(-1.4, 0, -3.1), Vector3(-2.7, 0, -2.45)]
const UP: Array[Vector3] = [Vector3(1.7, 4.4, -4.2), Vector3(0.6, 4.4, -3.0), Vector3(-1.9, 4.4, -3.02)]
const TEST_AT := Vector3(5.6, 0, -3.2) # Where one print is clear enough to stand in.
const STEP := 0.62
const AWAY := 6.0 ## Seconds outside before going in again is another visit.

var _was_inside := false
var _out := 100.0
var _tally: Node3D
var _drawn := -1
var _first: MultiMeshInstance3D
var _second: MultiMeshInstance3D


func _ready() -> void:
	_tally = pivot(TALLY_AT)
	_tally.rotation.y = PI / 2.0
	_tally.scale = Vector3(1.5, 1.5, 1)
	_first = _prints(-0.13, 0.0, 1)
	_second = _prints(0.16, 0.31, 2)
	_second.hide()
	handle("Set your foot in the print", Vector3(0.5, 0.1, 0.5), TEST_AT + Vector3(0, 0.04, 0), func(_player: Player) -> void:
		sound("lib_walls_grit", TEST_AT, -10.0)
		Captions.say(self, "It fits." if visits() < 2 else "It fits. So does the one beside it.", 2.6))
	var clock := Timer.new()
	clock.wait_time = 0.25
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)
	LibWallsKit.when_restored(self, _draw)
	_draw()


## True inside the hollow core, on either storey, `ground` being the lower floor's height.
static func is_between(at: Vector3, ground: float) -> bool:
	var up := at.y - ground
	return absf(at.x) < 7.93 and at.z > -5.0 and at.z < 1.22 and up > -0.5 and up < 8.0 and not (absf(at.x) < 2.0 and at.z > -1.6)


func visits() -> int:
	return int(LibWallsKit.memory(self).get(VISITS, 0))


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var library := Lanthorn.of(self)
	if player == null or library == null or not library.is_restored:
		return
	var inside := is_between(player.global_position, global_position.y)
	if inside and not _was_inside and _out >= AWAY:
		library.memory[VISITS] = visits() + 1
		Lanthorn.stamp(self, "passage")
		library.changed.emit()
	_out = 0.0 if inside else _out + 0.25
	_was_inside = inside
	if _drawn != visits() and not library.is_any_watched([to_global(TALLY_AT), to_global(TEST_AT)]):
		_draw()


func _draw() -> void:
	_drawn = visits()
	_second.visible = _drawn >= 2
	for old: Node in _tally.get_children():
		old.queue_free()
	var pieces: Array[Array] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 29
	for i: int in mini(_drawn + 1, 75):
		var group := i / 5
		var corner := Vector3((group % 5) * 0.2 - 0.42, -(group / 5) * 0.16, 0)
		var chalk := Ironwork.box(Vector3(0.007, 0.1 * dice.randf_range(0.9, 1.1), 0.0012), 0.0, "#e6e2d6 r1")
		if i % 5 == 4: # The fifth lies across the other four.
			pieces.append([Ironwork.box(Vector3(0.007, 0.15, 0.0012), 0.0, "#e6e2d6 r1"), Transform3D(Basis(Vector3.BACK, 1.05), corner + Vector3(0.045, 0, 0.001))])
		else:
			pieces.append([chalk, Transform3D(Basis(Vector3.BACK, dice.randf_range(-0.07, 0.07)), corner + Vector3((i % 5) * 0.03, dice.randf_range(-0.005, 0.005), 0))])
	var marks := part(Ironwork.join(pieces), Vector3.ZERO, _tally)
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Blocks.light_from_probes(marks)


## How many strokes there are on the wall now.
func strokes() -> int:
	return _drawn + 1


## Shoe prints along the way in, `beside` meters to the right of the middle.
func _prints(beside: float, late: float, number: int) -> MultiMeshInstance3D:
	var places: Array[Transform3D] = []
	for path: Array[Vector3] in [PATH, UP]:
		var gone := late
		var foot := 0
		for i: int in path.size() - 1:
			var way := path[i + 1] - path[i]
			var long := way.length()
			way /= long
			var right := way.cross(Vector3.UP)
			while gone < long:
				var at := path[i] + way * gone + right * (beside + (0.085 if foot % 2 else -0.085))
				var turn := Basis.looking_at(way.rotated(Vector3.UP, -0.09 if foot % 2 else 0.09), Vector3.UP) * Basis.from_scale(Vector3(-1.0 if foot % 2 else 1.0, 1, 1))
				if not (absf(at.x) < 2.05 and at.z > -1.65):
					places.append(Transform3D(turn, at + Vector3(0, 0.0405, 0)))
				gone += STEP
				foot += 1
			gone -= long
	var sole := PlaneMesh.new()
	sole.size = Vector2(0.112, 0.29)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PRINT) as Texture2D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 1.0
	sole.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = sole
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Prints%d" % number
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 9.0
	node.visibility_range_end_margin = 0.0
	add_child(node)
	return node
