extends Prop
## A two-meter amethyst geode, cut open. The crystals are drawn as one batch.

const TALL := 1.0 # Half its height.
const WIDE := 0.62
const DEEP := 0.5
const COUNT := 1300

var _lamp: OmniLight3D


func _ready() -> void:
	var middle := Vector3(0, 0.42 + TALL, -0.05)
	_grow_shell(middle)
	_grow_points(middle)
	_lamp = lamp(middle + Vector3(0, 0.35, 0.28), Color("d9b8ff"), 1.5, 2.2)
	lamp(middle + Vector3(0, 0.75, 1.1), Color("fff0dc"), 0.7, 2.6)
	var inside := station("Look inside", "[Esc]  Step back", Vector3(1.1, 1.7, 0.5), middle + Vector3(0, -0.1, 0.12),
			middle + Vector3(0.05, 0.15, 0.5), middle + Vector3(-0.1, -0.12, -0.45))
	inside.field_of_view = 62.0
	set_process(false)
	inside.began.connect(func() -> void: set_process(true))
	inside.finished.connect(func() -> void:
		set_process(false)
		_lamp.position = middle + Vector3(0, 0.35, 0.28))


## Looking inside, the light drifts so that the points glitter.
func _process(_delta: float) -> void:
	var clock := Time.get_ticks_msec() / 1000.0
	_lamp.position = Vector3(0.22 * sin(clock * 0.6), 1.62 + 0.28 * sin(clock * 0.43), 0.2)


## How far the hollow reaches at a direction, as a share of the outside.
func _hollow(way: Vector3) -> Vector3:
	return Vector3(way.x * WIDE * 0.8, way.y * TALL * 0.86, way.z * DEEP * 0.82)


func _grow_shell(middle: Vector3) -> void:
	var bump := FastNoiseLite.new()
	bump.seed = 11
	bump.frequency = 1.4
	var skin := SurfaceTool.new()
	var rim := SurfaceTool.new()
	var lining := SurfaceTool.new()
	for tool: SurfaceTool in [skin, rim, lining]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 14
	var columns := 40
	var outer := func(row: int, column: int) -> Vector3:
		var tip := PI / 2.0 * row / rows # 0 at the cut edge, a quarter turn at the back.
		var angle := TAU * (column % columns) / columns
		var way := Vector3(cos(angle) * cos(tip), sin(angle) * cos(tip), -sin(tip))
		var far := 1.0 + bump.get_noise_3dv(way * 1.2) * 0.16 + bump.get_noise_3dv(way * 4.0) * 0.07
		return middle + Vector3(way.x * WIDE, way.y * TALL, way.z * DEEP) * far
	var inner := func(row: int, column: int) -> Vector3:
		var tip := PI / 2.0 * row / rows
		var angle := TAU * (column % columns) / columns
		return middle + _hollow(Vector3(cos(angle) * cos(tip), sin(angle) * cos(tip), -sin(tip)))
	for column: int in columns:
		for row: int in rows:
			_quad(skin, outer.call(row, column), outer.call(row, column + 1), outer.call(row + 1, column + 1), outer.call(row + 1, column))
			_quad(lining, inner.call(row, column + 1), inner.call(row, column), inner.call(row + 1, column), inner.call(row + 1, column + 1))
		_quad(rim, inner.call(0, column), inner.call(0, column + 1), outer.call(0, column + 1), outer.call(0, column))
	for tool: SurfaceTool in [skin, rim, lining]:
		tool.generate_normals()
	skin.set_material(MuseumCrystals.material("rock", {"tone": "#3b3833", "fleck": "#57524a", "grain": 14.0}))
	rim.set_material(MuseumCrystals.material("banded", {"dark": "#2c2438", "middle": "#8d879c", "light": "#e4dde8", "bands": 55.0, "eyes": 1.1, "gloss": 0.12}))
	lining.set_material(Blocks.material("#2b1742 r0.4"))
	for tool: SurfaceTool in [skin, rim, lining]:
		part(tool.commit(), Vector3.ZERO)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tool.set_smooth_group(0)
	for point: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(point)


func _grow_points(middle: Vector3) -> void:
	var shaper := MuseumCrystals.new(5)
	shaper.spire(Transform3D.IDENTITY, 1.0, 2.6, 6, 1.7, 0.95)
	var look := MuseumCrystals.material("crystal", {"deep": "#16033a", "pale": "#8f4fe0", "glow": 0.2, "cloudy": 0.12, "grain": 38.0})
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shaper.mesh(look)
	batch.instance_count = COUNT
	var dice := shaper.dice
	for i: int in COUNT:
		# Spread evenly over the hollow by the golden angle.
		var back := (i + 0.5) / COUNT
		var flat := sqrt(1.0 - back * back)
		var angle := i * 2.39996
		var way := Vector3(cos(angle) * flat, sin(angle) * flat, -back)
		var root := middle + _hollow(way) * 1.02
		var inward := (-Vector3(way.x / WIDE, way.y / TALL, way.z / DEEP).normalized()
				+ Vector3(dice.randf_range(-1, 1), dice.randf_range(-1, 1), dice.randf_range(-1, 1)) * 0.28)
		var size := dice.randf_range(0.02, 0.04) * (1.35 if dice.randf() < 0.12 else 1.0)
		var pose := MuseumCrystals.aim(root, inward, dice.randf() * TAU)
		batch.set_instance_transform(i, Transform3D(pose.basis.scaled_local(Vector3(size, size * dice.randf_range(0.8, 1.25), size)), pose.origin))
	var points := MultiMeshInstance3D.new()
	points.multimesh = batch
	points.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	points.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(points)
