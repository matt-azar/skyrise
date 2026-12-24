class_name LibHallNewspapers
extends Prop
## Real front pages on sticks. One is taken down to the slope and read there: walking
## keys move over the page, the wheel or E and Q bring it nearer.

const LIST := "res://data/grand_library/hall_papers.json"
const FOLDER := "res://art/grand_library/hall/papers/%s.webp"
const SLOPE := 38.0 ## Degrees from level.
const DESK := Vector3(0, 0.971, 0.311) ## The middle of the slope's face.
const TALL := 0.62 ## The page, in meters.
const NEAR := 0.15
const HINT := "[W] [A] [S] [D]  Move over the page      [E] [Q]  Nearer, farther      [Esc]  Hang it up"

var papers: Array = []
var showing := -1

var _station: PropStation
var _sheet: MeshInstance3D
var _paint: StandardMaterial3D
var _hung: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _page := Vector2.ONE
var _at := Vector2.ZERO ## Where the eyes are over the page, from its middle.
var _away := 0.6
var _whole := 0.6


func _ready() -> void:
	papers = (Building.read_json(LIST) as Dictionary).get("papers", [])
	var step := 2.72 / maxi(papers.size(), 1)
	for i: int in papers.size():
		var paper: Dictionary = papers[i]
		var stick := pivot(Vector3((i - (papers.size() - 1) / 2.0) * step, 1.7, -0.14))
		stick.rotation.y = 0.05 * ((i * 5) % 3 - 1)
		var wide := step * 0.84
		var pieces: Array[Array] = [
			[Ironwork.rod(Vector3(-wide / 2.0 - 0.03, 0, 0), Vector3(wide / 2.0 + 0.05, 0, 0), 0.01, "#8a6238 r0.65", 6), Vector3.ZERO],
			[Ironwork.box(Vector3(wide, 0.45, 0.012), 0.0, "#d3c6a4 r0.95"), Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, -0.225, 0.008))],
			[Ironwork.box(Vector3(wide * 0.96, 0.43, 0.012), 0.0, "#c3b48f r0.95"), Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, -0.22, -0.01))],
		]
		part(Ironwork.join(pieces), Vector3.ZERO, stick)
		var front := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(wide * 0.97, 0.43)
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(FOLDER % (String(paper.id) + "_small")) as Texture2D
		paint.roughness = 0.95
		quad.material = paint
		front.mesh = quad
		front.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		front.transform = Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, -0.225, 0.0155))
		front.visibility_range_end = 16.0
		stick.add_child(front)
		_hung.append(stick)
		_handles.append(handle("Take down %s, %s" % [paper.name, paper.date], Vector3(wide, 0.5, 0.08), Vector3(0, -0.22, 0.14), func(player: Player) -> void: read(i, player), stick))
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.95
	_paint.emission_enabled = true # Small print has to be readable at night.
	_paint.emission_energy_multiplier = 0.16
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_sheet = part(null, Vector3.ZERO)
	_sheet.basis = Basis(Vector3.RIGHT, deg_to_rad(SLOPE - 90.0))
	_sheet.position = DESK + _sheet.basis.z * 0.004
	_sheet.hide()
	_station = station("", HINT, Vector3(0.1, 0.1, 0.1), DESK, DESK + _sheet.basis.z * 0.6, DESK)
	_station.collision_layer = 0 # Only the papers themselves start it.
	_station.field_of_view = 55.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_hang_up)
	words("NEWSPAPERS", 0.075, Vector3(0, 1.855, -0.188), Color("d8b15a"), "serif_bold").visibility_range_end = 14.0
	set_process(false)


func read(i: int, player: Player = null) -> void:
	if _station.in_use():
		return
	showing = i
	var paper: Dictionary = papers[i]
	var picture := load(FOLDER % paper.id) as Texture2D
	_page = Vector2(TALL * picture.get_width() / picture.get_height(), TALL)
	_paint.albedo_texture = picture
	_paint.emission_texture = picture
	var quad := QuadMesh.new()
	quad.size = _page
	quad.material = _paint
	_sheet.mesh = quad
	_sheet.show()
	_hung[i].hide()
	_whole = _page.y * 0.5 / tan(deg_to_rad(27.5)) + 0.02
	_away = _whole
	_at = Vector2.ZERO
	_look()
	sound("page", DESK, -7.0, 0.8)
	Captions.say(self, "%s. %s" % [paper.date, paper.about], 5.0)
	if player != null: # Pictures of it need nobody.
		_station.use(player)
	set_process(true)


func _look() -> void:
	# Leaning in, no more of the table around the page than need be.
	var part_seen := _away / _whole
	var free := _page * 0.5 * (1.0 - part_seen * 0.9)
	_at = _at.clamp(-free, free)
	_station.aim(global_transform * Transform3D(_sheet.basis, _sheet.position + _sheet.basis * Vector3(_at.x, _at.y, _away)))


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	_at += Vector2(stick.x, -stick.y) * delta * _away * 0.9
	if _station.is_held():
		lean(-delta * 0.9)
	elif Input.is_action_pressed(&"extra"):
		lean(delta * 0.9)
	_look()


## Nearer, below 0, or farther.
func lean(by: float) -> void:
	_away = clampf(_away * (1.0 + by), NEAR, _whole)


func _on_pressed(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		if click.button_index == MOUSE_BUTTON_WHEEL_UP:
			lean(-0.12)
		elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			lean(0.12)
	elif event is InputEventMouseMotion:
		var moved := (event as InputEventMouseMotion).screen_relative
		_at += Vector2(moved.x, -moved.y) * _away * 0.0011


func _hang_up() -> void:
	set_process(false)
	_sheet.hide()
	_paint.albedo_texture = null
	_paint.emission_texture = null
	if showing >= 0:
		_hung[showing].show()
	showing = -1
	sound("page", DESK, -10.0, 0.7)
