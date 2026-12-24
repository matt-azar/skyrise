extends Prop
## A cloud chamber. Dry ice below and alcohol above: whatever flies through leaves a
## trail. Alphas are short and thick, betas thin and crooked, and long straight ones
## come from the sky. The magnet bends the light ones. The filing from the Article
## leaves trails that turn corners.

const MOST := 14
const GLASS := 0.158
const TOP := 0.262
const NAMES: Array[String] = ["Nothing in it", "Watch dial (radium)", "Filing from the Article"]
const PLACE := Vector2(-0.35, 0.05) # Of the source, on the glass.

var source := 0
var magnet := false
var light := true
## Trails seen since the floor loaded, by kind: sky, alpha, beta, corner.
var seen: Dictionary[String, int] = {}

var _look := ShaderMaterial.new()
var _lines: Array[Vector4] = []
var _looks: Array[Vector4] = []
var _next := 0
var _wait := 0.3
var _clock := 0.0
var _station: PropStation
var _sources: Array[Node3D] = []
var _bar: Node3D
var _dirty := false


func _ready() -> void:
	remember()
	for i: int in MOST:
		_lines.append(Vector4.ZERO)
		_looks.append(Vector4(2, 0, 0, 0))
	_look.shader = preload("res://game/props/secret_lab/physics_tracks.gdshader")
	_look.set_shader_parameter(&"lines", _lines)
	_look.set_shader_parameter(&"looks", _looks)
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * GLASS * 2.0
	disc.material = _look
	part(disc, Vector3(0, TOP - 0.07, 0)).rotation.x = -PI / 2.0
	var spot := Vector3(PLACE.x * GLASS, TOP - 0.066, -PLACE.y * GLASS)
	for i: int in 3:
		_sources.append(pivot(spot))
	cylinder(0.011, 0.004, Vector3.ZERO, "#d8d2c0 r0.5", _sources[1])
	cylinder(0.0025, 0.006, Vector3.ZERO, "#7dffa0 g1", _sources[1])
	box(Vector3(0.007, 0.003, 0.003), Vector3.ZERO, "#8d8a9c r0.2 m0.8", _sources[2])
	_bar = pivot(Vector3(-0.255, 0.1, 0))
	rounded(Vector3(0.05, 0.12, 0.07), 0.008, Vector3(0, 0.05, 0), "#a8332a r0.45", _bar)
	box(Vector3(0.052, 0.028, 0.072), Vector3(0, 0.118, 0), "#b9bcbd r0.3 m0.9", _bar)
	_station = station("Look into the cloud chamber", "[1]  Empty      [2]  Watch dial      [3]  Filing      [Space]  Magnet      [Esc]  Step back",
			Vector3(0.45, 0.34, 0.46), Vector3(0, 0.18, 0), Vector3(0, TOP + 0.36, 0.19), Vector3(0, TOP - 0.06, -0.005))
	_station.pressed.connect(_on_pressed)
	var lamp_switch := handle("Switch the chamber's lamp", Vector3(0.06, 0.06, 0.08), Vector3(0.2, 0.06, 0.225), func(_by: Player) -> void:
		light = not light
		sound("lab_physics_knob", Vector3(0.2, 0.06, 0.2), -10.0)
		_show())
	lamp_switch.name = "Lamp"
	add_to_group(LabPhysicsGeiger.HOT)
	_show()


func capture() -> Variant:
	return {"source": source, "magnet": magnet, "light": light}


func restore(state: Variant) -> void:
	var kept: Dictionary = state
	source = clampi(int(kept.get("source", 0)), 0, 2)
	magnet = bool(kept.get("magnet", false))
	light = bool(kept.get("light", true))
	_show()


func put_in(which: int) -> void:
	source = which
	sound("lab_physics_clink", Vector3(0, TOP, 0), -14.0, 1.2)
	Captions.say(self, NAMES[which] + ".", 2.0)
	_show()


## For pictures: a moment with something in it.
func demo(which: int, bent: bool) -> void:
	source = which
	magnet = bent
	for i: int in 5:
		_fly()
	_show()


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 3:
		put_in(picked)
	elif event.is_action_pressed(&"fire") and _station._armed:
		magnet = not magnet
		sound("lab_physics_tap", _bar.position, -8.0)
		_show()


func _show() -> void:
	for i: int in 3:
		_sources[i].visible = i == source
	_bar.position.x = -0.2 if magnet else -0.27
	_look.set_shader_parameter(&"light", 1.0 if light else 0.25)
	set_meta(&"heat", [0.0, 2.2, 0.3][source])


func _process(delta: float) -> void:
	if not LabPhysicsKit.is_near(self, 4.5):
		return
	_clock += delta
	for i: int in MOST:
		if _looks[i].x <= 1.0:
			_looks[i].x += delta / 1.9
			_dirty = true
	_wait -= delta
	if _wait <= 0.0:
		_wait = -log(maxf(randf(), 0.001)) * ([0.7, 0.22, 0.5][source] as float)
		_fly()
	_look.set_shader_parameter(&"time", _clock)
	if _dirty:
		_dirty = false
		_look.set_shader_parameter(&"lines", _lines)
		_look.set_shader_parameter(&"looks", _looks)


func _fly() -> void:
	var kind := randf()
	if source == 1 and kind < 0.72: # Alphas all stop at about the same distance, because they start alike.
		var way := Vector2.from_angle(randf() * TAU)
		_trail(PLACE, PLACE + way * randf_range(0.3, 0.36), 0.024, 0.01 if magnet else 0.0)
		_count("alpha")
	elif source == 1 and kind < 0.92:
		_beta(PLACE, Vector2.from_angle(randf() * TAU))
	elif source == 2 and kind < 0.6:
		_corner()
	elif kind > 0.97 or (source == 0 and kind < 0.6):
		var from := Vector2.from_angle(randf() * TAU)
		_trail(from, -from.rotated(randf_range(-0.8, 0.8)), 0.011, 0.0)
		_count("sky")
	else:
		var from := Vector2.from_angle(randf() * TAU) * randf_range(0.3, 0.9)
		_beta(from, Vector2.from_angle(randf() * TAU))


## Thin, and knocked about by the air. In the magnet it curls, always the same way.
func _beta(from: Vector2, way: Vector2) -> void:
	for i: int in 4:
		var long := randf_range(0.1, 0.2)
		var bend := 0.075 if magnet else randf_range(-0.012, 0.012)
		var to := from + way * long
		_trail(from, to, 0.0075, bend)
		from = to + way.orthogonal() * -bend
		way = way.rotated((0.85 if magnet else randf_range(-0.45, 0.45)))
	_count("beta")


func _corner() -> void:
	var at := PLACE
	var way := Vector2.from_angle(floorf(randf() * 4.0) * PI / 2.0 + 0.3)
	for i: int in 3:
		var to := at + way * randf_range(0.2, 0.5)
		_trail(at, to, 0.013, 0.0, 1.0)
		at = to
		way = way.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
	_count("corner")


func _trail(from: Vector2, to: Vector2, wide: float, bend: float, violet := 0.0) -> void:
	_lines[_next] = Vector4(from.x, from.y, to.x, to.y)
	_looks[_next] = Vector4(0, wide, bend, violet)
	_next = (_next + 1) % MOST
	_dirty = true


func _count(kind: String) -> void:
	seen[kind] = int(seen.get(kind, 0)) + 1
