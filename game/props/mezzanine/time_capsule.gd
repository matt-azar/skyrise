extends Prop
## A time capsule sealed when the building opened. It holds two papers and a
## photograph of this room, taken a moment ago. You are not in it.

const LID := Vector3(0, 0.98, -0.17)
const SHOT := Vector2i(512, 512)

## Where the photograph was taken from, and what it looks at, on the storey.
@export var taken_from := Vector3(9.4, 2.1, -5.6)
@export var looking_at := Vector3(16.4, 0.9, -11.0)

var is_open := false

var _lid: Node3D
var _handle: Interactable
var _photo: Interactable
var _papers: Array[Document] = []
var _print: Node3D
var _image: ImageTexture


func _ready() -> void:
	remember()
	var steel := "#a8aaa4 r0.4 m0.25"
	_lid = pivot(LID)
	rounded(Vector3(0.66, 0.03, 0.34), 0.008, Vector3(0, 0.015, 0.17), steel, _lid)
	box(Vector3(0.42, 0.004, 0.16), Vector3(0, 0.031, 0.17), "#c29a52 r0.4 m0.3", _lid)
	var plate := words("TO BE OPENED\nBY NOBODY BEFORE\n2018", 0.034, Vector3(0, 0.0345, 0.17), Color("2a2216"), "serif_bold", _lid)
	plate.rotation.x = -PI / 2.0
	plate.visibility_range_end = 6.0
	for x: float in [-0.2, 0.2]:
		rounded(Vector3(0.05, 0.05, 0.014), 0.004, Vector3(x, 0.0, 0.347), "#a9854a r0.32 m1", _lid)
	_handle = handle("", Vector3(0.68, 0.07, 0.38), Vector3(0, 0.02, 0.17), func(_player: Player) -> void: _swing(not is_open), _lid)
	for paper: Array in [["mezzanine/capsule_letter", Vector3(-0.17, 0.925, 0.0), 0.12], ["mezzanine/capsule_list", Vector3(0.19, 0.925, 0.01), -0.08]]:
		var sheet := Document.new()
		sheet.name = String(paper[0]).get_slice("/", 1).to_pascal_case()
		sheet.text = paper[0]
		sheet.position = paper[1]
		sheet.rotation.y = paper[2]
		add_child(sheet)
		_papers.append(sheet)
	_print = pivot(Vector3(0.01, 0.932, 0.05))
	_print.rotation.y = 0.3
	_photograph(_print)
	_photo = handle("Take the photograph", Vector3(0.12, 0.03, 0.14), Vector3(0.01, 0.945, 0.05), func(player: Player) -> void:
		var held := Held.new(&"capsule_photo", "Photograph", Vector3(0.1, 0.004, 0.12))
		_photograph(held)
		held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.03, -0.06, -0.24))
		Hands.of(player).take(held)
		sound("page", LID, -10.0)
		Captions.say(self, "The room behind you, from the doorway. The lid is open. The ink is dry.", 6.0))
	_photo.name = "Photo"
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
	if is_open:
		FloorManager.when_complete(_take_picture)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the time capsule" if now else "Open the time capsule"
	_photo.enabled = now
	for paper: Document in _papers:
		paper.enabled = now
	var turn := -1.75 if now else 0.0
	if instant:
		_lid.rotation.x = turn
		return
	if now:
		sound("mezzanine/hiss", LID, -4.0)
		fact("time_capsule")
	else:
		sound("door_close", LID, -14.0, 1.5)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lid, "rotation:x", turn, 0.9)
	if now:
		tween.tween_callback(_take_picture)


## A real picture of the room, as it is with the lid up.
func _take_picture() -> void:
	if DisplayServer.get_name() == "headless": # Tests have nothing to photograph.
		return
	var booth := SubViewport.new()
	booth.size = SHOT
	booth.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(booth)
	var camera := Camera3D.new()
	camera.fov = 62.0
	booth.add_child(camera)
	var floors := FloorManager.containing(self)
	var home := Vector3(0, global_position.y, 0) if floors != null else global_position
	camera.look_at_from_position(home + taken_from, home + looking_at)
	await get_tree().process_frame
	await get_tree().process_frame
	var shot := booth.get_texture().get_image()
	booth.queue_free()
	shot.adjust_bcs(1.25, 1.1, 0.55)
	_image = ImageTexture.create_from_image(shot)
	for old: Node in _print.get_children():
		old.queue_free()
	_photograph(_print)


## A white-bordered print, lying face up.
func _photograph(parent: Node3D) -> void:
	box(Vector3(0.1, 0.0012, 0.12), Vector3(0, 0.0006, 0), "#eee6d2 r0.4", parent)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.35
	paper.albedo_color = Color("d8b890") if _image != null else Color("2a221a")
	paper.albedo_texture = _image
	if _image != null:
		paper.emission_enabled = true
		paper.emission_texture = _image
		paper.emission_energy_multiplier = 0.3
	var quad := QuadMesh.new()
	quad.size = Vector2(0.086, 0.086)
	quad.material = paper
	part(quad, Vector3(0, 0.0016, -0.01), parent).rotation.x = -PI / 2.0
