class_name HauntedPicture
extends Prop
## A framed picture from data/haunted_pictures.json. The origin is its middle, on
## the wall. tools/assets/haunted_pictures.py fetches them from museums, and
## haunted_prints.py draws the house's own.
##
## One hung crooked can be straightened, and is crooked again once nobody looks.

const FOLDER := "res://art/pictures/haunted/"
const LABELS := "res://data/haunted_pictures.json"
const SHADER := "res://game/props/haunted/picture.gdshader"
## Outlines from the picture outward, as (distance, depth) in meters, and their material.
const FRAMES: Dictionary[String, Array] = {
	"black": [Vector2(0, 0.012), Vector2(0.007, 0.014), Vector2(0.008, 0.02), Vector2(0.028, 0.026), Vector2(0.04, 0.024), Vector2(0.046, 0.016), Vector2(0.048, 0)],
	"gilt": [Vector2(0, 0.014), Vector2(0.006, 0.02), Vector2(0.018, 0.02), Vector2(0.026, 0.034), Vector2(0.046, 0.046), Vector2(0.062, 0.044),
		Vector2(0.07, 0.03), Vector2(0.084, 0.028), Vector2(0.086, 0)],
	"walnut": [Vector2(0, 0.014), Vector2(0.008, 0.018), Vector2(0.016, 0.034), Vector2(0.046, 0.03), Vector2(0.056, 0.012), Vector2(0.057, 0)],
	"oval": [Vector2(0, 0.012), Vector2(0.006, 0.018), Vector2(0.012, 0.016), Vector2(0.018, 0.026), Vector2(0.034, 0.028), Vector2(0.044, 0.018), Vector2(0.046, 0)],
}
const MATERIALS: Dictionary[String, String] = {"black": "#15110f r0.35", "gilt": "hotel_gold", "walnut": "hotel_walnut", "oval": "#15110f r0.3"}
const SLIP := "hotel_gold" ## The thin gold line inside a black frame.
const OVAL_SIDES := 40
const STRAIGHT_SECONDS := 0.5
const ACROSS := 0.45
const AWAY_SECONDS := 50.0
const SEES := 7.0 ## How near the player has to be for the eyes to move.

## A name in data/haunted_pictures.json.
@export var work := "print_notice"
## The longer side of the picture, in meters.
@export var long := 0.8
@export_enum("black", "gilt", "walnut", "oval") var frame := "black"
## Degrees it hangs crooked.
@export var tilt := 0.0
## Its eyes follow the player. Only for works with "eyes" in the data.
@export var follows := false

static var _labels: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}

var size := Vector2.ONE
var straight := true
var gaze := Vector2.ZERO

var _hung: Node3D
var _look_from: PropStation
var _watching: ShaderMaterial


func _ready() -> void:
	if _labels.is_empty():
		_labels = Building.read_json(LABELS)
	var known: Dictionary = _labels[work]
	var shape: float = known.shape
	size = Vector2(long, long / shape) if shape > 1.0 else Vector2(long * shape, long)
	_hung = pivot(Vector3.ZERO)
	var outline: Array[Vector2] = []
	outline.assign(FRAMES[frame])
	var rim := _oval_rim() if frame == "oval" else _square_rim()
	part(_sweep(rim, outline, MATERIALS[frame]), Vector3.ZERO, _hung)
	if frame in ["black", "oval"]:
		part(_sweep(rim, [Vector2(-0.004, 0.012), Vector2(0.0, 0.0155), Vector2(0.006, 0.0145)], SLIP), Vector3.ZERO, _hung)
	part(_canvas(rim), Vector3(0, 0, 0.011), _hung).material_override = _watchful(known) if follows and known.has("eyes") else _paint()
	set_process(_watching != null)
	var whole := size + Vector2.ONE * outline[-1].x * 2.0
	var away := maxf(size.y * 0.78, size.x * 0.46) + 0.12
	_look_from = station("Look at the picture", "%s. %s, %s." % [known.title, known.artist, known.date], Vector3(whole.x, whole.y, 0.05),
			Vector3(0, 0, 0.025), Vector3(0, 0, away), Vector3.ZERO)
	# Pictures hang over furniture, and are used from across it.
	_look_from.position.z += ACROSS
	for piece: Node in _look_from.get_children():
		(piece as Node3D).position.z -= ACROSS
	_look_from.used.connect(_straighten)
	if tilt != 0.0:
		straight = false
		_hung.rotation_degrees.z = tilt
		HauntedHouse.behind_back(self, AWAY_SECONDS, Vector3.ZERO, _slip)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(global_position) > SEES:
		return
	var away := _hung.to_local(player.camera.global_position)
	var wanted := Vector2(clampf(away.x / maxf(away.z, 0.3) * 0.9, -1, 1), clampf(-away.y / maxf(away.z, 0.3), -1, 1))
	gaze = gaze.lerp(wanted, 1.0 - exp(-1.8 * delta)) # A little late, always.
	_watching.set_shader_parameter(&"gaze", gaze)


