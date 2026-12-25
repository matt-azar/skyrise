class_name LullCameraPhoto
## Paper: a print as something to see, to carry, and to open in its folder.

const ID := &"lull_photograph"
const TRIMMED := Vector2(0.25, 0.2)
const WHOLE := Vector2(0.272, 0.222)
const FOLDER := Vector2(0.29, 0.245)
const CARD := "#18203f r0.7"
const FOIL := Color("#d08a62")


static func paper() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/jazz_club/camera/photo.gdshader")
	return made


## Shows a plate's picture on a piece of paper or glass.
static func put_on(look: ShaderMaterial, album: LullCameraAlbum, entry: Dictionary) -> void:
	look.set_shader_parameter(&"picture", album.texture(entry.id))
	look.set_shader_parameter(&"levels", Vector2(entry.low, entry.high))
	look.set_shader_parameter(&"seed", float(String(entry.id).hash() % 97))
	for key: String in ["dark", "pale", "stain", "fog"]:
		look.set_shader_parameter(key, float(entry.get(key, 0.0)))
	look.set_shader_parameter(&"toned", [Color("ffffff"), Color("dba16a"), Color("7f9fc4")][int(entry.get("tone", 0))])


## A print by itself, standing upright with its middle at the origin.
static func sheet(album: LullCameraAlbum, print_: Dictionary, across := 0.0) -> Node3D:
	var root := Node3D.new()
	var size := TRIMMED if bool(print_.trimmed) else WHOLE
	if across > 0.0:
		size *= across / size.x
	var look := paper()
	put_on(look, album, print_)
	look.set_shader_parameter(&"wet", 1.0 if bool(print_.wet) else 0.0)
	look.set_shader_parameter(&"rough_edge", 0.0 if bool(print_.trimmed) else 1.0)
	look.set_shader_parameter(&"border", Vector2(0.045, 0.055) if bool(print_.trimmed) else Vector2(0.082, 0.098))
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = look
	Blocks.add_mesh(root, "Picture", quad, Vector3(0, 0, 0.0008))
	Blocks.add_mesh(root, "Paper", Blocks.box_mesh(Vector3(size.x, size.y, 0.0012), "#ddd6c4 r0.7"), Vector3.ZERO)
	_soften(root)
	return root


## A print in the club's cardboard folder, standing upright. The cover turns on the left.
static func mounted(album: LullCameraAlbum, print_: Dictionary, open: bool) -> Node3D:
	var root := Node3D.new()
	Blocks.add_mesh(root, "Back", Blocks.rounded_mesh(Vector3(FOLDER.x, FOLDER.y, 0.003), 0.0014, CARD), Vector3(0, 0, -0.002))
	Blocks.add_mesh(root, "Mat", Blocks.box_mesh(Vector3(FOLDER.x - 0.012, FOLDER.y - 0.012, 0.001), "#e6dabd r0.8"), Vector3(0, 0, 0.0002))
	var picture := sheet(album, print_, 0.238)
	picture.position = Vector3(0, 0.004, 0.0016)
	root.add_child(picture)
	for i: int in 4: # Paper corners.
		var corner := Vector2(1.0 if i % 2 == 0 else -1.0, 1.0 if i < 2 else -1.0)
		var tuck := Shapes.prism(PackedVector2Array([Vector2.ZERO, Vector2(-corner.x * 0.028, 0), Vector2(0, -corner.y * 0.028)]), 0.0008, Blocks.material(CARD))
		Blocks.add_mesh(root, "Corner%d" % i, tuck, Vector3(corner.x * 0.1205, corner.y * 0.0975 + 0.004, 0.0032))
	var cover := Node3D.new()
	cover.name = "Cover"
	cover.position = Vector3(-FOLDER.x / 2.0, 0, 0.005)
	root.add_child(cover)
	Blocks.add_mesh(cover, "Card", Blocks.rounded_mesh(Vector3(FOLDER.x, FOLDER.y, 0.003), 0.0014, CARD), Vector3(FOLDER.x / 2.0, 0, 0))
	var crest := Node3D.new()
	crest.position = Vector3(FOLDER.x / 2.0, 0, 0.0018)
	cover.add_child(crest)
	add_crest(crest, 1.0)
	cover.rotation.y = -2.5 if open else 0.0
	_soften(root)
	return root


## The Lull's crest in copper foil: a moon resting on its back over a line of music.
static func add_crest(home: Node3D, size: float) -> void:
	var foil := Blocks.material("#c77a55 r0.3 m0.9")
	var moon := PackedVector2Array()
	for i: int in 17:
		var a := PI + PI * i / 16.0
		moon.append(Vector2(cos(a), sin(a)) * 0.03 * size)
	for i: int in range(15, 0, -1):
		var a := PI + PI * i / 16.0
		moon.append(Vector2(cos(a) * 0.03, sin(a) * 0.017) * size)
	Blocks.add_mesh(home, "Moon", Shapes.prism(moon, 0.0006, foil), Vector3(0, 0.05 * size, 0))
	for i: int in 5:
		Blocks.add_mesh(home, "Line%d" % i, Blocks.box_mesh(Vector3(0.1 - absf(i - 2.0) * 0.012, 0.0009, 0.0006) * size, "#c77a55 r0.3 m0.9"), Vector3(0, (0.012 - i * 0.005) * size, 0))
	for line: Array in [["THE LULL", "deco", 0.026, -0.036], ["photographed by B. Kane", "script", 0.013, -0.068]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font(line[1])
		label.font_size = 64
		label.pixel_size = float(line[2]) * size / 64.0
		label.outline_size = 0
		label.modulate = FOIL
		label.shaded = true
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.position = Vector3(0, float(line[3]) * size, 0.001)
		home.add_child(label)


## A print to carry. F brings it closer, or opens its folder.
static func held(album: LullCameraAlbum, print_: Dictionary) -> Held:
	var in_folder := bool(print_.folder)
	var item := Held.new(ID, "Photograph" if not in_folder else "Photograph in a folder", Vector3(0.27, 0.012, 0.22))
	item.data = {"print": print_, "close": false}
	if bool(print_.wet):
		item.title = "Wet print"
	var stand := Node3D.new()
	stand.position.y = 0.006
	stand.rotation.x = -PI / 2.0
	item.add_child(stand)
	var shown := mounted(album, print_, false) if in_folder else sheet(album, print_)
	stand.add_child(shown)
	var low := Transform3D(Basis.from_euler(Vector3(1.22, -0.1, 0)), Vector3(0.17, -0.17, -0.44))
	var near := Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0, 0.0, -0.235))
	item.pose = low
	item.verb = "Open it" if in_folder else "Look closer"
	item.mass = 0.03
	item.on_use = func(_by: Player) -> void:
		item.data.close = not bool(item.data.close)
		var close: bool = item.data.close
		item.pose = near if close else low
		if in_folder:
			item.pose = Transform3D(near.basis, Vector3(0, 0, -0.28)) if close else low
			item.create_tween().tween_property(shown.get_node(^"Cover"), ^"rotation:y", -2.6 if close else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		item.create_tween().tween_property(item, ^"transform", item.pose, 0.18).set_trans(Tween.TRANS_SINE)
		item.verb = ("Close it" if in_folder else "Lower it") if close else ("Open it" if in_folder else "Look closer")
		Sounds.play(item, "page", Vector3.ZERO, -12.0)
		(item.get_parent() as Hands).describe()
	return item


static func _soften(root: Node3D) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
