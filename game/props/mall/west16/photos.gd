extends RefCounted
## The player's own photographs: how they are kept, and paper to show them on.
##
## A print is {"image": Image, "warm": float, "dark": float, "grey": float}. The
## last roll and what hangs on the wall are small files beside the save.

const ROLL := 12
const SIZE := Vector2i(480, 360)
const HELD := &"photo_print"
const ENVELOPE := &"photo_envelope"
const Prints := preload("res://game/props/mall/west16/prints.gd")

## The roll that was printed last.
static var roll: Array[Dictionary] = []

static var _read := false


static func folder() -> String:
	return Save.directory.path_join("mall_photos")


static func keep_roll(prints: Array[Dictionary]) -> void:
	roll = prints
	_read = true
	DirAccess.make_dir_recursive_absolute(folder())
	for i: int in ROLL + 1:
		var path := folder().path_join("roll_%02d.jpg" % i)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	var looks: Array = []
	for i: int in prints.size():
		store(prints[i].image, "roll_%02d" % i)
		looks.append(look_of(prints[i]))
	var file := FileAccess.open(folder().path_join("roll.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(looks))


static func last_roll() -> Array[Dictionary]:
	if _read:
		return roll
	_read = true
	roll = []
	var path := folder().path_join("roll.json")
	if FileAccess.file_exists(path):
		var looks: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if looks is Array:
			for i: int in mini((looks as Array).size(), ROLL + 1):
				var image := stored("roll_%02d" % i)
				if image != null:
					roll.append(with_look(image, looks[i]))
	return roll


## Forgets what is in memory, as when another save is opened.
static func forget() -> void:
	roll = []
	_read = false


static func store(image: Image, id: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder())
	image.save_jpg(folder().path_join(id + ".jpg"), 0.82)


static func stored(id: String) -> Image:
	var path := folder().path_join(id + ".jpg")
	return Image.load_from_file(path) if FileAccess.file_exists(path) else null


static func look_of(print_: Dictionary) -> Dictionary:
	return {"warm": print_.get("warm", 0.0), "dark": print_.get("dark", 0.0), "grey": print_.get("grey", 0.0)}


static func with_look(image: Image, look: Dictionary) -> Dictionary:
	return {"image": image, "warm": float(look.get("warm", 0.0)), "dark": float(look.get("dark", 0.0)), "grey": float(look.get("grey", 0.0))}


static func paper() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/mall/west16/photo.gdshader")
	return made


## Puts a print on a piece of paper.
static func put_on(sheet: ShaderMaterial, print_: Dictionary) -> void:
	var image := print_.get("image") as Image
	if image != null and not image.is_empty():
		if not print_.has("texture"):
			var ready := image.duplicate() as Image
			ready.generate_mipmaps()
			print_["texture"] = ImageTexture.create_from_image(ready)
		sheet.set_shader_parameter(&"picture", print_.texture)
	sheet.set_shader_parameter(&"cut", Vector4(0, 0, 1, 1))
	for id: String in ["warm", "dark", "grey"]:
		sheet.set_shader_parameter(id, print_.get(id, 0.0))


## One of the shop's own pictures, by its place on the sheet.
static func put_stock(sheet: ShaderMaterial, which: int) -> void:
	sheet.set_shader_parameter(&"picture", Prints.picture("prints"))
	sheet.set_shader_parameter(&"cut", Vector4(which % 4 * 0.25, which / 4 / 3.0, 0.25, 1.0 / 3.0))
	for id: String in ["warm", "dark", "grey"]:
		sheet.set_shader_parameter(id, 0.0)


## A stand-in for a picture where nothing is drawn, as in tests.
static func blank() -> Image:
	var image := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(Color(0.3, 0.28, 0.3))
	return image


static func held(print_: Dictionary, title := "Photograph") -> Held:
	var item := Held.new(HELD, title, Vector3(0.18, 0.01, 0.135))
	item.data["print"] = print_
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.135)
	var sheet := paper()
	put_on(sheet, print_)
	quad.material = sheet
	Blocks.add_mesh(item, "Back", Blocks.box_mesh(Vector3(0.18, 0.001, 0.135), "#f2f0ea r0.6"), Vector3(0, 0.001, 0))
	Blocks.add_mesh(item, "Picture", quad, Vector3(0, 0.002, 0)).rotation.x = -PI / 2.0
	item.pose = Transform3D(Basis.from_euler(Vector3(1.25, 0, 0)) * Basis(Vector3.UP, 0.06), Vector3(0.12, -0.07, -0.33))
	return item
