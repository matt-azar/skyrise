class_name CathedralSchoolPicture
extends Prop
## A framed picture on a wall: an old print behind a mount in an oak frame, or a painting in
## a gilt one. Which ones there are is in data/cathedral/school_pictures.json, and
## tools/cathedral/school_pictures.py fetches them.
##
## The origin is on the wall, at the picture's middle.

const FOLDER := "res://art/pictures/cathedral_school_prints/"
const FACTS := "res://data/cathedral/school_pictures.json"

@export var picture := "antwerp"
@export var height := 0.6
@export var painted := false

static var _facts: Dictionary = {}


func _ready() -> void:
	if _facts.is_empty():
		_facts = Building.read_json(FACTS)
	var fact: Dictionary = _facts[picture]
	var size := Vector2(height * float(fact.ratio), height)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("%s%s.jpg" % [FOLDER, picture]) as Texture2D
	paint.roughness = 0.6 if painted else 0.85
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var face := QuadMesh.new()
	face.size = size
	face.material = paint
	part(face, Vector3(0, 0, 0.0235))
	var mount := 0.0 if painted else 0.075
	var inner := size + Vector2.ONE * mount * 2.0
	var wide := 0.085 if painted else 0.04
	var wood := "#a67c34 r0.42 m0.5" if painted else "#3b281b r0.5"
	var pieces: Array[Array] = [[Blocks.box_mesh(Vector3(inner.x + 0.01, inner.y + 0.01, 0.021), "#e4ddcb r0.95"), Vector3(0, 0, 0.0115)]]
	for side: float in [-1.0, 1.0]: # Two steps of molding, the inner one gilt
		pieces.append([Ironwork.box(Vector3(wide, inner.y + wide * 2.0, 0.045), 0.01, wood), Vector3(side * (inner.x + wide) / 2.0, 0, 0.0225)])
		pieces.append([Ironwork.box(Vector3(inner.x + 0.004, wide, 0.0446), 0.01, wood), Vector3(0, side * (inner.y + wide) / 2.0, 0.0223)])
		pieces.append([Ironwork.box(Vector3(0.012, inner.y, 0.012), 0.003, "#c79a45 r0.35 m0.8"), Vector3(side * (inner.x / 2.0 - 0.003), 0, 0.028)])
		pieces.append([Ironwork.box(Vector3(inner.x, 0.012, 0.0116), 0.003, "#c79a45 r0.35 m0.8"), Vector3(0, side * (inner.y / 2.0 - 0.003), 0.0278)])
	part(Ironwork.join(pieces), Vector3.ZERO)
	var outer := inner + Vector2.ONE * wide * 2.0
	handle("Look at the picture", Vector3(outer.x, outer.y, 0.06), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		Captions.say(self, String(fact.about), 6.0))
