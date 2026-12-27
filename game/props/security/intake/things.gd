class_name SecurityThings
## Small things on the security floor that can be carried. They are written as
## boxes, like props, or as the name of a "model", in "things" of data/security/<file>.json, and named
## "file/id". Labels on them are in "words".

const Pieces := preload("res://game/props/mall/pieces.gd")
const FOLDER := "res://data/security/"
## Words in a title that set off the metal detector.
const METAL := "key|coin|flashlight|can |can of|tin|spoon|kettle|badge|whistle|clock|watch|lamp|wrench|fork|knife|razor|buckle|bell|thermos|skate|tool|pan|pot|token|medal|scissors|radio|phone|chain|lock"

static var _files: Dictionary[String, Dictionary] = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}


static func file(id: String) -> Dictionary:
	if not _files.has(id):
		_files[id] = Building.read_json(FOLDER + id + ".json")
	return _files[id]


static func spec(id: String) -> Dictionary:
	return (file(id.get_slice("/", 0)).get("things", {}) as Dictionary).get(id.get_slice("/", 1), {})


static func size_of(id: String) -> Vector3:
	return _vector(spec(id).get("size", [0.12, 0.12, 0.12]))


## What it looks like, with the origin at the middle of its underside.
static func model(id: String) -> Node3D:
	var root := Node3D.new()
	var about := spec(id)
	if not _meshes.has(id):
		var whole := String(about.get("model", ""))
		_meshes[id] = weld(about.get("boxes", [])) if whole.is_empty() else Pieces.of(whole, whole) as ArrayMesh
	var shown := MeshInstance3D.new()
	shown.name = "Shown"
	shown.mesh = _meshes[id]
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	shown.visibility_range_end = 16.0
	root.add_child(shown)
	for label: Dictionary in about.get("words", []):
		root.add_child(written(label))
	return root


static func written(about: Dictionary) -> Label3D:
	var label := Label3D.new()
	label.text = about.text
	label.font = Lettering.font(about.get("font", "sign"))
	label.font_size = 64
	label.pixel_size = float(about.height) / 64.0
	label.outline_size = 0
	label.modulate = Color(String(about.get("color", "20262a")))
	label.position = _vector(about.at)
	label.rotation_degrees = _vector(about.get("turn", [0, 0, 0]))
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.visibility_range_end = 7.0
	return label


## Joins boxes written as in data/props into one mesh.
static func weld(boxes: Array) -> ArrayMesh:
	var joined := Office80Weld.new()
	for about: Dictionary in boxes:
		var size := _vector(about.size)
		var paint := Blocks.material(about.material)
		var points := PackedVector2Array()
		var up := size.y / 2.0
		var low := Vector3.ZERO # Shapes drawn from their underside.
		var mesh: Mesh
		match String(about.get("shape", "box")):
			"cylinder":
				mesh = Blocks.cylinder_mesh(size, about.material)
			"sphere":
				mesh = Shapes.sphere(size, paint, int(about.get("sides", 14)))
			"lathe":
				for point: Array in about.points:
					points.append(Vector2(point[0], point[1]))
				mesh = Shapes.lathe(points, paint, int(about.get("sides", 20)))
				low.y = -up
			"prism":
				for point: Array in about.points:
					points.append(Vector2(point[0], point[1]))
				mesh = Shapes.prism(points, size.z, paint)
				low.y = -up
			"tube":
				var path := PackedVector3Array()
				for point: Array in about.points:
					path.append(_vector(point))
				mesh = Shapes.tube(path, float(about.radius), paint, 8)
				low.y = -up
			_:
				var round: float = about.get("radius", 0.0)
				mesh = Blocks.rounded_mesh(size, round, about.material) if round > 0.0 else Blocks.box_mesh(size, about.material)
		var turn := Basis.from_euler(_vector(about.get("turn", [0, 0, 0])) * PI / 180.0)
		joined.place(mesh, Transform3D(turn, _vector(about.at) + Vector3.UP * up + turn * low))
	return joined.done()


## A new one, ready to be taken.
static func held(id: String) -> Held:
	var about := spec(id)
	var made: Held
	match String(about.get("kind", "")):
		"flashlight":
			made = SecurityFlashlight.new()
		"mug":
			made = SecurityMug.new(about.get("mark", ""), about.get("color", "#e8dcc0"))
		_:
			made = Held.new(StringName(id.get_slice("/", 1)), about.title, size_of(id))
			made.add_child(model(id))
			if about.has("pose"):
				var pose: Array = about.pose
				made.pose = Transform3D(Basis.from_euler(Vector3(pose[3], pose[4], pose[5]) * PI / 180.0), Vector3(pose[0], pose[1], pose[2]))
			made.verb = about.get("verb", "")
			if not made.verb.is_empty():
				made.on_use = func(player: Player) -> void: _use(player, made, about)
	made.data["thing"] = id
	if about.has("metal"):
		made.data["metal"] = about.metal
	return made


## Whether the detector would mind it.
static func is_metal(item: Held) -> bool:
	if item == null:
		return false
	if item.data.has("metal"):
		return bool(item.data.metal)
	var title := item.title.to_lower() + " "
	for word: String in METAL.split("|"):
		if word in title:
			return true
	return false


## Each use says the next line. Something eaten or drunk is gone after the last.
static func _use(player: Player, item: Held, about: Dictionary) -> void:
	var lines: Array = about.get("lines", [])
	var used := int(item.data.get("used", 0))
	item.data["used"] = used + 1
	if about.has("sound"):
		Sounds.play(player.camera, about.sound, Vector3(0, -0.1, -0.3), float(about.get("loud", -10.0)), randf_range(0.94, 1.06))
	if not lines.is_empty():
		Captions.say(player, lines[mini(used, lines.size() - 1)] if about.get("gone", false) else lines[used % lines.size()])
	if about.get("gone", false) and used >= lines.size() - 1:
		Hands.of(player).discard()


static func _vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])
