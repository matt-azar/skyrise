extends Prop
## Bring a tired pin back: sand it on the lathe, paint it white, and put on its
## two red stripes.

const BANDS := 16
const TURNING := Vector3(-0.18, 1.01, 0.06)
const HIGH := 0.381
const STRIPES: Array[Vector2] = [Vector2(0.228, 0.241), Vector2(0.252, 0.265)]
const COLORS: Array[String] = ["#b98d5a r0.9", "#dcb782 r0.7", "#f4f0e6 r0.3"]
## Inches of height and width, from the rule book.
const SHAPE: Array[Vector2] = [Vector2(0, 2.0), Vector2(0.75, 2.83), Vector2(2.25, 3.9), Vector2(3.4, 4.51), Vector2(4.5, 4.77), Vector2(5.9, 4.56), Vector2(7.25, 3.7), Vector2(8.6, 2.47), Vector2(9.4, 1.97), Vector2(10, 1.8), Vector2(10.9, 1.87), Vector2(11.75, 2.09), Vector2(12.6, 2.41), Vector2(13.5, 2.55), Vector2(14.3, 2.2), Vector2(14.8, 1.45), Vector2(15, 0.5)]

enum { SANDING, PAINTING, STRIPING, DONE }

var _station: PropStation
var _step := SANDING
var _done: Array[bool] = []
var _spin: Node3D
var _pin: MeshInstance3D
var _tool: Node3D
var _tools: Array[Node3D] = []
var _along := 0.006
var _dwell := 0.0
var _scrape: AudioStreamPlayer3D
var _dust: CPUParticles3D
var _brushing := 0.0


