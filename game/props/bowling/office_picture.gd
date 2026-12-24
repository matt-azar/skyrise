class_name BowlingPicture
extends Node3D
## A picture on paper that can be looked at closely. It stands on its lower
## edge and faces +Z.

const FOLDER := "res://art/textures/bowling/"

## A file in art/textures/bowling, such as "photo_pin_pals".
@export var art := ""
@export var size := Vector2(0.3, 0.244)
@export var title := "Look at the photograph"
@export var words := ""


static func make(new_art: String, new_size: Vector2, new_title: String, new_words := "") -> BowlingPicture:
	var picture := BowlingPicture.new()
	picture.art = new_art
	picture.size = new_size
	picture.title = new_title
	picture.words = new_words
	return picture


func _ready() -> void:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(FOLDER + art + ".jpg")
	paper.roughness = 0.45
	paper.emission_enabled = true # A little glow keeps it readable in a dim room.
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.12
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper
	var sheet := MeshInstance3D.new()
	sheet.mesh = quad
	sheet.position.y = size.y / 2.0
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(sheet)
	var station := PropStation.new()
	station.name = "Station"
	station.prompt = title
	station.hint = "[Esc]  Step back"
	station.position.y = size.y / 2.0
	add_child(station)
	Blocks.add_shape(station, "Shape", Vector3(size.x, size.y, 0.03), Vector3.ZERO)
	station.view = Marker3D.new()
	station.view.position.z = maxf(size.y, size.x / 1.6) * 0.56 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
	station.add_child(station.view)
	station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			station.leave())
	if not words.is_empty():
		station.began.connect(func() -> void: Captions.say(self, words))
