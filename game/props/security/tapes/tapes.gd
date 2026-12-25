class_name SecurityTapes
## The security floor's reels: one for each floor of the building, a few for
## floors it doesn't have, and whatever the splicing bench makes.
##
## A reel is a `Held` whose data has `tape` (its id), `at` (seconds into the
## night), `erased` and `label` (words punched by hand).

const NIGHT := 28800.0 # Seconds on a reel: 10 in the evening to 6.
const LINES := "res://data/security/tapes.json"
const SIZE := Vector3(0.26, 0.27, 0.05)
const RACKS := &"security_tape_racks"
const MACHINES := &"security_tape_machines" # Things with tape_inside().
const TINTS: Array[String] = ["#2f5a4c r0.4", "#5a6b45 r0.4", "#6f4a2a r0.4", "#33506b r0.4", "#6f2d22 r0.4", "#4b4a5c r0.4"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(LINES)
	return _data


## The floors with cameras, lowest first, then the elevator. Each has id, number and name.
static func floors(node: Node) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var net := SecurityNet.of(node)
	var seen := {}
	for camera: Dictionary in net.cameras if net != null else Cctv.all():
		var id: String = camera.floor
		if seen.has(id):
			continue
		seen[id] = true
		if id == "elevator":
			made.append({"id": id, "number": "E", "name": "Elevator car"})
		else:
			var stop := Building.stop_at(int(camera.level))
			made.append({"id": id, "number": String(stop.label), "name": Visited.name_of(stop)})
	return made


static func lost() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	made.assign(data().lost)
	return made


## Number and name of any reel.
static func about(node: Node, id: String) -> Dictionary:
	if id.begins_with("splice:"):
		return {"id": id, "number": "+", "name": "Splice"}
	for entry: Dictionary in floors(node) + lost():
		if entry.id == id:
			return entry
	return {"id": id, "number": "?", "name": "Unknown"}


## Indexes into the net's cameras for the floors on a reel. None for the old cameras.
static func cameras(node: Node, id: String) -> Array[int]:
	var found: Array[int] = []
	var wanted := id.trim_prefix("splice:").split("+")
	var net := SecurityNet.of(node)
	if net != null:
		for i: int in net.cameras.size():
			if net.cameras[i].floor in wanted:
				found.append(i)
	return found


static func id_of(held: Held) -> String:
	return String(held.data.get("tape", "")) if held != null else ""


static func held(node: Node, id: String, state: Dictionary = {}) -> Held:
	var entry := about(node, id)
	var made := Held.new(StringName("security_tape:" + id), "Tape %s, %s" % [entry.number, entry.name], SIZE)
	made.data = {"tape": id, "at": float(state.get("at", 0.0)), "erased": bool(state.get("erased", false)), "label": String(state.get("label", ""))}
	made.pose = Transform3D(Basis.from_euler(Vector3(-0.15, -0.25, 0.04)), Vector3(0.23, -0.38, -0.55))
	made.add_child(reel(entry, made.data.label))
	made.mass = 0.8
	return made


## The words on a reel after a strip has been punched for it.
static func relabel(node: Node, tape: Held, words: String) -> void:
	tape.data["label"] = words
	for old: Node in tape.get_children():
		tape.remove_child(old)
		old.queue_free()
	tape.add_child(reel(about(node, id_of(tape)), words))
	Blocks.light_from_probes(tape)


## What to keep of a reel in a save.
static func state_of(tape: Held) -> Dictionary:
	return tape.data.duplicate() if tape != null else {}


## A reel in its box, seen from the front, standing on its edge.
static func reel(entry: Dictionary, label := "") -> Node3D:
	var made := Node3D.new()
	made.name = "Reel"
	var case := MeshInstance3D.new()
	case.mesh = Blocks.rounded_mesh(SIZE, 0.012, TINTS[absi(String(entry.id).hash()) % TINTS.size()])
	case.position.y = SIZE.y / 2.0
	made.add_child(case)
	var paper := MeshInstance3D.new()
	paper.mesh = Blocks.box_mesh(Vector3(0.21, 0.15, 0.002), "#e8e2cc r0.8")
	paper.position = Vector3(0, 0.155, SIZE.z / 2.0)
	made.add_child(paper)
	_words(made, String(entry.number), 0.085, Vector3(0, 0.178, SIZE.z / 2.0 + 0.0018), "sign", Color("26241f"))
	var title := _words(made, String(entry.name).to_upper(), 0.018, Vector3(0, 0.108, SIZE.z / 2.0 + 0.0018), "typed", Color("26241f"))
	title.width = 0.19 / title.pixel_size
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not label.is_empty():
		var strip := MeshInstance3D.new()
		strip.mesh = Blocks.box_mesh(Vector3(0.02 + label.length() * 0.0125, 0.024, 0.002), "#7a2a22 r0.35")
		strip.position = Vector3(0, 0.045, SIZE.z / 2.0 + 0.001)
		strip.rotation.z = 0.02
		made.add_child(strip)
		_words(made, label, 0.02, Vector3(0, 0.045, SIZE.z / 2.0 + 0.003), "terminal", Color("f4efe2")).rotation.z = 0.02
	for part: Node in made.get_children():
		(part as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		(part as GeometryInstance3D).visibility_range_end = 13.0
	return made


static func _words(parent: Node3D, text: String, height: float, at: Vector3, font: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = height / 64.0
	label.modulate = color
	label.position = at
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(label)
	return label


## Every reel that is in a machine or in the player's hands.
static func out(node: Node) -> Array[String]:
	var found: Array[String] = [id_of(Hands.carried(node))]
	for machine: Node in node.get_tree().get_nodes_in_group(MACHINES):
		found.append(String(machine.call(&"tape_inside")))
	return found
