extends Prop
## A painting in a gilt frame, from data/white_room_paintings.json. The origin is
## its middle, on the wall. tools/assets/white_room_paintings.py fetches them.
##
## They were copied from a distance. Where the source was not clear, something
## has been left out.

const FOLDER := "res://art/pictures/white_room/"
const LABELS := "res://data/white_room_paintings.json"
const OUTLINE: Array[Vector2] = [Vector2(0, 0.016), Vector2(0.006, 0.022), Vector2(0.014, 0.02), Vector2(0.024, 0.034), Vector2(0.05, 0.05),
	Vector2(0.07, 0.044), Vector2(0.078, 0.03), Vector2(0.092, 0.028), Vector2(0.095, 0)]
const ACROSS := 0.4

@export var work := "swing"
## The longer side of the picture, in meters.
@export var long := 1.6


func _ready() -> void:
	var label: Dictionary = Building.read_json(LABELS)[work]
	var shape: float = label.shape
	var size := Vector2(long, long / shape) if shape > 1.0 else Vector2(long * shape, long)
	part(WhiteRoomMeshes.frame(size, OUTLINE, "#c4a866 r0.38 m0.35"), Vector3.ZERO)
	var canvas := QuadMesh.new()
	canvas.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(FOLDER + work + ".jpg") as Texture2D
	paint.roughness = 0.6
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.emission_enabled = true # The light here comes from below, and leaves dark pictures dark.
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.16
	canvas.material = paint
	part(canvas, Vector3(0, 0, 0.018))
	var words := "%s. %s %s, %s." % [label.title, "After" if label.altered else "By", label.artist, label.date]
	if label.altered:
		words += " Some of it was not clear in the source."
	# The view is a little lower than the middle, where the people are.
	var away := maxf(size.y * 0.44, size.x * 0.4) + 0.12
	var low := -size.y * 0.12 if shape < 1.0 else 0.0
	var close := station("Look at the painting", words, Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.03), Vector3(0, low, away), Vector3(0, low, 0))
	close.field_of_view = 62.0
	# It hangs over furniture, and is used from across it.
	close.position.z += ACROSS
	for piece: Node in close.get_children():
		(piece as Node3D).position.z -= ACROSS
	close.used.connect(func(_player: Player) -> void: fact("white_room_painting"))
