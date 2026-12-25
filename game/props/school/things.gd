class_name SchoolThings
## Small things children leave behind: their shapes, and carrying them.

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func held(id: String, title: String, words: String) -> Held:
	var shape := mesh(id)
	var size := shape.get_aabb().size.max(Vector3.ONE * 0.04)
	var made := Held.new(StringName("school_" + id), title, size)
	Blocks.add_mesh(made, "Mesh", shape, Vector3(0, -shape.get_aabb().position.y, 0))
	made.verb = "Look"
	made.on_use = func(by: Player) -> void: Captions.say(by, words)
	return made


static func mesh(id: String) -> ArrayMesh:
	if not _meshes.has(id):
		var pieces := _pieces(id)
		_meshes[id] = SchoolKit.join(pieces) if pieces.size() > 1 else pieces[0][0]
	return _meshes[id]


## A model from art/models/school_things, with a picture on some.
static func _pieces(id: String) -> Array[Array]:
	if id == "sheet":
		return [[Blocks.box_mesh(Vector3(0.21, 0.002, 0.27), "#f3efe2 r0.9"), SchoolKit.at(0, 0.001, 0)]]
	var made: Array[Array] = [[SchoolKit.shape("things/things", id.to_pascal_case()), Transform3D.IDENTITY]]
	match id:
		"lunchbox":
			made.append([SchoolKit.picture("sign_heron", Vector2(0.115, 0.115)), SchoolKit.at(0, 0.085, 0.0494)])
		"book":
			made.append([SchoolKit.picture("book_0", Vector2(0.15, 0.15)), SchoolKit.at(0.004, 0.0276, 0, Vector3(-PI / 2.0, 0, 0))])
		"pass":
			made.append([SchoolKit.picture("sign_pass", Vector2(0.112, 0.112)), SchoolKit.at(0, 0.18, 0.0074)])
	return made