func _straighten(_by: Player) -> void:
	fact("haunted_picture")
	if straight:
		return
	straight = true
	create_tween().tween_property(_hung, ^"rotation:z", 0.0, STRAIGHT_SECONDS).set_trans(Tween.TRANS_SINE)


func _slip() -> void:
	straight = false
	_hung.rotation_degrees.z = tilt


## Copies of a picture share its paint.
func _paint() -> StandardMaterial3D:
	if not _paints.has(work):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(FOLDER + work + ".jpg") as Texture2D
		paint.roughness = 0.6
		paint.metallic_specular = 0.3
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paints[work] = paint
	return _paints[work]


func _watchful(known: Dictionary) -> ShaderMaterial:
	_watching = ShaderMaterial.new()
	_watching.shader = load(SHADER) as Shader
	_watching.set_shader_parameter(&"canvas", load(FOLDER + work + ".jpg"))
	_watching.set_shader_parameter(&"eyes", Vector4(known.eyes[0][0], known.eyes[0][1], known.eyes[1][0], known.eyes[1][1]))
	_watching.set_shader_parameter(&"shape", known.shape)
	return _watching


## The picture's edge, counterclockwise. Each point has its way outward beside it.
func _square_rim() -> Array[Vector2]:
	var half := size / 2.0
	var rim: Array[Vector2] = []
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		rim.append_array([half * corner, corner])
	return rim


func _oval_rim() -> Array[Vector2]:
	var rim: Array[Vector2] = []
	for i: int in OVAL_SIDES:
		var way := Vector2.from_angle(TAU * i / OVAL_SIDES)
		rim.append_array([way * size / 2.0, (way / size).normalized()])
	return rim


func _canvas(rim: Array[Vector2]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	var count := rim.size() / 2
	for i: int in range(1, count - 1):
		for corner: int in [0, i + 1, i]:
			var at := rim[corner * 2]
			tool.set_uv(Vector2(0.5 + at.x / size.x, 0.5 - at.y / size.y))
			tool.add_vertex(Vector3(at.x, at.y, 0))
	return tool.commit()


## Takes an outline around the rim. Square corners are mitred and round ones smooth.
func _sweep(rim: Array[Vector2], outline: Array[Vector2], material: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	var count := rim.size() / 2
	var smooth := count > 4
	for i: int in count:
		var next := (i + 1) % count
		for j: int in outline.size() - 1:
			var slope := (outline[j + 1] - outline[j]).orthogonal() * -1.0 # Outward and up from the outline.
			slope = slope.normalized() if slope.y > 0.0 or outline[j + 1].y < outline[j].y else -slope.normalized()
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for step: Array in [[i, j], [next, j], [next, j + 1], [i, j + 1]]:
				var point := outline[int(step[1])]
				var flat := rim[int(step[0]) * 2] + rim[int(step[0]) * 2 + 1] * point.x
				var way := rim[int(step[0]) * 2 + 1] if smooth else (rim[i * 2 + 1] + rim[next * 2 + 1]).normalized()
				corners.append(Vector3(flat.x, flat.y, point.y))
				normals.append(Vector3(way.x * slope.x, way.y * slope.x, slope.y).normalized())
			for at: int in [0, 2, 1, 0, 3, 2]:
				tool.set_normal(normals[at])
				tool.set_uv(Vector2(corners[at].x + corners[at].y, outline[j].x))
				tool.add_vertex(corners[at])
	return tool.commit()
