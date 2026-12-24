class_name HotelPainting
extends Prop
## A real painting in a gilt frame, from data/hotel_paintings.json. The origin is
## its middle, on the wall. tools/assets/hotel_paintings.py fetches them.
##
## One hung crooked can be straightened, and is crooked again once nobody looks.

const FOLDER := "res://art/pictures/hotel/"
const LABELS := "res://data/hotel_paintings.json"
## The frame's outline from the picture outward, as (distance, depth) in meters.
const GILT: Array[Vector2] = [Vector2(0, 0.016), Vector2(0.006, 0.022), Vector2(0.016, 0.022), Vector2(0.024, 0.034), Vector2(0.044, 0.046),
	Vector2(0.058, 0.044), Vector2(0.066, 0.03), Vector2(0.078, 0.028), Vector2(0.08, 0)]
const WALNUT: Array[Vector2] = [Vector2(0, 0.016), Vector2(0.008, 0.02), Vector2(0.014, 0.034), Vector2(0.042, 0.03), Vector2(0.05, 0)]
const STRAIGHT_SECONDS := 0.5
const ACROSS := 0.45
const AWAY_SECONDS := 50.0

## A name in data/hotel_paintings.json. Empty is a frame with nothing in it.
@export var work := "oxbow"
## The longer side of the picture, in meters.
@export var long := 1.0
## Hung as if seen in a mirror.
@export var flip := false
## Degrees it hangs crooked.
@export var tilt := 0.0
@export var walnut := false

static var _labels: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}

var size := Vector2.ONE
var straight := true

var _hung: Node3D
var _look_from: PropStation


func _ready() -> void:
	if _labels.is_empty():
		_labels = JSON.parse_string(FileAccess.get_file_as_string(LABELS))
	var shape: float = _labels[work].shape if _labels.has(work) else 0.8
	size = Vector2(long, long / shape) if shape > 1.0 else Vector2(long * shape, long)
	_hung = pivot(Vector3.ZERO)
	var outline := WALNUT if walnut else GILT
	part(_frame(outline), Vector3.ZERO, _hung)
	if _labels.has(work):
		var canvas := QuadMesh.new()
		canvas.size = size
		canvas.material = _paint()
		part(canvas, Vector3(0, 0, 0.015), _hung)
	var plate := size.y / 2.0 + outline[-1].x + 0.05
	part(Blocks.box_mesh(Vector3(0.13, 0.035, 0.004), "hotel_brass"), Vector3(0, -plate, 0.002))
	var whole := size + Vector2.ONE * outline[-1].x * 2.0
	var away := maxf(size.y * 0.78, size.x * 0.46) + 0.12
	_look_from = station("Look at the painting", _label(), Vector3(whole.x, whole.y, 0.05), Vector3(0, 0, 0.025),
			Vector3(0, 0, away), Vector3.ZERO)
	# Paintings hang over chairs and booths, and are used from across them.
	_look_from.position.z += ACROSS
	for piece: Node in _look_from.get_children():
		(piece as Node3D).position.z -= ACROSS
	_look_from.used.connect(_straighten)
	if tilt != 0.0:
		straight = false
		_hung.rotation_degrees.z = tilt
		HotelBehindBack.whenever(self, AWAY_SECONDS, Vector3.ZERO, _slip)


func _label() -> String:
	if not _labels.has(work):
		return "An empty frame. The plate says \"The Guest, unfinished.\""
	var known: Dictionary = _labels[work]
	return "%s. %s, %s." % [known.title, known.artist, known.date]


func _straighten(_by: Player) -> void:
	fact("hotel_painting")
	if straight:
		return
	straight = true
	create_tween().tween_property(_hung, ^"rotation:z", 0.0, STRAIGHT_SECONDS).set_trans(Tween.TRANS_SINE)


func _slip() -> void:
	straight = false
	_hung.rotation_degrees.z = tilt


## Copies of a painting share its paint.
func _paint() -> StandardMaterial3D:
	var id := work + ("_flipped" if flip else "")
	if not _paints.has(id):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(FOLDER + work + ".jpg") as Texture2D
		paint.roughness = 0.6
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if flip:
			paint.uv1_scale.x = -1.0
			paint.uv1_offset.x = 1.0
		_paints[id] = paint
	return _paints[id]


## Four lengths of the outline, mitred at the corners.
func _frame(outline: Array[Vector2]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("hotel_walnut" if walnut else "hotel_gold"))
	var half := size / 2.0
	for side: int in 4:
		var turned := Basis(Vector3.BACK, side * PI / 2.0)
		var reach := half if side % 2 == 0 else Vector2(half.y, half.x)
		for i: int in outline.size() - 1:
			var near := outline[i]
			var far := outline[i + 1]
			var corners: Array[Vector3] = [
				Vector3(-reach.x - near.x, reach.y + near.x, near.y), Vector3(-reach.x - far.x, reach.y + far.x, far.y),
				Vector3(reach.x + far.x, reach.y + far.x, far.y), Vector3(reach.x + near.x, reach.y + near.x, near.y)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
			for at: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(turned * normal)
				tool.set_uv(Vector2(corners[at].x, near.x + near.y))
				tool.add_vertex(turned * corners[at])
	return tool.commit()
