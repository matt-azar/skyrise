class_name HauntedRetouch
extends HauntedAtticProp
## The desk where the visitations were made. Slide one glass negative over
## another until the late husband stands where a late husband would.

const TOP := Vector3(0, 0.93, 0.02)
const LEAN := 0.35

var slide := Vector2(0.55, 0.1)
var under := 4
var over := 9
var printed := 0.0

var _station: PropStation
var _plates: ShaderMaterial
var _wanted := 0.0
var _made := 0


func _ready() -> void:
	_plates = ShaderMaterial.new()
	_plates.shader = load("res://game/props/haunted/attic/plates.gdshader") as Shader
	_plates.set_shader_parameter(&"sheet", load(ART + "cartes.webp"))
	var glass := sheet(Vector2(0.27, 0.36), _plates, TOP)
	glass.rotation.x = -PI / 2.0 + LEAN
	lamp(TOP + Vector3(0, 0.22, 0.1), Color("ffe0ac"), 0.45, 1.6)
	var up := Basis(Vector3.RIGHT, -PI / 2.0 + LEAN)
	_station = station("Make a visitation", "[WASD]  Slide the spirit      [Space]  Print it      [E]  Next sitter      [Esc]  Leave", Vector3(0.66, 0.3, 0.5), TOP, TOP + up * Vector3(0, 0, 0.5), TOP)
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		set_process(true)
		Captions.say(self, "Two sitters, on two plates. One of them is about to be a ghost."))
	_station.finished.connect(func() -> void: set_process(false))
	_show()
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not event.is_echo():
		next_sitter()
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		make_print()


func next_sitter() -> void:
	under = (under + 7) % 24
	over = (over + 5) % 24
	if over == under:
		over = (over + 1) % 24
	_wanted = 0.0
	sound("haunted_attic_plate", TOP, -12.0, 1.2)
	_show()


func make_print() -> void:
	_wanted = 1.0 - _wanted
	sound("page", TOP, -12.0)
	if _wanted > 0.5:
		_made += 1
		var good := absf(slide.x) > 0.24 and absf(slide.x) < 0.72 and slide.y > -0.3 and slide.y < 0.4
		Captions.say(self, ("“The late, with you.” Five dollars." if _made < 3 else "That is how it is done. All of them.") if good
				else "The dead do not usually sit on people's laps. Slide it aside.")


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		slide = (slide + Vector2(stick.x, stick.y) * delta * 0.35).clamp(Vector2(-0.8, -0.6), Vector2(0.8, 0.7))
	printed = move_toward(printed, _wanted, delta * 1.6)
	_show()


func _show() -> void:
	_plates.set_shader_parameter(&"under", Vector2(under % 8, under / 8))
	_plates.set_shader_parameter(&"over", Vector2(over % 8, over / 8))
	_plates.set_shader_parameter(&"slide", slide)
	_plates.set_shader_parameter(&"printed", printed)
