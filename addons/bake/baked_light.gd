class_name BakedLight
## What is done to a floor's light once Godot has baked it.

const UNDERGROUND := "res://art/underground.tres"
const SOLID := 0.01 # How much of the picture gives way to what is added.
const STRIP := 64


## Rounds away the last bits of the light. They are noise nobody can see, and they
## make up a third of a file that is kept in the repository for good.
static func finish(id: String) -> void:
	var path := "res://floors/%s/light.exr" % id
	var image := Image.load_from_file(path)
	if image == null or image.get_format() not in [Image.FORMAT_RGBH, Image.FORMAT_RGBAH]:
		return
	if Building.read_json("res://data/floors/%s.json" % id).get("underground", false):
		_lift(image)
	var bytes := image.get_data()
	var size := bytes.size()
	bytes.resize(ceili(size / 8.0) * 8)
	var words := bytes.to_int64_array()
	for i: int in words.size():
		words[i] &= ~0x0007000700070007
	bytes = words.to_byte_array()
	bytes.resize(size)
	Image.create_from_data(image.get_width(), image.get_height(), false, image.get_format(), bytes).save_exr(path)


## Below the street no sky reaches the rooms, so a bake leaves out the faint light
## that everything unbaked there gets, and corners go black. This adds it.
static func _lift(image: Image) -> void:
	var surroundings := load(UNDERGROUND) as Environment
	var faint := surroundings.ambient_light_color.srgb_to_linear() * surroundings.ambient_light_energy / SOLID
	faint.a = SOLID
	var format := image.get_format()
	var strip := Image.create_empty(image.get_width(), STRIP, false, Image.FORMAT_RGBAH)
	image.convert(Image.FORMAT_RGBAH)
	strip.fill(faint)
	for y: int in range(0, image.get_height(), STRIP):
		image.blend_rect(strip, Rect2i(0, 0, image.get_width(), STRIP), Vector2i(0, y))
	image.convert(format)
