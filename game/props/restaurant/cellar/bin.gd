class_name RestCellarBin
extends Prop
## A bin of bottles lying on their sides, ends out. Each square hole holds a heap. One may be
## taken out to read. A bin that `counts` has one more in it whenever somebody counts.

@export var columns := 4
@export var rows := 5
@export var hole := Vector2(0.44, 0.38)
@export var seed_number := 1
@export var counts := false

const WIDE := 0.082 ## Between the middles of two bottles.
const FRONT := 0.17
const FIRST := 47

var count := FIRST

var _ends: MultiMeshInstance3D
var _slate: Label3D
var _capacity := 0

static var _end: ArrayMesh


func _ready() -> void:
	var spots: Array[Vector3] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number * 131
	for column: int in columns:
		for row: int in rows:
			var full := 4 if counts else dice.randi_range(1, 4)
			spots.append_array(_heap(Vector2((column - (columns - 1) / 2.0) * hole.x, 0.1 + row * (hole.y + 0.02)), full, dice))
	_capacity = spots.size()
	_ends = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _bottle_end()
	many.instance_count = spots.size()
	for i: int in spots.size():
		many.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, dice.randf() * TAU), spots[i]))
		var dust := dice.randf_range(0.15, 0.85)
		many.set_instance_color(i, Color("1d3320").lerp(Color("7a7058"), dust * dust))
	_ends.multimesh = many
	_ends.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_ends.visibility_range_end = 26.0
	add_child(_ends)
	var tall := rows * (hole.y + 0.02)
	if counts:
		remember()
		_slate = words("", 0.075, Vector3(0, tall + 0.29, 0.02), Color("e9e6da"), "hand")
		handle("Count the bottles", Vector3(columns * hole.x, tall * 0.85, 0.3), Vector3(0, tall * 0.55, 0.05), func(_player: Player) -> void: add_up())
		_show()
	else:
		handle("Take a bottle", Vector3(columns * hole.x, 1.3, 0.3), Vector3(0, 1.1, 0.05), _give)


## The places of bottles heaped in a square hole, filled to `high` layers.
func _heap(corner: Vector2, high: int, dice: RandomNumberGenerator) -> Array[Vector3]:
	var made: Array[Vector3] = []
	var across := floori((hole.x - 0.03) / WIDE)
	for layer: int in high:
		var here := across - layer % 2
		for i: int in here:
			if layer == high - 1 and dice.randf() < 0.3 and not counts:
				continue
			made.append(Vector3(corner.x + (i - (here - 1) / 2.0) * WIDE, corner.y + WIDE / 2.0 + layer * WIDE * 0.87, FRONT - dice.randf() * 0.025))
	return made


## The foot of a bottle, seen end on, with its hollow.
static func _bottle_end() -> ArrayMesh:
	if _end == null:
		var glass := StandardMaterial3D.new()
		glass.vertex_color_use_as_albedo = true
		glass.vertex_color_is_srgb = true
		glass.roughness = 0.45
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		var rings: Array[Vector2] = [Vector2(0.039, -0.06), Vector2(0.039, -0.004), Vector2(0.034, 0.0), Vector2(0.0, -0.016)]
		for i: int in 9:
			var a := i * TAU / 9.0
			var b := (i + 1) * TAU / 9.0
			for ring: int in 3:
				var inner := rings[ring + 1]
				var outer := rings[ring]
				var corners: Array[Vector3] = [Vector3(cos(a) * outer.x, sin(a) * outer.x, outer.y), Vector3(cos(b) * outer.x, sin(b) * outer.x, outer.y), Vector3(cos(b) * inner.x, sin(b) * inner.x, inner.y), Vector3(cos(a) * inner.x, sin(a) * inner.x, inner.y)]
				for corner: int in ([0, 2, 1] if ring == 2 else [0, 2, 1, 0, 3, 2]):
					tool.add_vertex(corners[corner])
		tool.generate_normals()
		tool.set_material(glass)
		_end = tool.commit()
	return _end


func _give(player: Player) -> void:
	var which := absi(hash([seed_number, randi()]))
	var held := RestCellarThings.family_bottle(which)
	sound("hotel_clink", Vector3(0, 1.1, 0.2), -10.0, 0.75)
	Hands.of(player).take(held)
	Captions.say(self, "Dust, and a label. Somebody has written a name on it.")


## Counts them. There is one more than there was.
func add_up() -> void:
	count += 1
	sound("hotel_clink", Vector3(0, 1.0, 0.2), -14.0, 0.8)
	sound("office80_chalk", Vector3(0, 2.0, 0.1), -10.0)
	var line := "%d." % count
	if count == FIRST + 1:
		line = "%d. The slate said %d." % [count, count - 1]
	elif count == FIRST + 2:
		line = "%d. You were careful." % count
	elif count == FIRST + 5:
		line = "%d. The newest one is warm." % count
	elif count == _capacity:
		line = "%d. The bin is full. It holds %d." % [count, count - 1]
	elif count > _capacity:
		line = "%d. There is no room for the last one. It is there." % count
	Captions.say(self, line)
	_show()


func _show() -> void:
	if counts:
		_ends.multimesh.visible_instance_count = mini(count, _capacity)
		_slate.text = str(count)


func capture() -> Variant:
	return count


func restore(state: Variant) -> void:
	count = int(state)
	_show()
