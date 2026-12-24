extends Prop
## A botanical plate or a seed poster on the wall. The origin is on the wall,
## behind the picture's middle.
##
## `data/greenhouse_pictures.json` says what looking at each one tells you. One
## with several `files` shows the next of them on each visit.

const ABOUT := "res://data/greenhouse_pictures.json"
const FOLDER := "res://art/pictures/greenhouse/"
const MAT := 0.13 ## Of the picture's shorter side.
const WOOD := {"walnut": "#4a3120 r0.5", "gilt": "#b8924a r0.35 m0.85", "iron": "#22382f r0.5 m0.4"}

## A name from data/greenhouse_pictures.json.
@export var art := "lily"
## "walnut", "gilt" or "iron" with a paper mount, or "tacks" for a bare sheet.
@export var frame := "walnut"
## Height of the picture itself in meters.
@export var tall := 0.6

static var _papers: Dictionary[String, StandardMaterial3D] = {}

var _lines: Array = []
var _next := 0


func _ready() -> void:
	var about: Dictionary = (Building.read_json(ABOUT) as Dictionary).get(art, {})
	_lines = about.get("lines", [])
	var files: Array = about.get("files", [art])
	var file: String = files[Garden.of(self).visits % files.size()] if files.size() > 1 else files[0]
	var paper := _paper(file)
	var look := paper.albedo_texture.get_size() if paper.albedo_texture != null else Vector2(0.7, 1.0)
	var size := Vector2(tall * look.x / look.y, tall)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper
	var outer := size
	if frame == "tacks":
		part(quad, Vector3(0, 0, 0.004))
		var pins: Array[Array] = []
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				pins.append([Shapes.sphere(Vector3(0.014, 0.014, 0.01), Blocks.material(Ironwork.BRASS), 8), Vector3(x * (size.x / 2.0 - 0.018), y * (size.y / 2.0 - 0.018), 0.006)])
		part(Ironwork.join(pins), Vector3.ZERO)
	else:
		var mount := minf(size.x, size.y) * MAT
		var inner := size + Vector2.ONE * mount * 2.0
		var bar := 0.022 + tall * 0.018
		outer = inner + Vector2.ONE * bar * 2.0
		var wood: String = WOOD.get(frame, WOOD.walnut)
		var pieces: Array[Array] = [[Ironwork.box(Vector3(inner.x + 0.004, inner.y + 0.004, 0.014), 0.0, "#efe8d6 r0.9"), Vector3(0, 0, 0.008)]]
		for side: float in [-1.0, 1.0]:
			pieces.append([Ironwork.box(Vector3(outer.x, bar, 0.034), 0.005, wood), Vector3(0, side * (inner.y + bar) / 2.0, 0.018)])
			pieces.append([Ironwork.box(Vector3(bar, inner.y + 0.004, 0.034), 0.005, wood), Vector3(side * (inner.x + bar) / 2.0, 0, 0.018)])
		part(Ironwork.join(pieces), Vector3.ZERO)
		part(quad, Vector3(0, 0, 0.0162))
	handle("Look at the poster" if frame == "tacks" else "Look at the picture", Vector3(outer.x, outer.y, 0.05), Vector3(0, 0, 0.025), _look)


func _look(_player: Player) -> void:
	if _lines.is_empty():
		return
	Captions.say(self, _lines[_next % _lines.size()])
	_next += 1
	fact("picture_" + art)


static func _paper(file: String) -> StandardMaterial3D:
	if not _papers.has(file):
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = load(FOLDER + file + ".jpg") as Texture2D
		paper.roughness = 0.75
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_papers[file] = paper
	return _papers[file]
