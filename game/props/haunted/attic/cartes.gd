class_name HauntedCartes
extends HauntedAtticProp
## Mr. Finch's wall of sitters. While nobody looks, one of them has company, or
## has gone out. The big frame is for his one honest picture.

const COLUMNS := 8
const ROWS := 3
const CARD := Vector2(0.16, 0.256)
const STEP := Vector2(0.196, 0.31)
const MIDDLE := Vector3(-0.35, 1.72, 0.03)
const FRAME := Vector3(0.86, 1.72, 0.03)
const LINES: Array[String] = [
	"A gentleman who paid in advance.", "He was told to think of something sad. He was already.", "He asked for his good side. This is the other one.", "She was told to look at the bird.",
	"She came about her sister. Her sister came too.", "She blinked. He painted the eyes in.", "He held still for nine minutes and has not stopped.", "She would like it known that this was her husband's idea.",
	"He is thirty-four now. He was, at any rate.", "He forgave Mr. Finch. It is on the back.", "This sitter was no trouble at all.", "One of them came back for the picture. The other came with it.",
	"The drum was a mistake.", "He had never sat on a chair that high before.", "They built the scaffold. None of them fell.", "The smoke is real. Everything else is retouched.",
	"He sat the first time he was asked. Nobody else ever did.", "The lake is canvas. So was the sky.", "She asked who the man behind the camera was. There was only Mr. Finch.", "He played kings. He did not pay.",
	"She outlived the photographer, the studio and the block.", "The horse was borrowed from this attic.", "Married on the Saturday. Photographed on the Monday, to be safe.", "They came to complain, and stayed for a picture.",
]

var odd := -1 ## The card that is not as it was.

var _odd: MeshInstance3D
var _portrait: Node3D


func _ready() -> void:
	remember()
	_wall("cartes.webp", range(COLUMNS * ROWS))
	_odd = MeshInstance3D.new()
	add_child(_odd)
	_portrait = pivot(FRAME)
	_empty_frame()
	handle("Look at the sitters", Vector3(COLUMNS * STEP.x, ROWS * STEP.y, 0.06), MIDDLE, _look)
	handle("Look in the big frame", Vector3(0.6, 0.72, 0.06), FRAME, func(_by: Player) -> void:
		var at_home := house()
		Captions.say(self, "Mr. A. Finch, by himself. The only one he signed." if at_home != null and at_home.is_rested("finch")
				else "An empty frame. The label says: “An honest one.”"))
	HauntedHouse.behind_back(self, 26.0, MIDDLE, _change)
	var at_home := house()
	if at_home != null:
		at_home.restored.connect(_empty_frame)
		at_home.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"rested" and about.get("spirit", "") == "finch":
				_empty_frame())


func _place(i: int) -> Vector3:
	return MIDDLE + Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * STEP.x, ((ROWS - 1) / 2.0 - i / COLUMNS) * STEP.y, 0)


## Cards from one of the two sheets, as one mesh.
func _wall(file: String, which: Array, lift := 0.0) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for i: int in which:
		var lean := Basis(Vector3.BACK, sin(i * 12.7) * 0.035)
		var cell := Vector2(i % COLUMNS, i / COLUMNS) / Vector2(COLUMNS, ROWS)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)] as Array[Vector2]:
			tool.set_uv(cell + corner / Vector2(COLUMNS, ROWS))
			tool.add_vertex(_place(i) + lean * Vector3((corner.x - 0.5) * CARD.x, (0.5 - corner.y) * CARD.y, lift))
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(ART + file) as Texture2D
	material.roughness = 0.6
	tool.set_material(material)
	return part(tool.commit(), Vector3.ZERO)


func _change() -> void:
	var at_home := house()
	if at_home == null or not is_near(12.0) or at_home.is_at_peace():
		return
	set_odd(randi() % (COLUMNS * ROWS))


func set_odd(which: int) -> void:
	odd = which
	_odd.queue_free()
	_odd = _wall("changed.webp", [odd], 0.002) if odd >= 0 else MeshInstance3D.new()
	if odd < 0:
		add_child(_odd)


## Which card the player looks at decides what there is to say about it.
func _look(by: Player) -> void:
	var from := to_local(by.camera.global_position)
	var way := global_basis.inverse() * -by.camera.global_basis.z
	var at := from + way * ((MIDDLE.z - from.z) / minf(way.z, -0.01))
	var column := clampi(roundi((at.x - MIDDLE.x) / STEP.x + (COLUMNS - 1) / 2.0), 0, COLUMNS - 1)
	var row := clampi(roundi((MIDDLE.y - at.y) / STEP.y + (ROWS - 1) / 2.0), 0, ROWS - 1)
	var i := row * COLUMNS + column
	if i == odd:
		Captions.say(self, "The studio, empty. The sitter has gone out." if i % 6 == 5 else "There is somebody with them. There was not, before.")
	else:
		Captions.say(self, LINES[i])


func _empty_frame() -> void:
	for old: Node in _portrait.get_children():
		_portrait.remove_child(old)
		old.queue_free()
	var room := get_tree().get_first_node_in_group(HauntedDarkroom.GROUP) as HauntedDarkroom
	var picture := String(room.memory.get("honest", "")) if room != null else ""
	var at_home := house()
	if picture.is_empty() or at_home == null or not at_home.is_rested("finch"):
		sheet(Vector2(0.48, 0.36), paint(Color("241b14")), Vector3(0, 0.08, 0.004), _portrait)
	else:
		sheet(Vector2(0.48, 0.36), HauntedFilm.face(picture, 0.1), Vector3(0, 0.08, 0.004), _portrait)
		words("A. Finch", 0.05, Vector3(0.13, -0.15, 0.006), Color("3a2a20"), "script", _portrait)


func capture() -> Variant:
	return odd


func restore(state: Variant) -> void:
	set_odd(int(state))
