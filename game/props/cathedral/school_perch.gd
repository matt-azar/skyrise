class_name CathedralSchoolPerch
extends Prop
## Tolliver's folding chair above the nave, with tea in a flask and a pair of
## opera glasses that find whatever is worth finding.

const CRATE := Vector3(0.52, 0.40, -0.02)
const EYE := Vector3(0.8, 1.5, 1.28)
const HINT := "Look about      [W] [S]  Nearer or farther      [Esc]  Put them down"
const CLOSE := 7.0
const FAR := 30.0
## Things to see: which words, where they are from the prop, and how near the middle counts.
const SIGHTS: Array[Array] = [["rose", Vector3(-16.05, 1.6, 4.2), 7.0], ["organ", Vector3(-12.5, -2.6, 4.2), 7.0], ["east", Vector3(23.9, -1.5, 4.2), 5.0], ["altar", Vector3(21.8, -8.3, 4.2), 3.5], ["boss", Vector3(0.15, 4.3, 4.2), 8.0], ["gallery", Vector3(4.0, -3.4, 9.4), 6.0], ["windows", Vector3(0.15, 2.0, 7.4), 7.0]]

var cups := 3

var _station: PropStation
var _look := Vector2.ZERO
var _zoom := 17.0
var _seen := ""
var _glasses: Node3D


func _ready() -> void:
	var red := "#7d1d2a r0.4"
	var steel := "#a9adb2 r0.3 m0.9"
	part(Ironwork.join([[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.044, 0.01), Vector2(0.044, 0.2), Vector2(0.034, 0.225), Vector2(0.034, 0.24), Vector2(0, 0.24)]), Blocks.material(red), 18), Vector3.ZERO], [Shapes.lathe(PackedVector2Array([Vector2(0, 0.235), Vector2(0.038, 0.235), Vector2(0.034, 0.295), Vector2(0, 0.298)]), Blocks.material(steel), 18), Vector3.ZERO]]), CRATE + Vector3(-0.1, 0, -0.07))
	handle("Pour some tea", Vector3(0.12, 0.32, 0.12), CRATE + Vector3(-0.1, 0.16, -0.07), func(player: Player) -> void: _pour(player))
	_glasses = pivot(CRATE + Vector3(0.09, 0.03, 0.07))
	_glasses.rotation.y = 0.5
	var brass := "#a8843f r0.32 m0.9"
	var pieces: Array[Array] = [[Ironwork.rod(Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), 0.006, brass), Vector3.ZERO]]
	for x: float in [-0.03, 0.03]:
		pieces.append([Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.019, 0), Vector2(0.019, 0.012), Vector2(0.014, 0.02), Vector2(0.015, 0.05), Vector2(0.024, 0.075), Vector2(0.026, 0.09), Vector2(0, 0.088)]), Blocks.material("#1c1f2a r0.45"), 14), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0, -0.045))])
	part(Ironwork.join(pieces), Vector3.ZERO, _glasses)
	var note := Document.new()
	note.text = "cathedral_school/perch"
	note.position = CRATE + Vector3(-0.02, 0.003, 0.09)
	note.rotation.y = 0.15
	add_child(note)
	_station = station("Look through the glasses", HINT, Vector3(0.18, 0.1, 0.16), _glasses.position, EYE, EYE + Vector3(-0.6, -0.35, 1.0))
	_station.began.connect(func() -> void:
		_look = Vector2(2.2, -0.32)
		_seen = ""
		_glasses.visible = false
		set_process(true))
	_station.finished.connect(func() -> void:
		_glasses.visible = true
		set_process(false))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			_turn(-motion.screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity * _zoom / 50.0))
	set_process(false)


func _turn(by: Vector2) -> void:
	# From the north side, so never back into the wall.
	_look = Vector2(clampf(_look.x + by.x, 1.62, 4.66), clampf(_look.y + by.y, -1.1, 0.95))


## Points the glasses at one of SIGHTS.
func aim_at(id: String) -> void:
	for sight: Array in SIGHTS:
		if sight[0] == id:
			var way := ((sight[1] as Vector3) - EYE).normalized()
			_look = Vector2(fposmod(atan2(-way.x, -way.z), TAU), asin(way.y))


func _process(delta: float) -> void:
	var stick := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up") + Vector2(-_station.stick().x, 0)
	_turn(stick * delta * _zoom / 25.0)
	_zoom = clampf(_zoom + _station.stick().y * delta * 14.0, CLOSE, FAR)
	_station.field_of_view = _zoom
	var turned := Basis.from_euler(Vector3(_look.y, _look.x, 0))
	_station.aim(global_transform * Transform3D(turned, EYE))
	for sight: Array in SIGHTS:
		var away := rad_to_deg((turned * Vector3.FORWARD).angle_to((sight[1] as Vector3) - EYE))
		if away < float(sight[2]) and _seen != sight[0]:
			_seen = sight[0]
			Captions.say(self, CathedralSchoolKit.words().sights[_seen], 5.0)


func _pour(player: Player) -> void:
	if cups == 0:
		Captions.say(self, "Empty, and still warm.")
		return
	cups -= 1
	sound("cathedral_school_pour", CRATE, -8.0, 1.2)
	var cup := Held.new(&"tea", "Cup of tea", Vector3(0.08, 0.06, 0.08))
	cup.verb = "Drink"
	var mesh := MeshInstance3D.new()
	mesh.mesh = Ironwork.join([[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.038, 0.058), Vector2(0.035, 0.058), Vector2(0.028, 0.006), Vector2(0, 0.006)]), Blocks.material("#a9adb2 r0.3 m0.9"), 18), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0.034, 0.047), Vector2(0, 0.0475)]), Blocks.material("#6b3a1a r0.1"), 18), Vector3.ZERO]])
	cup.add_child(mesh)
	cup.on_use = func(drinker: Player) -> void:
		Sounds.play(drinker, "cathedral_school_sip", Vector3.UP * 1.6, -8.0)
		Captions.say(drinker, CathedralSchoolKit.words().tea, 4.0)
		Hands.of(drinker).discard()
	Hands.of(player).take(cup)
