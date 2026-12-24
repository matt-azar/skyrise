class_name CathedralRoofGrindstone
extends Prop
## The lodge's grindstone. Hold to tread, and the chisel throws sparks. A chisel the player carries
## is sharpened, and otherwise the one that lies on the frame. The stone turns about X.

const AXLE := Vector3(0, 0.78, 0)
const RADIUS := 0.3
const TOUCH := Vector3(0.01, 1.03, 0.16)
const KEEN := 4.5 ## Seconds

var keen := 0.0

var _station: PropStation
var _stone: Node3D
var _treadle: Node3D
var _tool: Node3D
var _resting: Node3D
var _sparks: CPUParticles3D
var _light: OmniLight3D
var _speed := 0.0
var _turning: AudioStreamPlayer3D
var _biting: AudioStreamPlayer3D
var _done := false
var _clicking := false


func _ready() -> void:
	_stone = pivot(AXLE)
	var stone := BowlingAssembly.new()
	stone.lathe([Vector2(0.02, -0.05), Vector2(RADIUS - 0.008, -0.05), Vector2(RADIUS, -0.04), Vector2(RADIUS - 0.003, 0.0), Vector2(RADIUS, 0.04), Vector2(RADIUS - 0.008, 0.05), Vector2(0.02, 0.05)], Vector3.ZERO, "#8b7a62 r0.95", Vector3(0, 0, 90), 40)
	stone.cylinder(0.014, 0.5, Vector3.ZERO, CathedralRoof.IRON, Vector3(0, 0, 90), 8)
	stone.box(Vector3(0.12, 0.08, 0.08), Vector3.ZERO, "#4a3524 r0.75")
	for i: int in 6: # Rust stains, by which it can be seen to turn.
		stone.box(Vector3(0.002, 0.05, 0.012 + 0.006 * (i % 3)), Vector3(0.0505, sin(i * 1.1) * 0.19, cos(i * 1.1) * 0.19), "#5e4a38 r0.95", Vector3(i * 37, 0, 0))
	stone.tube([Vector3(-0.24, 0, 0), Vector3(-0.26, 0, 0), Vector3(-0.26, 0.07, 0), Vector3(-0.31, 0.07, 0)], 0.011, CathedralRoof.IRON, 6)
	part(stone.build(), Vector3.ZERO, _stone)
	_treadle = pivot(Vector3(-0.28, 0.14, -0.3))
	var board := BowlingAssembly.new()
	board.box(Vector3(0.12, 0.025, 0.72), Vector3(0, 0, 0.34), CathedralRoof.OAK)
	board.cylinder(0.006, 0.62, Vector3(0, 0.3, 0.3), CathedralRoof.IRON, Vector3.ZERO, 6)
	part(board.build(), Vector3.ZERO, _treadle)
	_resting = part(CathedralRoof.chisel(1), Vector3(0.24, 0.655, 0.05))
	_tool = pivot(TOUCH)
	var tool := part(CathedralRoof.chisel(1), Vector3.ZERO, _tool)
	tool.rotation = Vector3(0.12, 0, 0)
	_tool.hide()
	_sparks = CPUParticles3D.new()
	var streak := BoxMesh.new()
	streak.size = Vector3(0.0025, 0.03, 0.0025)
	streak.material = Blocks.material("#ffb04a g4")
	_sparks.mesh = streak
	_sparks.amount = 46
	_sparks.lifetime = 0.55
	_sparks.emitting = false
	_sparks.direction = Vector3(0.15, 0.35, 1)
	_sparks.spread = 20.0
	_sparks.initial_velocity_min = 1.4
	_sparks.initial_velocity_max = 3.4
	_sparks.gravity = Vector3(0, -6.5, 0)
	_sparks.scale_amount_min = 0.5
	_sparks.particle_flag_align_y = true
	_sparks.position = TOUCH
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	_light = lamp(TOUCH + Vector3(0, 0.15, 0.2), Color(1.0, 0.6, 0.25), 0.8, 1.8)
	_light.hide()
	_turning = loop("loop_cathedral_roof_stone", AXLE, -10.0, 10.0)
	_biting = loop("loop_cathedral_roof_grind", TOUCH, -8.0, 13.0)
	_station = station("Work the grindstone", "Hold [Space] or click  Tread      [Esc]  Leave", Vector3(0.5, 0.6, 0.6), Vector3(0, 0.85, 0.05), Vector3(0.36, 1.5, 0.72), Vector3(0, 0.95, 0.02))
	_station.field_of_view = 62.0
	_station.began.connect(func() -> void:
		keen = 0.0
		_done = false
		_clicking = false
		_tool.show()
		_resting.visible = Hands.has(self, "cathedral_chisel")
		set_process(true))
	_station.finished.connect(func() -> void:
		_clicking = false
		_tool.hide()
		_resting.show())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_clicking = event.is_pressed())
	set_process(false)


func _process(delta: float) -> void:
	var treading := _station.is_held() or (_clicking and _station.in_use())
	_speed = move_toward(_speed, 11.0 if treading else 0.0, delta * (9.0 if treading else 3.0))
	_stone.rotation.x = wrapf(_stone.rotation.x + _speed * delta, -PI, PI)
	_treadle.rotation.x = -0.08 + 0.08 * sin(_stone.rotation.x)
	var biting := treading and _speed > 5.0
	_sparks.emitting = biting
	_light.visible = biting
	_light.light_energy = randf_range(0.5, 1.1)
	_turning.pitch_scale = clampf(_speed / 9.0, 0.4, 1.2)
	if (_speed > 0.5) != _turning.playing:
		_turning.playing = _speed > 0.5
	if biting != _biting.playing:
		_biting.playing = biting
	if biting:
		keen += delta
		if keen > KEEN and not _done:
			_done = true
			fact("cathedral_grindstone")
			Captions.say(self, "It takes the hair off your arm. The stone upstairs will notice.", 4.0)
	if _speed <= 0.0 and not _station.in_use():
		set_process(false)
