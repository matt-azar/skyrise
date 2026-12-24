extends Prop
## Your weight and an opinion. It is wrong about both, and quite sure.

const DIAL := Vector3(0, 1.37, -0.016)
const ROUND := 200.0 # Pounds in one turn of the needle.

var visits := 0

var _station: PropStation
var _needle: Node3D
var _slip: Label3D
var _plate: Node3D
var _opinions: Array = []
var _wanted := 0.0
var _shown := 0.0
var _speed := 0.0


func _ready() -> void:
	remember()
	_opinions = Building.read_json("res://data/pier_story.json")["opinions"]
	var art := BowlingAssembly.new()
	art.cylinder(0.248, 0.006, DIAL, "#e2d2aa r0.6", Vector3(90, 0, 0), 40)
	for pounds: int in range(0, 200, 5):
		var angle := -TAU * pounds / ROUND
		var long := 0.036 if pounds % 25 == 0 else 0.016
		art.box(Vector3(0.003, long, 0.001), DIAL + Vector3(-sin(angle), cos(angle), 0) * (0.236 - long / 2.0) + Vector3(0, 0, 0.0035), "#2a1c12 r0.7", Vector3(0, 0, rad_to_deg(angle)))
		if pounds % 25 == 0:
			art.text(str(pounds), 0.032, DIAL + Vector3(-sin(angle), cos(angle), 0) * 0.17 + Vector3(0, 0, 0.0035), "#2a1c12 r0.7", "bold")
	art.text("HONEST WEIGHT", 0.022, DIAL + Vector3(0, -0.06, 0.0035), "#a8503f r0.7", "sign")
	art.text("AND A FREE OPINION", 0.014, DIAL + Vector3(0, -0.088, 0.0035), "#2a3752 r0.7", "sign")
	art.text("STEP UP", 0.06, Vector3(0, 0.8, -0.118), "#e2d2aa r0.7", "sign")
	part(art.build(), Vector3.ZERO)
	_needle = pivot(DIAL + Vector3(0, 0, 0.006))
	var hand := BowlingAssembly.new()
	hand.prism(PackedVector2Array([Vector2(-0.007, -0.05), Vector2(0.007, -0.05), Vector2(0.0015, 0.215), Vector2(-0.0015, 0.215)]), 0.002, Vector3.ZERO, "#a8503f r0.5")
	hand.cylinder(0.015, 0.008, Vector3.ZERO, "#17130f r0.4", Vector3(90, 0, 0))
	part(hand.build(), Vector3.ZERO, _needle)
	_slip = words("", 0.017, Vector3(0, 1.0, -0.002), Color("efe2c0"), "typed")
	_slip.width = 0.235 / _slip.pixel_size
	_slip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slip.visibility_range_end = 8.0
	_plate = pivot(Vector3(0, 0.125, 0.12))
	rounded(Vector3(0.34, 0.014, 0.32), 0.006, Vector3(0, 0.007, 0), "#6d6f6c r0.5 m0.7", _plate)
	_station = station("Step on the scale", "[Esc]  Step off", Vector3(0.44, 1.4, 0.4), Vector3(0, 0.98, 0.02), Vector3(0, 1.52, 0.72), Vector3(0, 1.25, -0.05))
	_station.field_of_view = 60.0
	_station.began.connect(_step_on)
	_station.finished.connect(_step_off, CONNECT_DEFERRED)
	set_process(false)
	PierStoryModels.fade(self, 18.0)


func capture() -> Variant:
	return visits


func restore(state: Variant) -> void:
	visits = int(state)


func _step_on() -> void:
	var opinion: Dictionary = _opinions[visits % _opinions.size()]
	visits += 1
	var mine := visits
	_wanted = float(opinion["pounds"])
	_slip.text = ""
	sound("pier_story_scale", Vector3(0, 0.3, 0.1), -5.0)
	create_tween().tween_property(_plate, "position:y", 0.114, 0.15)
	set_process(true)
	fact("pier_scale")
	await get_tree().create_timer(2.6, false).timeout
	if mine == visits and _station.in_use():
		_slip.text = "%d LBS. %s" % [int(opinion["pounds"]), String(opinion["says"])]
		sound("pier_story_card", Vector3(0, 1.1, 0), -8.0, 1.2)


func _step_off() -> void:
	_wanted = 0.0
	if is_inside_tree():
		create_tween().tween_property(_plate, "position:y", 0.125, 0.2)
		sound("pier_story_scale", Vector3(0, 0.3, 0.1), -10.0, 1.15)


## A needle on a tired spring.
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_speed += ((_wanted - _shown) * 16.0 - _speed * 3.6) * delta
	_shown += _speed * delta
	_needle.rotation.z = -TAU * _shown / ROUND
	if absf(_wanted - _shown) < 0.2 and absf(_speed) < 0.5:
		_shown = _wanted
		_speed = 0.0
		_needle.rotation.z = -TAU * _shown / ROUND
		set_process(false)
