class_name HotelPostcards
extends Prop
## A rack of eight postcards, free to take. They can be written at a desk and
## posted in the brass box.

const TITLES: Array[String] = ["the hotel", "the staircase", "the elevator", "a lake", "a beach", "a garden view", "a motel", "a chair"]
const STEP := Vector2(0.165, 0.15)

static var _pictures: Dictionary[int, StandardMaterial3D] = {}


static func picture_of(design: int) -> Material:
	if not _pictures.has(design):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load("res://art/textures/hotel_library/postcards.jpg") as Texture2D
		made.uv1_scale = Vector3(0.25, 0.5, 1)
		made.uv1_offset = Vector3((design % 4) * 0.25, (design / 4) * 0.5, 0)
		made.roughness = 0.45
		_pictures[design] = made
	return _pictures[design]


static func make(design: int, lines := PackedStringArray([""])) -> Held:
	var card := HotelSheet.make("postcard", lines, &"postcard", "Postcard of " + TITLES[design], picture_of(design))
	card.data["design"] = design
	return card


func _ready() -> void:
	for design: int in 8:
		var at := Vector3(((design % 4) - 1.5) * STEP.x, 0.08 - (design / 4) * STEP.y, 0.022)
		for layer: int in 3:
			var quad := QuadMesh.new()
			quad.size = Vector2(0.15, 0.1)
			quad.material = picture_of(design)
			var card := part(quad, at + Vector3(0.002 * layer, 0.004 * layer, -0.004 * layer))
			card.rotation.x = -0.1
		handle("Take a postcard of " + TITLES[design], Vector3(0.15, 0.11, 0.04), at, func(player: Player) -> void:
			sound("page", at, -10.0, 1.3)
			Hands.of(player).take(make(design)))
