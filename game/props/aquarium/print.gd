extends Prop
## A framed picture or poster from art/textures/aq_prints.webp, which
## tools/aquarium/prints.py makes. The origin is the middle of its back.

const SHEET := "res://art/textures/aq_prints.webp"
## In the order of the sheet, eight to a row.
const PRINTS: Array[String] = [
	"hexacoralla", "discomedusae", "tree_jelly", "actiniae", "thuroidea", "acephala", "siphonophorae", "crinoidea",
	"trachomedusae", "gamochonia", "decapoda", "teleostei", "chelonia", "asteridea", "ostraciontes", "peromedusae",
	"opening", "bell", "late", "tap", "nine", "keepers", "listen", "sea",
]
const DOTS := Vector2(512, 748)
const WHOLE := Vector2(4096, 2260)
const DEEP := 0.03

## One of PRINTS.
@export var picture := "opening"
## Meters across the paper.
@export var across := 0.52
## Posters have a thin dark frame, plates a brass one.
@export var brass := true

static var _paper: StandardMaterial3D


func _ready() -> void:
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load(SHEET)
		_paper.roughness = 0.6
		_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		# A little of its own light, so it reads in the dim rooms.
		_paper.emission_enabled = true
		_paper.emission_texture = _paper.albedo_texture
		_paper.emission_energy_multiplier = 0.1
	var hung := part(_mesh(), Vector3.ZERO)
	hung.material_override = _paper
	hung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The paper and its frame in one mesh, so a picture costs one draw.
func _mesh() -> ArrayMesh:
	var paper := Vector2(across, across * DOTS.y / DOTS.x) / 2.0
	var edge := 0.025 if brass else 0.014
	var outer := paper + Vector2(edge, edge)
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := PRINTS.find(picture)
	assert(index >= 0, "No print named %s" % picture)
	@warning_ignore("integer_division")
	var cell := Vector2(index % 8, index / 8) * DOTS
	var inset := Vector2(2, 2)
	_face(made, Vector3(-paper.x, paper.y, DEEP - 0.008), Vector3(paper.x * 2, 0, 0), Vector3(0, -paper.y * 2, 0), Rect2((cell + inset) / WHOLE, (DOTS - inset * 2) / WHOLE))
	var color := Rect2(Vector2(1024.0 if brass else 3072.0, 2254) / WHOLE, Vector2.ZERO)
	for i: int in 4:
		var turn := Basis(Vector3.BACK, i * PI / 2.0)
		var half := outer if i % 2 == 0 else Vector2(outer.y, outer.x)
		var corner := Vector3(-half.x, half.y, 0)
		_face(made, turn * (corner + Vector3(0, 0, DEEP)), turn * Vector3(half.x * 2, 0, 0), turn * Vector3(0, -edge, 0), color)
		_face(made, turn * corner, turn * Vector3(half.x * 2, 0, 0), turn * Vector3(0, 0, DEEP), color)
	made.generate_normals()
	return made.commit()


## A flat piece from its top left corner, seen with `right` going right.
func _face(made: SurfaceTool, from: Vector3, right: Vector3, down: Vector3, dots: Rect2) -> void:
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	for corner: Vector2 in corners:
		made.set_uv(dots.position + dots.size * corner)
		made.add_vertex(from + right * corner.x + down * corner.y)
