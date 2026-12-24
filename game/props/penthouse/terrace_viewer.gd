extends PenthouseTerraceProp
## A tower viewer that takes dimes. One buys three minutes: the shutter lifts,
## the clockwork runs, and then it drops again.

const SECONDS := 180.0
const HEAD := Vector3(0, 1.42, 0)
const SHARP := 15.0 # Degrees of picture, against a player's usual 75.

var _left := 0.0
var _shut := 1.0
var _turn := Vector2(0.75, -0.06) # Radians across and up.
var _head: Node3D
var _station: PropStation
var _overlay: MeshInstance3D
var _ticking: AudioStreamPlayer3D
var _needle: Node3D


func _ready() -> void:
	_head = pivot(HEAD)
	var body := lathe([Vector2(0, -0.17), Vector2(0.09, -0.165), Vector2(0.135, -0.1), Vector2(0.15, 0), Vector2(0.135, 0.1), Vector2(0.09, 0.165), Vector2(0, 0.17)], Vector3.ZERO, "#20332d r0.35 m0.4", _head)
	body.scale = Vector3(1.0, 1.0, 1.25)
	for side: float in [-1.0, 1.0]: # Lenses toward the city, eyepieces toward the deck.
		var lens := lathe([Vector2(0.03, 0), Vector2(0.052, 0.01), Vector2(0.056, 0.17), Vector2(0.062, 0.175), Vector2(0.062, 0.2), Vector2(0.05, 0.2), Vector2(0.046, 0.185), Vector2(0, 0.185)], Vector3(side * 0.068, 0.02, 0.07), "pent_brass", _head)
		lens.rotation.x = PI / 2.0
		cylinder(0.046, 0.004, Vector3(side * 0.068, 0.02, 0.262), "#0a1418 r0.05 m0.3", _head).rotation.x = PI / 2.0
		var eyepiece := lathe([Vector2(0.034, 0), Vector2(0.036, 0.09), Vector2(0.044, 0.1), Vector2(0.044, 0.13), Vector2(0.02, 0.13), Vector2(0.018, 0.11), Vector2(0, 0.11)], Vector3(side * 0.034, 0.02, -0.12), "#15120f r0.6", _head)
		eyepiece.rotation.x = -PI / 2.0
		tube([Vector3(side * 0.15, -0.02, 0), Vector3(side * 0.22, -0.03, -0.05), Vector3(side * 0.225, -0.05, -0.14)], 0.011, "pent_brass", _head)
	words("10¢", 0.036, Vector3(0, -0.06, -0.186), Color("d8b468"), "deco", _head).rotation.y = PI
	_needle = pivot(Vector3(0, 0.1, -0.155), _head)
	box(Vector3(0.004, 0.03, 0.003), Vector3(0, 0.012, -0.012), "#b03020 r0.5", _needle)
	cylinder(0.026, 0.01, Vector3(0, 0.1, -0.155), "#efe6d0 r0.4", _head).rotation.x = PI / 2.0
	_ticking = loop("loop_penthouse_terrace_clockwork", HEAD, -13.0, 9.0)
	_overlay = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var glass := shaded("eyepiece")
	glass.render_priority = 100
	card.material = glass
	_overlay.mesh = card
	_overlay.extra_cull_margin = 16384.0
	_overlay.hide()
	add_child(_overlay)
	_station = station("Look through the viewer", "", Vector3(0.4, 0.5, 0.45), HEAD, HEAD + Vector3(0, 0.02, 0.3), HEAD + Vector3(0, 0, 3))
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void: _overlay.hide())
	_station.pressed.connect(_on_pressed)
	_point()


func _on_began() -> void:
	_station.field_of_view = SHARP
	_describe()
	# Not until the eye is at the glass.
	await get_tree().create_timer(Player.STATION_SECONDS * 0.8, false).timeout
	if _station.in_use():
		_overlay.show()


func _describe() -> void:
	_station.say_hint("[W] [A] [S] [D]  Look" if _left > 0.0 else "[Space]  Put in a dime")


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn += (event as InputEventMouseMotion).screen_relative * -Player.MOUSE_RADIANS * Settings.mouse_sensitivity * 0.28
	elif event.is_action_pressed(&"fire") and _station.is_held() and _left <= 0.0:
		_left = SECONDS
		sound("penthouse_terrace_coin", HEAD, -4.0)
		_ticking.play()
		_describe()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		_needle.rotation.z = -TAU * _left / SECONDS
		if _left <= 0.0:
			_ticking.stop()
			sound("door_close", HEAD, -10.0, 1.9)
			_describe()
	if not _station.in_use():
		return
	_shut = move_toward(_shut, 0.0 if _left > 0.0 and _overlay.visible else 1.0, delta * 3.5)
	((_overlay.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"shut", _shut)
	var stick := _station.stick()
	_turn += Vector2(-stick.x, -stick.y) * delta * 0.24
	_turn = _turn.clamp(Vector2(-1.25, -0.8), Vector2(1.25, 0.3))
	_point()


func _point() -> void:
	_head.basis = Basis.from_euler(Vector3(-_turn.y, _turn.x, 0))
	# Past the parapet, where the lenses are.
	var way := _head.basis * Vector3.BACK
	_station.aim(global_transform * Transform3D(Basis.looking_at(way), HEAD + way * 0.5))


func seconds_left() -> float:
	return _left
