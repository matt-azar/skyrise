class_name PhotoStrip
## Four pictures from the booth, one above the other, and the paper they are on.

const FRAME := Vector2i(150, 190)
const EDGE := 9
const SIZE := Vector2(0.05, 0.24) # Of the paper, in meters.


static func pixels() -> Vector2i:
	return Vector2i(FRAME.x + EDGE * 2, (FRAME.y + EDGE) * 4 + EDGE)


static func blank() -> Image:
	var strip := Image.create_empty(pixels().x, pixels().y, false, Image.FORMAT_L8)
	strip.fill(Color(0.93, 0.93, 0.93))
	return strip


## Prints a picture onto the strip the way old booths did: hard, pale and grainy.
static func add(strip: Image, frame: int, picture: Image) -> void:
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_L8)
	small.resize(FRAME.x, FRAME.y, Image.INTERPOLATE_LANCZOS)
	var dots := small.get_data()
	var random := RandomNumberGenerator.new()
	random.seed = 7 + frame
	for i: int in dots.size():
		var x := (i % FRAME.x) / float(FRAME.x) - 0.5
		var y := floorf(i / float(FRAME.x)) / FRAME.y - 0.5
		var tone := smoothstep(-0.05, 0.82, dots[i] / 255.0) * (1.0 - (x * x + y * y) * 0.7)
		tone = clampf(tone * 0.86 + 0.05 + random.randfn(0.0, 0.028), 0.0, 1.0)
		dots[i] = int(tone * 255.0)
	var printed := Image.create_from_data(FRAME.x, FRAME.y, false, Image.FORMAT_L8, dots)
	strip.blit_rect(printed, Rect2i(Vector2i.ZERO, FRAME), Vector2i(EDGE, EDGE + frame * (FRAME.y + EDGE)))


static func paper(strip: Image) -> Node3D:
	var root := Node3D.new()
	var copy := strip.duplicate() as Image
	copy.generate_mipmaps()
	var front := StandardMaterial3D.new()
	front.albedo_texture = ImageTexture.create_from_image(copy)
	front.albedo_color = Color(1.0, 0.94, 0.84) # Old paper.
	front.roughness = 0.35
	front.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = front
	Blocks.add_mesh(root, "Pictures", quad, Vector3(0, 0, 0.0012))
	Blocks.add_mesh(root, "Paper", Blocks.box_mesh(Vector3(SIZE.x, SIZE.y, 0.0016), "#e4dcc8 r0.7"), Vector3.ZERO)
	Blocks.light_from_probes(root)
	return root


## The strip to carry around. F brings it up to the eyes.
static func held(strip: Image) -> Held:
	var item := Held.new(&"photo_strip", "Photo strip", Vector3(0.08, 0.02, 0.24))
	var sheet := paper(strip)
	sheet.rotation.x = -PI / 2.0
	sheet.position.y = 0.01
	item.add_child(sheet)
	item.data = {"close": false}
	var low := Transform3D(Basis.from_euler(Vector3(deg_to_rad(72), deg_to_rad(-14), 0)), Vector3(0.15, -0.13, -0.38))
	var near := Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0, 0, -0.19))
	item.pose = low
	item.verb = "Look closer"
	item.mass = 0.02
	item.on_use = func(_player: Player) -> void:
		item.data.close = not item.data.close
		item.pose = near if item.data.close else low
		item.transform = item.pose
		item.verb = "Lower it" if item.data.close else "Look closer"
		(item.get_parent() as Hands).describe()
	return item
