extends Prop
## The darkroom bench: three trays, a red lamp, and a line with plates drying on
## it. Whatever was taken at the telescope is developed here.

const TRAYS: Array[Vector3] = [Vector3(-0.72, 0.945, 0.02), Vector3(-0.24, 0.945, 0.02), Vector3(0.24, 0.945, 0.02)]
const LINE_Y := 1.78
const PLATE := 0.21
const UP := 4.5 # Seconds until the picture has come.
const MOST := 5
## Dr. Calloway's, from last night: the dark side, near the edge, and a ring round something.
const HERS := {"half_view": 0.55, "aim": [173.75, 10.25], "earth_from": [0.83, -0.80], "city_from": [-0.36, 0.385], "jupiter_from": [90, 90], "saturn_from": [90, 90], "pleiades_from": [90, 90],
	"hill_from": [90, -90], "lamp": 1.0, "turned": 0.0, "sun": [0.93, 0.2, 0.31], "day": 1.0}

var hung: Array[Dictionary] = []
var is_working := false

var _plates: Array[Node3D] = []
var _use: Interactable
var _red: MeshInstance3D


func _ready() -> void:
	remember()
	for i: int in 3:
		words(["DEVELOP", "STOP", "FIX"][i], 0.024, TRAYS[i] + Vector3(0, -0.03, 0.185), Color("2a2d2e"), "sign")
	tube([Vector3(-1.05, LINE_Y, -0.1), Vector3(0, LINE_Y - 0.025, -0.1), Vector3(1.05, LINE_Y, -0.1)], 0.003, "#dfe2dc r0.4")
	_red = ball(0.06, Vector3(0.86, 1.36, -0.13), "#ff2a14 g1.6")
	lamp(Vector3(0.7, 1.4, 0.15), Color("ff4a2a"), 0.35, 2.4)
	_use = handle("", Vector3(1.5, 0.3, 0.5), Vector3(-0.24, 0.98, 0.08), func(_who: Player) -> void: develop())
	_use.name = "Trays"
	_hang(HERS, 1.0)
	var note := pivot(_plates[0].position + Vector3(0.0, -0.17, 0.004))
	box(Vector3(0.17, 0.06, 0.002), Vector3.ZERO, "#f1e9a8 r0.9", note)
	words("who leaves a light on?\n- I.C.", 0.021, Vector3(0, 0, 0.002), Color("26304a"), "hand", note)
	var ring := part(Shapes.lathe(PackedVector2Array([Vector2(0.014, -0.0006), Vector2(0.0165, -0.0006), Vector2(0.0165, 0.0006), Vector2(0.014, 0.0006), Vector2(0.014, -0.0006)]), Blocks.material("#c22a1a r0.5 g0.3")),
			_plates[0].position + Vector3(-0.36, 0.385, 0) * PLATE / 2.0 + Vector3(0, 0, 0.005))
	ring.rotation.x = PI / 2.0
	FloorManager.when_complete(_refresh)
	var look := Timer.new() # Whether there is anything to develop.
	look.wait_time = 0.7
	look.autostart = true
	look.timeout.connect(_refresh)
	add_child(look)
	_refresh()


func capture() -> Variant:
	return hung


func restore(state: Variant) -> void:
	hung.clear()
	while _plates.size() > 1:
		(_plates.pop_back() as Node3D).queue_free()
	for one: Dictionary in state:
		hung.append(one)
		_hang(one, 1.0)
	_refresh()


## Takes the oldest plate from the telescope through the trays and hangs it up.
func develop() -> void:
	var from := get_tree().get_first_node_in_group(MoonControlTelescope.GROUP) as MoonControlTelescope
	if is_working or from == null:
		return
	if from.exposed.is_empty():
		Captions.say(self, "Nothing to develop. The telescope takes plates.")
		return
	is_working = true
	_refresh()
	var values: Dictionary = from.exposed.pop_front()
	var plate := _plate(values)
	plate.rotation.x = -PI / 2.0
	plate.position = TRAYS[0] + Vector3(0, 0.12, 0.05)
	var look := plate.get_meta(&"look") as ShaderMaterial
	look.set_shader_parameter(&"developed", 0.0)
	var tween := create_tween()
	tween.tween_property(plate, "position", TRAYS[0], 0.5)
	tween.tween_callback(sound.bind("moon_control_bath", TRAYS[0], -2.0))
	tween.tween_method(func(t: float) -> void:
		look.set_shader_parameter(&"developed", t)
		plate.rotation.z = sin(t * 26.0) * 0.02, 0.0, 1.0, UP)
	for i: int in [1, 2] as Array[int]:
		tween.tween_property(plate, "position", TRAYS[i] + Vector3(-0.24, 0.13, 0), 0.4)
		tween.tween_property(plate, "position", TRAYS[i], 0.4)
		tween.tween_callback(sound.bind("moon_control_bath", TRAYS[i], -6.0, 1.15))
		tween.tween_interval(0.9)
	tween.tween_callback(func() -> void:
		plate.queue_free()
		if hung.size() >= MOST - 1: # The oldest comes down.
			hung.pop_front()
			(_plates.pop_at(1) as Node3D).queue_free()
			for i: int in range(1, _plates.size()):
				_plates[i].position.x = _place(i)
		hung.append(values)
		_hang(values, 1.0)
		sound("moon_control_detent", Vector3(0, LINE_Y, 0), -8.0, 1.5)
		is_working = false
		_refresh())


func _refresh() -> void:
	var from := get_tree().get_first_node_in_group(MoonControlTelescope.GROUP) as MoonControlTelescope if is_inside_tree() else null
	_use.enabled = not is_working
	var count := from.exposed.size() if from != null else 0
	_use.prompt = "Developing trays" if count == 0 else ("Develop the plate" if count == 1 else "Develop a plate (%d waiting)" % count)


func _place(i: int) -> float:
	return -0.88 + i * 0.36


func _hang(values: Dictionary, developed: float) -> void:
	var plate := _plate(values)
	plate.position = Vector3(_place(_plates.size()), LINE_Y - 0.145, -0.094)
	(plate.get_meta(&"look") as ShaderMaterial).set_shader_parameter(&"developed", developed)
	for x: float in [-0.07, 0.07]:
		box(Vector3(0.012, 0.045, 0.014), Vector3(x, PLATE / 2.0 + 0.012, 0), "#b08a5c r0.6", plate)
	_plates.append(plate)


func _plate(values: Dictionary) -> Node3D:
	var plate := pivot(Vector3.ZERO)
	box(Vector3(PLATE, PLATE, 0.003), Vector3(0, 0, -0.002), "#c9cdc6 r0.2", plate)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * PLATE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moon/control_plate.gdshader")
	MoonControlTelescope.pictures_into(look)
	MoonControlTelescope.values_into(look, values)
	sheet.material = look
	var shown := part(sheet, Vector3(0, 0, 0.0005), plate)
	shown.visibility_range_end = 9.0 # The whole sky is drawn for each of them.
	plate.set_meta(&"look", look)
	return plate
