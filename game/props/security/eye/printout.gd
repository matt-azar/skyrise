class_name SecurityPrintout
## A picture printed at the watch desk, to carry, pin up and keep.

const PAPER := Vector2(0.2, 0.15)
const KEPT := Vector2i(400, 250)


## What a print of one camera's middle holds, or nothing if it has no picture.
static func of_camera(net: SecurityNet, index: int) -> Dictionary:
	var image := net.picture_of(index)
	if image == null:
		return {}
	var middle := Vector2i(Vector2(image.get_size()) * 0.72)
	return data_of(image.get_region(Rect2i((image.get_size() - middle) / 2, middle)), net.cameras[index])


static func data_of(image: Image, camera: Dictionary) -> Dictionary:
	image.convert(Image.FORMAT_RGB8)
	image.resize(KEPT.x, KEPT.y, Image.INTERPOLATE_BILINEAR)
	var place: String = "Elevator" if camera.floor == "elevator" else Visited.title_of(Building.stop_at(int(camera.level)))
	return {"jpg": Marshalls.raw_to_base64(image.save_jpg_to_buffer(0.75)), "caption": "%s\n%s" % [camera.name, place]}


static func from_data(data: Dictionary) -> Held:
	var held := Held.new(&"security_printout", "Camera print", Vector3(PAPER.x, 0.01, PAPER.y))
	held.data = data
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(68), 0, 0)), Vector3(0.12, -0.2, -0.42))
	var face := sheet(data)
	face.rotation.x = -PI / 2.0
	face.position.y = 0.004
	held.add_child(face)
	return held


## The print itself, upright and facing +Z.
static func sheet(data: Dictionary) -> Node3D:
	var made := Node3D.new()
	Blocks.add_mesh(made, "Paper", Blocks.box_mesh(Vector3(PAPER.x, PAPER.y, 0.0012), "#e9e6da r0.7"), Vector3.ZERO)
	var image := Image.new()
	if image.load_jpg_from_buffer(Marshalls.base64_to_raw(data.get("jpg", ""))) == OK:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.184, 0.115)
		var ink := StandardMaterial3D.new()
		ink.albedo_texture = ImageTexture.create_from_image(image)
		ink.roughness = 0.5
		quad.material = ink
		Blocks.add_mesh(made, "Picture", quad, Vector3(0, 0.0105, 0.0011))
	var words := Label3D.new()
	words.text = data.get("caption", "")
	words.font = Lettering.font("typed")
	words.font_size = 48
	words.pixel_size = 0.0085 / 48.0
	words.outline_size = 0
	words.modulate = Color("22231f")
	words.width = 0.184 / words.pixel_size
	words.position = Vector3(0, -0.061, 0.0011)
	words.shaded = true
	made.add_child(words)
	Blocks.light_from_probes(made)
	return made
