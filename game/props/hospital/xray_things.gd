class_name HospitalXrayThings
## The curiosities from the shelf, the cassettes, and films that aren't developed yet:
## all that is carried about in the X-ray rooms, apart from finished films.
##   hospital_xray_thing:clock    something from the shelf or one of the ten boxes
##   hospital_xray_cassette       data "film" is {} if new, or {"id", "look"} once exposed
##   hospital_xray_sheet          a film in the dark, with the same "film"

const DATA := "res://data/hospital/xray_things.json"
const THING := "hospital_xray_thing:"
const CASSETTE := "hospital_xray_cassette"
const SHEET := "hospital_xray_sheet"
## What shaking tells you: a sound, and words.
const SHAKES: Dictionary[String, Array] = {
	"clock": ["tock", "It ticks a little faster, to be polite."], "box": ["rattle", "Something in it. And something in that."], "bear": ["growl", "He objects."],
	"violin": ["tinkle", "Something small rolls over and goes back to sleep."], "loaf": ["drop", "Heavy, for bread."], "musicbox": ["notes", "Six notes get out."],
	"ship": ["lift", "Weather, for the ship."], "suitcase": ["rattle", "Somebody packed in a hurry and a good mood."], "radio": ["tinkle", "Glass, and a small scrape, as of a chair."],
	"pineapple": ["drop", "Not ripe. Or not finished."], "dollhouse": ["rattle", "Everybody in there holds on to something."], "tower": ["ding", "Far inside, an elevator arrives."],
	"watch": ["tock", "Ticking. In a hurry."], "bulb": ["rustle", "Almost nothing. A very thin rattle."], "keys": ["jingle", "Jingling."], "glasses": ["clip", "A light, folding sort of clack."], "scissors": ["clip", "Snip."],
	"harmonica": ["reed", "A chord, by accident."], "shell": ["sea", "The tide."], "corkscrew": ["drop", "One thing, long, rolling in a circle."], "top": ["growl", "A hum that takes a while to stop."], "padlock": ["relay", "One heavy lump."],
}

static var _data: Dictionary = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}


static func info(id: String) -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA).things
	return _data.get(id, {})


static func size_of(id: String) -> Vector3:
	var size: Array = info(id).size
	return Vector3(size[0], size[1], size[2])


## What it looks like, standing on the origin and facing +Z.
static func model(id: String) -> Node3D:
	var root := Node3D.new()
	var about := info(id)
	if not _meshes.has(id):
		_meshes[id] = SecurityThings.weld(about.get("boxes", []))
	var shown := MeshInstance3D.new()
	shown.mesh = _meshes[id]
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	shown.visibility_range_end = 18.0
	root.add_child(shown)
	for label: Dictionary in about.get("words", []):
		root.add_child(SecurityThings.written(label))
	return root


static func shake(from: Node3D, id: String, at := Vector3.ZERO) -> void:
	var how := SHAKES[id]
	Sounds.play(from, "hospital_xray_" + String(how[0]), at, -6.0, randf_range(0.95, 1.05))
	Captions.say(from, String(how[1]))


## Makes anything these rooms can hold from what `write` returned, or null.
static func make(saved: Dictionary) -> Held:
	var id := String(saved.get("id", ""))
	if id.begins_with(THING):
		return thing(id.trim_prefix(THING))
	if id == CASSETTE:
		return cassette(saved.get("film", {}))
	if id == SHEET:
		return sheet(saved.get("film", {}))
	if id.begins_with("hospital_film:"):
		return HospitalXrayFilm.held(id.trim_prefix("hospital_film:"), saved.get("look", {}))
	if id.begins_with("hospital_"):
		return HospitalThings.make(id)
	return null


## Enough to make it again, or nothing for things from other floors.
static func write(item: Held) -> Dictionary:
	if item == null or not String(item.id).begins_with("hospital_"):
		return {}
	return {"id": String(item.id), "film": item.data.get("film", {}), "look": item.data.get("look", {})}


static func thing(id: String) -> Held:
	var size := size_of(id)
	var made := Held.new(StringName(THING + id), String(info(id).title), size)
	made.add_child(model(id))
	var far := maxf(size.y, size.x)
	made.pose = Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.10 + far * 0.45, -0.17 - size.y * 0.55, -0.42 - far * 0.55))
	made.verb = "Shake it"
	made.on_use = func(player: Player) -> void: shake(player.camera, id, Vector3(0.1, -0.2, -0.4))
	made.mass = 0.8
	return made


## A steel cassette, 0.32 by 0.39 m, standing on its long side's end, facing +Z.
static func cassette_model(film: Dictionary) -> Node3D:
	var root := Node3D.new()
	_add(root, Blocks.rounded_mesh(Vector3(0.32, 0.39, 0.014), 0.006, "#b9bcbc r0.28 m0.85"), Vector3(0, 0.195, 0))
	_add(root, Blocks.box_mesh(Vector3(0.285, 0.355, 0.016), "#221d1a r0.6"), Vector3(0, 0.195, 0))
	for side: float in [-1.0, 1.0]:
		_add(root, Blocks.rounded_mesh(Vector3(0.05, 0.02, 0.006), 0.002, "#17307f r0.22"), Vector3(side * 0.08, 0.35, -0.009))
	_add(root, Blocks.box_mesh(Vector3(0.12, 0.034, 0.001), "#ece4cc r0.9" if film.is_empty() else "#d8a04c r0.8"), Vector3(0, 0.05, 0.0086))
	var label := Label3D.new()
	label.text = "NEW" if film.is_empty() else HospitalXrayFilm.title(film.id).get_slice(",", 0).to_upper().left(20)
	label.font = Lettering.font("typed")
	label.font_size = 48
	label.pixel_size = 0.012 / 48.0
	label.outline_size = 0
	label.modulate = Color("2a2420")
	label.double_sided = false
	label.position = Vector3(0, 0.05, 0.0095)
	root.add_child(label)
	return root


static func cassette(film: Dictionary) -> Held:
	var made := Held.new(CASSETTE, "Cassette, new film" if film.is_empty() else "Exposed cassette, " + HospitalXrayFilm.title(film.id), Vector3(0.32, 0.39, 0.02))
	made.data["film"] = film
	made.add_child(cassette_model(film))
	made.pose = Transform3D(Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, -0.15), Vector3(0.24, -0.42, -0.6))
	made.mass = 1.2
	return made


static func sheet(film: Dictionary) -> Held:
	var made := Held.new(SHEET, "Film, not developed yet", Vector3(0.28, 0.01, 0.35))
	made.data["film"] = film
	var picture := HospitalXrayFilm.sheet(String(film.get("id", "")), 0.28, {"developed": 0.0, "fog": 0.0}, 0.3)
	picture.name = "Picture"
	(picture.material_override as ShaderMaterial).set_shader_parameter(&"tint", Color(0.85, 0.42, 0.36))
	picture.rotation.x = -PI / 2.0
	picture.position.y = 0.002
	made.add_child(picture)
	made.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.2, -0.22, -0.55))
	return made


static func film_of(item: Held) -> Dictionary:
	return item.data.get("film", {}) if item != null else {}


static func _add(parent: Node3D, mesh: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
