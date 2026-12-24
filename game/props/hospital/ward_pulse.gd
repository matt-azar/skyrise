class_name HospitalWardPulse
extends Prop
## Feeling for a pulse where nobody is. A small warmth comes and goes in the blanket,
## Miss Greer's watch lies beside it, and the player counts along with Space.

const BEATS := 14
const REACH := 0.24 ## How early or late still counts, in seconds.
const HINT := "[Space]  Count each beat      [Esc]  Let go"
const GOLD := "#d8d4c4 r0.3 m0.8"

var counted := 0
var felt := 0
var last := "" ## The latest result, for tests.

var _name := ""
var _gaps: Array = [1.0]
var _said := ""
var _station: PropStation
var _glow: MeshInstance3D
var _paint: StandardMaterial3D
var _watch: Node3D
var _hand: Node3D
var _until := 0.0
var _clock := 0.0
var _since := 9.0
var _taken := true
var _over := false
var _early := false ## The next beat was counted before it came.


func set_up(about: Dictionary, name_of: String) -> void:
	_name = name_of
	_gaps = about.get("gaps", [1.0]) as Array
	_said = String(about.get("said", "Steady."))


func _ready() -> void:
	collision_layer = 0
	_station = station("Feel for a pulse", HINT, Vector3(0.2, 0.12, 0.22), Vector3.ZERO, Vector3(0.12, 0.62, 0.42), Vector3(-0.04, 0.02, -0.02))
	_station.field_of_view = 48.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			count())
	set_process(false)


func _make() -> void:
	_glow = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.3, 0.3)
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.albedo_texture = fade
	_paint.albedo_color = Color(1.0, 0.72, 0.38, 0.0)
	_glow.mesh = quad
	_glow.material_override = _paint
	_glow.position = Vector3(-0.05, 0.028, -0.03)
	add_child(_glow)
	_watch = pivot(Vector3(0.09, 0.035, 0.05))
	_watch.rotation = Vector3(0.1, 0.35, 0)
	part(HotelParts.shared("hospital_ward_watch", func() -> Array:
		return [HotelParts.cylinder(0.054, 0.009, 0, 0, 0, GOLD), HotelParts.cylinder(0.047, 0.001, 0, 0.0092, 0, "#f6f1e2 r0.5"),
				HotelParts.box(0.012, 0.004, 0.03, 0, 0.002, 0.04, GOLD), HotelParts.box(0.03, 0.005, 0.008, 0, 0.002, 0.056, "#17307f r0.4")] + _marks()), Vector3.ZERO, _watch)
	_hand = pivot(Vector3(0, 0.0115, 0), _watch)
	box(Vector3(0.0012, 0.0008, 0.024), Vector3(0, 0, -0.009), "#b0302a r0.5", _hand)
	Blocks.light_from_probes(self)


func _marks() -> Array:
	var made: Array = []
	for i: int in 12:
		var turn := TAU * i / 12.0
		made.append(HotelParts.turned(HotelParts.box(0.0015 if i % 3 else 0.003, 0.0006, 0.005, sin(turn) * 0.0195, 0.0101, -cos(turn) * 0.0195, "#23211f r0.6"), Vector3(0, -rad_to_deg(turn), 0)))
	return made


func _start() -> void:
	if _glow == null:
		_make()
	_watch.show()
	_glow.show()
	_begin_again()
	set_process(true)


func _begin_again() -> void:
	counted = 0
	felt = 0
	_over = false
	_until = 1.4
	_since = 9.0
	_taken = true
	_station.say_hint(HINT)


func _stop() -> void:
	set_process(false)
	_watch.hide()
	_glow.hide()


## Runs only while someone counts.
func _process(delta: float) -> void:
	_clock += delta
	_hand.rotation.y = -TAU * floorf(_clock * 5.0) / 300.0
	_since += delta
	_paint.albedo_color.a = maxf(0.05, 0.8 * exp(-_since * 4.5) * minf(1.0, _since * 14.0 + 0.2))
	_until -= delta
	if _until > 0.0:
		return
	if felt >= BEATS:
		if not _over:
			_finish()
		_until = float(_gaps[felt % _gaps.size()])
		felt += 1
		_since = 0.0
		return
	_until += float(_gaps[felt % _gaps.size()])
	felt += 1
	_since = 0.0
	_taken = _early
	_early = false
	sound("hospital_ward_beat", Vector3.ZERO, -9.0)


## The player says "now".
func count() -> void:
	if _over:
		_begin_again()
		return
	if _taken or _since > REACH + 0.12:
		if _until < REACH and felt < BEATS and not _early: # A little early.
			counted += 1
			_early = true
			_until = 0.0
			sound("clock_tick", Vector3(0.1, 0, 0), -16.0, 1.3)
			return
		sound("clock_tick", Vector3(0.1, 0, 0), -24.0, 0.8)
		return
	_taken = true
	counted += 1
	sound("clock_tick", Vector3(0.1, 0, 0), -16.0, 1.3)


func _finish() -> void:
	_over = true
	last = _said if counted >= BEATS / 2 else "You lose count somewhere. It does not mind. It goes on."
	Captions.say(self, last, 5.0)
	_station.say_hint("[Space]  Count again      [Esc]  Let go")
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.memory["ward_pulses"] = int(hospital.memory.get("ward_pulses", 0)) + 1
