class_name WhiteRoomPackets
extends Prop
## Shelves of food in every kind of box and tin. Everything holds the same pale
## blue paste.

## Name, words for the item, whether it is a tin, and its size.
const KINDS: Array[Array] = [
	["Cereal", "Cereal box", false, Vector3(0.19, 0.29, 0.07)], ["Soup", "Soup tin", true, Vector3(0.085, 0.12, 0.085)],
	["Coffee", "Coffee tin", true, Vector3(0.11, 0.15, 0.11)], ["Beans", "Tin of beans", true, Vector3(0.085, 0.12, 0.085)],
	["Peaches", "Tin of peaches", true, Vector3(0.11, 0.13, 0.11)], ["Supper", "Supper box", false, Vector3(0.24, 0.2, 0.06)],
]
const TASTE: Dictionary[String, String] = {
	"Cereal": "Smooth, pale and warm. It is crunchy the way a word is crunchy.",
	"Soup": "The same paste. It is standing up by itself.",
	"Coffee": "The same paste. You feel slightly more awake, to be fair.",
	"Beans": "The same paste. One bean's worth of thought went into this.",
	"Peaches": "The same paste. It is not pears.",
	"Supper": "The same paste, and quite filling.",
}
const BITES := 3
const WIDTH := 2.3
const SHELVES: Array[float] = [0.46, 0.92, 1.38]

static var _faces: Array[Mesh] = []


func _ready() -> void:
	var all := Node3D.new()
	add_child(all)
	for i: int in KINDS.size():
		var size: Vector3 = KINDS[i][3]
		var half := i % 2
		var middle := Vector3((half - 0.5) * WIDTH / 2.0, SHELVES[2 - i / 2], 0)
		var across := floori((WIDTH / 2.0 - 0.06) / (size.x + 0.012))
		for x: int in across:
			for z: int in 2:
				var piece := _packet(i)
				piece.position = middle + Vector3((x - (across - 1) / 2.0) * (size.x + 0.012), 0.0, 0.09 - z * (size.z + 0.02))
				all.add_child(piece)
		handle("Take a " + String(KINDS[i][1]).to_lower(), Vector3(WIDTH / 2.0 - 0.02, 0.34, 0.3), middle + Vector3(0, 0.17, 0.03), func(player: Player) -> void:
			sound("click", middle, -20.0, 0.7)
			Hands.of(player).take(hold(i))).name = KINDS[i][0]
	part(WhiteRoomKit.join(all), Vector3.ZERO)


## The packet standing on its own middle, with its label to the front.
static func _packet(i: int) -> Node3D:
	var size: Vector3 = KINDS[i][3]
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var back: String = ["#d9a33c r0.8", "#b8432f r0.5", "#4a342a r0.5", "#4f7a5c r0.5", "#e08a5c r0.5", "#3f5f86 r0.8"][i]
	if KINDS[i][2]:
		body.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(size.x / 2.0, 0), Vector2(size.x / 2.0, size.y), Vector2(size.x / 2.0 - 0.004, size.y), Vector2(size.x / 2.0 - 0.005, size.y - 0.004), Vector2(0, size.y - 0.004)]),
				Blocks.material("#b9c2c6 r0.35 m0.6"), 20)
	else:
		body.mesh = Blocks.box_mesh(size, back)
		body.position.y = size.y / 2.0
	root.add_child(body)
	var label := MeshInstance3D.new()
	label.mesh = _face(i)
	root.add_child(label)
	return root


## The label, bent around a tin or flat on a box. All share one picture.
static func _face(i: int) -> Mesh:
	if _faces.is_empty():
		_faces.resize(KINDS.size())
	if _faces[i] != null:
		return _faces[i]
	var size: Vector3 = KINDS[i][3]
	var tin: bool = KINDS[i][2]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(WhiteRoomKit.picture("labels", 0.1))
	var steps := 10 if tin else 1
	var low := 0.008 if tin else 0.0
	for k: int in steps + 1:
		var share := float(k) / steps
		var angle := (share - 0.5) * 2.4
		var at := Vector3(sin(angle), 0, cos(angle)) * (size.x / 2.0 + 0.0006) if tin else Vector3((share - 0.5) * size.x, 0, size.z / 2.0 + 0.0006)
		tool.set_normal(Vector3(sin(angle), 0, cos(angle)) if tin else Vector3.BACK)
		for up: int in 2:
			tool.set_uv(Vector2((i + share) / KINDS.size(), 1.0 - up))
			tool.add_vertex(at + Vector3.UP * lerpf(low, size.y - low, up))
	for k: int in steps:
		for corner: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(k * 2 + corner)
	_faces[i] = tool.commit()
	return _faces[i]


static func hold(i: int) -> Held:
	var size: Vector3 = KINDS[i][3]
	var item := Held.new(StringName("paste:" + String(KINDS[i][0]).to_lower()), KINDS[i][1], size)
	item.add_child(_packet(i))
	item.pose = Transform3D(Basis(Vector3.UP, -0.25) * Basis(Vector3.RIGHT, 0.12), Vector3(0.2, -0.24 - size.y * 0.55, -0.5))
	item.data["left"] = BITES
	item.verb = "Open"
	item.on_use = func(player: Player) -> void: _use(player, i)
	return item


static func _use(player: Player, i: int) -> void:
	var item := Hands.of(player).item
	var size: Vector3 = KINDS[i][3]
	if item.verb == "Open":
		var paste := MeshInstance3D.new()
		paste.name = "Paste"
		var flat := Vector3(size.x * 0.93, 0.008, size.z * 0.9)
		paste.mesh = Blocks.cylinder_mesh(flat, WhiteRoomKit.PASTE + " g0.12") if KINDS[i][2] else Blocks.box_mesh(flat, WhiteRoomKit.PASTE + " g0.12")
		paste.position.y = size.y
		item.add_child(paste)
		item.pose = Transform3D(Basis(Vector3.UP, -0.25) * Basis(Vector3.RIGHT, 0.55), Vector3(0.16, -0.2 - size.y * 0.6, -0.46))
		item.transform = item.pose
		item.verb = "Eat some"
		Sounds.play(player.camera, "bowling_bar_tin" if KINDS[i][2] else "rustle", Vector3.ZERO, -10.0)
		Captions.say(player, "It is full to the top with pale blue paste.", 3.5)
	else:
		item.data["left"] = int(item.data["left"]) - 1
		Sounds.play(player.camera, "white_room_behind_paste", Vector3.ZERO, -8.0)
		var paste := item.get_node(^"Paste") as MeshInstance3D
		paste.position.y -= 0.012
		paste.scale = Vector3.ONE * (0.98 if int(item.data["left"]) > 0 else 0.0001)
		if int(item.data["left"]) == BITES - 1:
			Captions.say(player, TASTE[KINDS[i][0]], 4.0)
			var room := WhiteRoom.of(player)
			if room != null:
				room.tell(&"ate", {"what": "paste"})
		elif int(item.data["left"]) <= 0:
			Captions.say(player, "Empty. The inside is painted with a picture of more.", 3.5)
			item.title = "Empty " + String(KINDS[i][1]).to_lower()
			item.verb = ""
			item.on_use = Callable()
	Hands.of(player).describe()
