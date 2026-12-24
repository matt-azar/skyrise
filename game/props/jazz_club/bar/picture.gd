extends Prop
## A framed photograph of 52nd Street by William P. Gottlieb, with a library poster on its back for raids.
## The origin is the middle of the frame, on the wall. tools/jazz_club/bar_pictures.py makes the sheet.

const SHEET := "res://art/textures/jazz_bar/pictures.jpg"
const SIZE := Vector2(0.44, 0.64)
const PHOTOS: PackedStringArray = [
	"Gilbert J. Pinkus, doorman, outside the Three Deuces, about 1946.", "A cellar with a door that doesn't look like one. New York, about 1948.", "Joe Marsala, Adele Girard, Toots Thielemans and friends on 52nd Street, about 1948.",
	"A painter and his company, 52nd Street, about 1948.", "52nd Street at night, about 1948.", "A singer, and people not looking at the camera. 52nd Street, about 1948."]
const POSTERS: PackedStringArray = ["In March.", "Be Kind to Books Club.", "January.", "September.", "For greater knowledge.", "Public Library Week."]

@export_range(0, 5) var number := 0

var _frame: Node3D
var _handle: Interactable

static var _paint: StandardMaterial3D


func _ready() -> void:
	_frame = pivot(Vector3(0, 0, 0.02))
	var still := pivot(Vector3.ZERO, _frame)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.022, SIZE.y + 0.044, 0.026), Vector3(side * (SIZE.x / 2.0 + 0.011), 0, 0), "#0e0d10 r0.2", still)
		box(Vector3(SIZE.x, 0.022, 0.026), Vector3(0, side * (SIZE.y / 2.0 + 0.011), 0), "#0e0d10 r0.2", still)
		for face: float in [-1.0, 1.0]:
			box(Vector3(0.005, SIZE.y, 0.004), Vector3(side * (SIZE.x / 2.0 - 0.0025), 0, face * 0.012), "#c77a55 r0.3 m0.9", still)
			box(Vector3(SIZE.x, 0.005, 0.004), Vector3(0, side * (SIZE.y / 2.0 - 0.0025), face * 0.012), "#c77a55 r0.3 m0.9", still)
	BarMesh.merge(still)
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.albedo_texture = load(SHEET)
		_paint.roughness = 0.35
		_paint.emission_enabled = true
		_paint.emission_texture = _paint.albedo_texture
		_paint.emission_energy_multiplier = 0.06
		_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for row: int in 2:
		var face := part(_sheet(row), Vector3(0, 0, 0.008 if row == 0 else -0.008), _frame)
		face.rotation.y = 0.0 if row == 0 else PI
	_handle = handle("Look at the photograph", Vector3(SIZE.x, SIZE.y, 0.06), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		var club := Lull.of(self)
		if club != null and club.hiding:
			Captions.say(self, POSTERS[number] + " A library poster by the WPA, late 1930s.", 5.0)
		else:
			Captions.say(self, PHOTOS[number] + " Photograph by William P. Gottlieb.", 6.0))
	Blocks.light_from_probes(self)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_turn)
		_turn(club.hiding)


func _turn(hiding: bool) -> void:
	_frame.rotation.y = PI if hiding else 0.0
	_handle.prompt = "Look at the poster" if hiding else "Look at the photograph"


func _sheet(row: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(Vector2((number + 0.004 + corner.x * 0.992) / 6.0, (row + 0.003 + corner.y * 0.994) / 2.0))
		tool.add_vertex(Vector3((corner.x - 0.5) * SIZE.x, (0.5 - corner.y) * SIZE.y, 0))
	for i: int in [0, 1, 2, 2, 1, 3]:
		tool.add_index(i)
	return tool.commit()
