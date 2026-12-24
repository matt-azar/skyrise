class_name AirportPhone
extends Prop
## A white courtesy phone, or a payphone. A courtesy phone says something as soon as
## it is picked up, and rings when somebody has been paged. A payphone asks who to call.

const HANG := Vector3(-0.055, 0.0, 0.07)
const AWAY := 1.9
const CALLS: Array = [
	["The time", "pay_time"], ["The weather where you are going", "pay_weather"], ["Your own number", "pay_own"], ["The operator", "pay_operator"],
]

@export var pay := false
@export var lines: Array = ["phone_1"]
## Rings when the page goes out.
@export var paged := false

var lifted := false
var ringing := false

var _handset: Node3D
var _use: Interactable
var _voice: Voice
var _next := 0
var _message := ""
var _ring_in := 0.0
var _left := 0
var _cord: MeshInstance3D
var _player: Player


func _ready() -> void:
	var weld := Office80Weld.new()
	var shell := "#1d1e20 r0.35" if pay else "#efece2 r0.35"
	if pay:
		weld.box(Vector3(0.24, 0.5, 0.1), Vector3(0, 0.02, 0.05), AirportKit.STEEL, Vector3.ZERO, 0.012)
		weld.box(Vector3(0.2, 0.17, 0.006), Vector3(0, 0.12, 0.102), "#15171a r0.4")
		weld.box(Vector3(0.05, 0.004, 0.005), Vector3(0.05, 0.215, 0.103), "#060606")
		weld.box(Vector3(0.07, 0.05, 0.01), Vector3(0.05, -0.17, 0.102), "#15171a r0.4", Vector3.ZERO, 0.004)
		for i: int in 12:
			weld.box(Vector3(0.017, 0.017, 0.008), Vector3(0.022 + (i % 3) * 0.024, 0.055 - (i / 3) * 0.024, 0.104), "#c9ccca r0.3", Vector3.ZERO, 0.003)
	else:
		weld.box(Vector3(0.21, 0.27, 0.06), Vector3(0, 0, 0.03), shell, Vector3.ZERO, 0.014)
		weld.box(Vector3(0.09, 0.05, 0.004), Vector3(0.05, -0.07, 0.061), "#ddd8c8 r0.5")
	for end: float in [-1.0, 1.0]: # The hook and the rest.
		weld.box(Vector3(0.06, 0.018, 0.03), Vector3(HANG.x, end * 0.066, HANG.z + (0.02 if pay else -0.005)), shell, Vector3.ZERO, 0.006)
	part(weld.done(), Vector3.ZERO)
	var plate := words("TELEPHONE" if pay else "COURTESY\nPHONE", 0.026 if pay else 0.02, Vector3(0.0, 0.13, 0.1055) if pay else Vector3(0.05, 0.07, 0.0615), Color("f4b80c") if pay else Color("3a3d40"), "sign")
	plate.visibility_range_end = 7.0
	_handset = pivot(_hook())
	var set_weld := Office80Weld.new()
	set_weld.box(Vector3(0.042, 0.2, 0.026), Vector3(0, 0, 0.018), shell, Vector3.ZERO, 0.011)
	for end: float in [-1.0, 1.0]:
		set_weld.cylinder(0.027, 0.03, Vector3(0, end * 0.082, 0.004), shell, Vector3(90, 0, 0))
	part(set_weld.done(), Vector3.ZERO, _handset)
	_cord = part(null, Vector3.ZERO)
	_draw_cord()
	Blocks.add_shape(self, "Body", Vector3(0.24, 0.4, 0.09), Vector3(0, 0, 0.045))
	_use = handle("Pick up the phone", Vector3(0.26, 0.42, 0.16), Vector3(0, 0, 0.1), _on_used)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.4), -7.0)
	_voice.max_distance = 9.0
	_voice.earshot = 3.5
	var airport := Airport.of(self)
	if airport != null and paged:
		airport.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"page":
				ring(about.line))


func _hook() -> Vector3:
	return HANG + Vector3(0, 0, 0.025 if pay else 0.0)


func _draw_cord() -> void:
	var from := Vector3(-0.05, -0.12, 0.05)
	var to := _handset.position + _handset.basis * Vector3(0, -0.1, 0.01)
	var path := PackedVector3Array()
	var sag := 0.16
	for i: int in 41:
		var t := i / 40.0
		var at := from.lerp(to, t) + Vector3.DOWN * sin(t * PI) * sag
		path.append(at + Vector3(cos(i * 2.2), sin(i * 2.2) * 0.4, sin(i * 2.2)) * 0.007)
	_cord.mesh = Shapes.tube(path, 0.0028, Blocks.material("#2a2b2d r0.5" if pay else "#d9d6cc r0.5"), 5)


func ring(message: String) -> void:
	if lifted:
		return
	_message = message
	ringing = true
	_left = 9
	_ring_in = 0.0
	_use.prompt = "Answer the phone"


func _on_used(player: Player) -> void:
	if lifted:
		hang_up()
		return
	lifted = true
	_player = player
	var answered := ringing
	ringing = false
	_use.prompt = "Hang up"
	sound("airport_handset", Vector3(0, 0, 0.1), -8.0)
	_handset.position = Vector3(-0.02, 0.12, 0.27)
	_handset.rotation = Vector3(0.3, 0.5, 0.9)
	_draw_cord()
	if pay:
		Captions.offer(self, CALLS.map(func(call: Array) -> String: return call[0]))
		_voice.speak("airport/pay_tone")
		return
	await get_tree().create_timer(0.7, false).timeout
	if not lifted or not is_inside_tree():
		return
	if answered and _message != "":
		_voice.speak("airport/" + _message)
		_message = ""
		return
	_voice.speak("airport/" + String(lines[_next % lines.size()]))
	_next += 1


func hang_up() -> void:
	lifted = false
	_player = null
	_voice.quiet()
	if pay:
		Captions.offer(self, [])
	_use.prompt = "Pick up the phone"
	_handset.position = _hook()
	_handset.rotation = Vector3.ZERO
	_draw_cord()
	sound("airport_handset", Vector3(0, 0, 0.1), -6.0, 0.86)


func dial(which: int) -> void:
	Captions.offer(self, [])
	sound("airport_dial", Vector3(0, 0, 0.1), -10.0)
	await get_tree().create_timer(1.5, false).timeout
	if lifted and is_inside_tree():
		_voice.speak("airport/" + String(CALLS[which][1]))


func _unhandled_input(event: InputEvent) -> void:
	if not pay or not lifted:
		return
	var picked := Captions.picked(event)
	if picked >= 0 and picked < CALLS.size():
		dial(picked)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if ringing:
		_ring_in -= delta
		if _ring_in <= 0.0:
			_left -= 1
			_ring_in = 3.4
			if _left < 0:
				ringing = false
				_use.prompt = "Pick up the phone"
			else:
				sound("airport_ring", Vector3(0, 0, 0.1), -2.0)
	elif lifted and _player != null and _player.global_position.distance_to(global_position + Vector3.DOWN * 1.3) > AWAY + 0.6:
		hang_up()
