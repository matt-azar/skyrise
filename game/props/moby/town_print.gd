class_name MobyTownPrint
extends Prop
## A painted sign, chart or picture from the sheet that tools/assets/moby_town.py makes.
## The origin is its middle, on the wall.

const SHEET := "res://art/textures/moby_town/prints.webp"
const PLACES := "res://data/moby_dick/town_prints.json"

@export var picture := "slate"
@export var width := 1.0
@export var framed := false
## Hangs from two chains.
@export var chains := false
## How much it glows by itself, for something behind a shop's window.
@export var lit := 0.0
## What the player thinks on looking at it. Empty is only a sign.
@export var note := ""

static var _places: Dictionary = {}
static var _paints: Dictionary[float, StandardMaterial3D] = {}


## The picture's height for a width of 1.
static func shape(id: String) -> float:
	return float(place(id)[3]) / float(place(id)[2])


static func place(id: String) -> Array:
	if _places.is_empty():
		_places = Building.read_json(PLACES)
	return (_places.prints as Dictionary)[id]


static func paint(glow := 0.0) -> StandardMaterial3D:
	if not _paints.has(glow):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEET) as Texture2D
		made.roughness = 0.85
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0.0:
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = glow
		_paints[glow] = made
	return _paints[glow]


## A flat picture `wide` meters across, facing +Z, with its middle at the origin.
static func sheet(id: String, wide: float, glow := 0.0) -> ArrayMesh:
	var at := place(id)
	var side := float(_places.side)
	var half := Vector2(wide, wide * shape(id)) / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint(glow))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(Vector2(lerpf(float(at[0]) + 0.5, float(at[0]) + float(at[2]) - 0.5, corner.x), lerpf(float(at[1]) + 0.5, float(at[1]) + float(at[3]) - 0.5, corner.y)) / side)
		tool.add_vertex(Vector3(lerpf(-half.x, half.x, corner.x), lerpf(half.y, -half.y, corner.y), 0))
	tool.generate_tangents()
	return tool.commit()


func _ready() -> void:
	var size := Vector2(width, width * shape(picture))
	var made := BowlingAssembly.new()
	var wood := "#33261a r0.7"
	made.box(Vector3(size.x, size.y, 0.018), Vector3(0, 0, 0.009), wood)
	if framed:
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(size.x + 0.1, 0.05, 0.04), Vector3(0, side * (size.y / 2.0 + 0.02), 0.02), wood)
			made.box(Vector3(0.05, size.y + 0.02, 0.04), Vector3(side * (size.x / 2.0 + 0.02), 0, 0.02), wood)
	if chains:
		for side: float in [-1.0, 1.0]:
			made.cylinder(0.006, 0.8, Vector3(side * size.x * 0.4, size.y / 2.0 + 0.4, 0.009), "#26282a r0.6 m0.6", Vector3.ZERO, 6)
	part(made.build(), Vector3.ZERO)
	part(sheet(picture, width, lit), Vector3(0, 0, 0.0195)).visibility_range_end = 0.0
	if chains: # Read from both sides of the bar.
		part(sheet(picture, width, lit), Vector3(0, 0, -0.001)).rotation.y = PI
	if not note.is_empty():
		handle("Look closer", Vector3(size.x, size.y, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: Captions.say(self, note, 5.0))
	Blocks.light_from_probes(self)
