extends PenthouseTerraceProp
## A mechanical bird in a brass cage. Wind it up and it sings what it knows.

const PERCH := Vector3(0, 1.42, 0)
const KEY := Vector3(0, 1.14, 0.17)
const SONG_SECONDS := 10.4

var _bird: Node3D
var _head: Node3D
var _beak: Node3D
var _tail: Node3D
var _wings: Array[Node3D] = []
var _key: Node3D
var _handle: Interactable
var _singing := 0.0
var _clock := 0.0
var _watching := 0.0


func _ready() -> void:
	_bird = pivot(PERCH)
	var body := part(Shapes.sphere(Vector3(0.075, 0.078, 0.12), Blocks.material("#20584a r0.3 m0.5"), 16), Vector3(0, 0.055, 0), _bird)
	body.rotation.x = -0.5
	part(Shapes.sphere(Vector3(0.06, 0.055, 0.08), Blocks.material("#a85a2c r0.35 m0.4"), 14), Vector3(0, 0.05, 0.022), _bird)
	_head = pivot(Vector3(0, 0.098, 0.04), _bird)
	ball(0.028, Vector3(0, 0.012, 0.004), "#20584a r0.3 m0.5", _head)
	for side: float in [-1.0, 1.0]:
		ball(0.0055, Vector3(side * 0.022, 0.018, 0.018), "#d8b058 r0.2 m0.9", _head)
		ball(0.0035, Vector3(side * 0.0255, 0.018, 0.0205), "#080808 r0.1", _head)
		var wing := pivot(Vector3(side * 0.036, 0.075, 0.01), _bird)
		var feathers := part(Shapes.prism(PackedVector2Array([Vector2(0.02, 0.012), Vector2(0.01, -0.03), Vector2(-0.07, -0.058), Vector2(-0.09, -0.05), Vector2(-0.03, 0.01)]), 0.005, Blocks.material("#b08a3c r0.3 m0.8")), Vector3.ZERO, wing)
		feathers.rotation.y = -PI / 2.0
		_wings.append(wing)
		tube([Vector3(side * 0.014, 0.03, 0.005), Vector3(side * 0.014, -0.004, 0.012)], 0.0022, "pent_brass", _bird)
	_beak = pivot(Vector3(0, 0.012, 0.026), _head)
	for half: float in [0.0, 1.0]:
		var bill := lathe([Vector2(0.007, 0), Vector2(0, 0.024)], Vector3(0, -0.003 * half, 0), "pent_brass", _beak if half == 1.0 else _head)
		bill.rotation.x = PI / 2.0
		if half == 0.0:
			bill.position = Vector3(0, 0.014, 0.026)
	_tail = pivot(Vector3(0, 0.03, -0.05), _bird)
	var fan := part(Shapes.prism(PackedVector2Array([Vector2(-0.008, 0), Vector2(0.008, 0), Vector2(0.022, 0.085), Vector2(0, 0.095), Vector2(-0.022, 0.085)]), 0.003, Blocks.material("#b08a3c r0.3 m0.8")), Vector3.ZERO, _tail)
	fan.rotation.x = -PI / 2.0 - 0.35
	_key = pivot(KEY)
	tube([Vector3(0, 0, -0.03), Vector3(0, 0, 0.03)], 0.004, "pent_brass", _key)
	for side: float in [-1.0, 1.0]:
		cylinder(0.014, 0.005, Vector3(side * 0.013, 0, 0.034), "pent_brass", _key).rotation.x = PI / 2.0
	_handle = handle("Wind up the bird", Vector3(0.4, 0.5, 0.4), Vector3(0, 1.32, 0), func(_player: Player) -> void: _wind())


func _wind() -> void:
	if _singing > 0.0:
		return
	_singing = SONG_SECONDS + 1.6
	_handle.enabled = false
	fact("terrace_bird")
	sound("penthouse_terrace_wind_up", KEY, -8.0)
	create_tween().tween_property(_key, "rotation:z", _key.rotation.z - TAU * 1.5, 1.4)
	await get_tree().create_timer(1.6, false).timeout
	sound("penthouse_terrace_bird", PERCH, -7.0)


func is_singing() -> bool:
	return _singing > 0.0


func _process(delta: float) -> void:
	if _singing > 0.0:
		_clock += delta
		_singing -= delta
		var sung := SONG_SECONDS - _singing
		if sung > 0.0:
			var phrase := sin(_clock * 21.0) * 0.5 + 0.5
			_beak.rotation.x = 0.45 * phrase
			_head.rotation = Vector3(-0.15 + 0.08 * sin(_clock * 9.0), 0.6 * signf(sin(_clock * 1.9)) * smoothstep(0.0, 0.25, absf(sin(_clock * 1.9))), 0)
			_tail.rotation.x = 0.2 * sin(_clock * 11.0)
			_bird.rotation.y = 0.5 * sin(_clock * 0.8)
			for i: int in 2:
				_wings[i].rotation.z = (0.5 if i == 1 else -0.5) * maxf(0.0, sin(_clock * 2.3)) * (0.7 + 0.3 * sin(_clock * 34.0))
			_key.rotation.z += delta * 0.9
		if _singing <= 0.0:
			_handle.enabled = true
			_beak.rotation.x = 0.0
			for wing: Node3D in _wings:
				wing.rotation.z = 0.0
			sound("click", PERCH, -16.0, 1.5)
		return
	# At rest it turns its head, now and then, to whoever is there.
	_watching -= delta
	if _watching < 0.0 and near(4.0):
		_watching = randf_range(4.0, 11.0)
		var at := _bird.to_local(someone().camera.global_position)
		var turn := clampf(atan2(at.x, at.z), -1.3, 1.3)
		if absf(turn - _head.rotation.y) > 0.3:
			sound("click", PERCH, -26.0, 2.0)
			create_tween().tween_property(_head, "rotation:y", turn, 0.12)