func _ready() -> void:
	_spin = pivot(TURNING)
	_pin = part(ArrayMesh.new(), Vector3.ZERO, _spin)
	_pin.rotation.z = -PI / 2.0
	_tool = pivot(TURNING)
	_tool.hide()
	for i: int in 2:
		var holder := pivot(Vector3.ZERO, _tool)
		var made := BowlingAssembly.new()
		if i == 0:
			made.rounded(Vector3(0.036, 0.03, 0.075), 0.005, Vector3(0, 0.02, 0.03), "maple")
			made.box(Vector3(0.037, 0.004, 0.076), Vector3(0, 0.003, 0.03), "#6e5236 r1")
		else:
			made.rounded(Vector3(0.026, 0.014, 0.16), 0.006, Vector3(0, 0.05, 0.13), "#d4622a r0.4", Vector3(-22, 0, 0))
			made.box(Vector3(0.028, 0.016, 0.03), Vector3(0, 0.019, 0.05), "chrome", Vector3(-22, 0, 0))
			made.rounded(Vector3(0.024, 0.012, 0.04), 0.005, Vector3(0, 0.007, 0.018), "#efe8d6 r0.9", Vector3(-22, 0, 0))
		part(made.build(), Vector3.ZERO, holder)
		_tools.append(holder)
	_dust = CPUParticles3D.new()
	_dust.emitting = false
	_dust.amount = 24
	_dust.lifetime = 0.7
	_dust.direction = Vector3(0, 0.3, 1)
	_dust.spread = 40.0
	_dust.initial_velocity_min = 0.2
	_dust.initial_velocity_max = 0.6
	_dust.gravity = Vector3(0, -1.6, 0)
	_dust.mesh = Shapes.sphere(Vector3.ONE * 0.004, Blocks.material("#dcb782 r1"), 5)
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tool.add_child(_dust)
	_scrape = loop("loop_bowling_sand", TURNING, -12.0, 8.0)
	_station = station("Mend a pin", "", Vector3(0.9, 0.36, 0.4), TURNING + Vector3(0.18, 0.05, 0.03), TURNING + Vector3(0.18, 0.5, 0.52), TURNING + Vector3(0.18, 0.0, 0.0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	_reset()


func _reset() -> void:
	_step = SANDING
	_done.resize(BANDS)
	_done.fill(false)
	_draw_pin()


func _begin() -> void:
	if _step == DONE:
		_reset()
	_tool.show()
	set_process(true)
	_describe()


func _end() -> void:
	set_process(false)
	_scrape.stop()
	_dust.emitting = false
	_tool.hide()


func _describe() -> void:
	_station.say_hint([
		"[A] [D]  Sand it end to end      [Esc]  Step back",
		"[A] [D]  Paint it white      [Esc]  Step back",
		"[A] [D]  Find the neck      [Space]  Touch on a stripe",
		"[Space]  Take the pin      [Esc]  Leave it",
	][_step])
	_tools[0].visible = _step == SANDING
	_tools[1].visible = _step == PAINTING or _step == STRIPING


func _process(delta: float) -> void:
	_spin.rotate_x(delta * (3.0 if _step == DONE else 14.0))
	if _step == DONE:
		return
	var push := _station.stick().x
	_along = clampf(_along + push * delta * (0.12 if _step == STRIPING else 0.2), 0.006, HIGH - 0.006)
	_tool.position = TURNING + Vector3(_along, _radius(_along) + 0.002 + (0.03 if _step == STRIPING and _brushing <= 0.0 else 0.0), 0.012)
	_brushing = maxf(_brushing - delta, 0.0)
	if _step == STRIPING:
		return
	var band := clampi(floori(_along / HIGH * BANDS), 0, BANDS - 1)
	var working := not _done[band]
	if (absf(push) > 0.1 or working) != _scrape.playing:
		_scrape.playing = not _scrape.playing
	_scrape.pitch_scale = 1.0 if _step == SANDING else 0.6
	_scrape.volume_db = -12.0 if _step == SANDING else -22.0
	_dust.emitting = _step == SANDING and working
	_dwell = _dwell + delta if working else 0.0
	if _dwell > 0.04:
		_dwell = 0.0
		_done[band] = true
		if not _done.has(false):
			_next()
		_draw_pin()


func _next() -> void:
	_step += 1
	_done.fill(false)
	_dust.emitting = false
	_scrape.stop()
	sound("bowling_brush" if _step == PAINTING else "bowling_wood", TURNING, -8.0)
	_describe()


func _on_pressed(event: InputEvent) -> void:
	if not (event.is_action_pressed(&"fire") and _station.is_held()):
		return
	if _step == STRIPING:
		_brushing = 0.35
		sound("bowling_brush", TURNING, -10.0, 1.2)
		for i: int in STRIPES.size():
			if _along > STRIPES[i].x - 0.012 and _along < STRIPES[i].y + 0.005 and not _done[i]:
				_done[i] = true
				_draw_pin()
				break
		if _done[0] and _done[1]:
			_step = DONE
			_describe()
	elif _step == DONE:
		_take()


## Half the pin's width at a height, in meters.
static func _radius(at: float) -> float:
	var inches := at / 0.0254
	for i: int in SHAPE.size() - 1:
		if inches <= SHAPE[i + 1].x:
			return lerpf(SHAPE[i].y, SHAPE[i + 1].y, inverse_lerp(SHAPE[i].x, SHAPE[i + 1].x, inches)) * 0.0127
	return SHAPE[-1].y * 0.0127


func _draw_pin() -> void:
	var made := BowlingAssembly.new()
	for band: int in BANDS:
		var outline: Array[Vector2] = []
		for i: int in 4:
			var at := HIGH * (band + i / 3.0) / BANDS
			outline.append(Vector2(_radius(at), at))
		var coat := mini(_step, 2) if _step >= STRIPING else _step + int(_done[band])
		made.lathe(outline, Vector3.ZERO, COLORS[coat], Vector3.ZERO, 22)
	made.cylinder(_radius(0.0), 0.001, Vector3.ZERO, COLORS[0 if _step == SANDING else 1])
	for i: int in STRIPES.size():
		if _step == DONE or (_step == STRIPING and _done[i]):
			made.lathe([Vector2(_radius(STRIPES[i].x) + 0.0004, STRIPES[i].x), Vector2(_radius(STRIPES[i].y) + 0.0004, STRIPES[i].y)], Vector3.ZERO, "#b02a22 r0.25", Vector3.ZERO, 22)
	_pin.mesh = made.build()


func _take() -> void:
	var pin := Held.new(&"bowling_pin", "Bowling pin", Vector3(0.12, HIGH, 0.12))
	pin.mass = 1.5
	pin.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0, -0.25)), Vector3(0.22, -0.42, -0.5))
	part(BowlingAssembly.model("pins", "finished"), Vector3.ZERO, pin)
	var player := _station.player
	_station.leave()
	_reset()
	sound("bowling_wood", TURNING, -6.0)
	Hands.of(player).take(pin)
	Captions.say(self, "Good as new. Better than some.")
