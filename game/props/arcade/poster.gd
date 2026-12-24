extends Prop
## A framed poster for one of the games. A lightbox glows from behind its
## picture. Use it to step up close. The origin is the middle of the frame, on
## the wall.

const WIDE := 0.03 # The frame, in meters.
const DEEP := 0.035
const LIT := 0.55
const UNLIT := 0.1 # Just enough to read in the dark corners.

## Which picture, by its name in data/arcade_art.json.
@export var picture := "moth_hour"
@export var tall := 1.05
@export var lightbox := false

static var _frames: Dictionary[Vector2, ArrayMesh] = {}


func _ready() -> void:
	var id := "poster/" + picture
	var size := Vector2(tall * ArcadeArt.shape(id), tall)
	part(ArcadeArt.panel(id, tall, LIT if lightbox else UNLIT), Vector3(0, 0, 0.018))
	part(_frame(size), Vector3.ZERO)
	var outside := size + Vector2.ONE * WIDE * 2.0
	var away := maxf(outside.y, outside.x / 1.6) * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	station("Look at the poster", "[Esc]  Step away", Vector3(outside.x, outside.y, 0.05),
			Vector3(0, 0, 0.02), Vector3(0, 0, away), Vector3(0, 0, 0.02))


## Four bars joined into one mesh, shared by posters of the same size.
static func _frame(size: Vector2) -> ArrayMesh:
	if _frames.has(size):
		return _frames[size]
	var tool := SurfaceTool.new()
	var middle := (size + Vector2.ONE * WIDE) / 2.0
	for side: float in [-1.0, 1.0]:
		_bar(tool, Vector3(size.x + WIDE * 2.0, WIDE, DEEP), Vector3(0, side * middle.y, DEEP / 2.0))
		_bar(tool, Vector3(WIDE, size.y, DEEP), Vector3(side * middle.x, 0, DEEP / 2.0))
	var made := tool.commit()
	made.surface_set_material(0, Blocks.material("metal_dark"))
	_frames[size] = made
	return made


static func _bar(tool: SurfaceTool, size: Vector3, at: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	tool.append_from(Shapes.loose(box), 0, Transform3D(Basis.IDENTITY, at))
