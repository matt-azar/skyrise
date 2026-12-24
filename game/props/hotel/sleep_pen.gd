class_name HotelSleepPen
extends HotelStory
## Dr. Quill's sleep machine. Its pen shakes when the player moves and settles
## when they hold still. After a while of that it draws something else.

const SAMPLES := 150
const RATE := 1.0 / 20.0
const PAPER := Vector2(0.44, 0.16) # Along x and z.
const CALM := 6.0
const DEEP := 16.0
## The building's outline among its neighbors, from left to right, as heights.
const SKYLINE: Array[float] = [0, 0, 0.3, 0.3, 0.2, 0.2, 0.5, 0.5, 0.25, 0.25, 0.4, 0.4, 0.9, 0.9, 1.25, 0.9, 0.9, 0.4, 0.4, 0.2, 0.2, 0.5, 0.5, 0.25, 0.25, 0.45, 0.45, 0.3, 0.3, 0, 0]

var still := 0.0

var _trace := PackedFloat32Array()
var _mesh := ImmediateMesh.new()
var _arm: Node3D
var _paper_top := 0.1065
var _clock := 0.0
var _wait := 0.0
var _yaw := 0.0
var _drawing := -1
var _lamp: MeshInstance3D
var _ink: StandardMaterial3D


func _ready() -> void:
	_trace.resize(SAMPLES)
	_ink = StandardMaterial3D.new()
	_ink.albedo_color = Color("1c2a5a")
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var line := part(_mesh, Vector3(0, _paper_top, 0.02))
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arm = pivot(Vector3(PAPER.x / 2.0 - 0.035, _paper_top + 0.012, -0.12))
	box(Vector3(0.005, 0.005, 0.14), Vector3(0, 0.004, 0.07), "hotel_brass", _arm)
	cylinder(0.003, 0.014, Vector3(0, -0.003, 0.14), "marble_black", _arm)
	cylinder(0.014, 0.02, Vector3(0, 0, 0), "hotel_brass", _arm)
	_lamp = ball(0.009, Vector3(-0.22, 0.125, 0.13), "#58d0a0 g2")
	handle("Read the chart", Vector3(0.5, 0.08, 0.26), Vector3(0, 0.13, 0.0), func(_by: Player) -> void:
		if kept.get("deep", false):
			Captions.say(self, "An outline of this tower. One line leaves the paper at the 25th floor.")
		else:
			Captions.say(self, "It shakes when you move. Hold quite still."))
	begin_story()
	_draw_trace()
	set_process(false)


func _entered(_visit: bool) -> void:
	still = 0.0
	set_process(true)


func _left() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_clock += delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += RATE
	var who := player()
	if who == null or who.global_position.distance_to(global_position) > 7.0:
		return
	var moved := who.velocity.length() * 0.5 + absf(wrapf(who.yaw - _yaw, -PI, PI)) * 6.0
	_yaw = who.yaw
	still = 0.0 if moved > 0.12 else still + RATE
	push(moved)


## Adds one point to the chart, for how much the player moved.
func push(moved: float) -> void:
	var value := 0.0
	if moved > 0.12:
		value = clampf(moved, 0.15, 1.0) * randf_range(-1.0, 1.0)
		_drawing = -1
	elif still < CALM:
		value = randf_range(-0.16, 0.16) * (1.0 - still / CALM) + 0.05 * sin(_clock * 9.0)
	else: # The long waves of deep sleep, slower and slower.
		value = 0.4 * sin(_clock * lerpf(3.4, 1.5, clampf((still - CALM) / 8.0, 0.0, 1.0)))
	if still > DEEP and _drawing < 0 and absf(value) < 0.06:
		_drawing = 0
		sound("hotel_scribble", Vector3(0.2, 0.12, 0), -22.0, 0.8)
	if _drawing >= 0:
		var at := _drawing / 3.4
		var i := int(at)
		if i >= SKYLINE.size() - 1:
			_drawing = -1
			still = CALM
			kept["deep"] = true
			Facts.put("hotel.slept_standing")
			Captions.say(self, "The pen has drawn this building.", 4.0)
		else:
			value = -0.2 + 0.85 * lerpf(SKYLINE[i], SKYLINE[i + 1], at - i)
			_drawing += 1
	_trace.remove_at(0)
	_trace.append(value)
	_arm.rotation.y = -value * 0.42
	_lamp.visible = still > CALM
	_draw_trace()


func _draw_trace() -> void:
	const THICK := 0.0012
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _ink)
	for i: int in SAMPLES:
		var x := (float(i) / (SAMPLES - 1) - 0.5) * (PAPER.x - 0.07)
		var z := -_trace[i] * PAPER.y * 0.4
		var slope := absf(_trace[i] - _trace[maxi(i - 1, 0)]) * PAPER.y * 0.4
		var wide := THICK + slope * 0.12
		_mesh.surface_add_vertex(Vector3(x - wide * 0.4, 0, z - THICK))
		_mesh.surface_add_vertex(Vector3(x + wide * 0.4, 0, z + THICK))
	_mesh.surface_end()
