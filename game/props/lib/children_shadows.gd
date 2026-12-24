class_name LibChildrenShadows
extends Prop
## A shadow theater for hands, with eight of Henry Bursill's from 1859. After a while
## somebody else's shadow comes in from the other side. There is nobody there.
##
## The origin is on the floor, and the player stands on the +Z side.

const NAMES: Array[String] = ["a rabbit", "a bird", "a deer", "a goose", "an elephant", "a dog", "a bear", "a tortoise"]
const MIDDLE := Vector3(0, 1.32, 0)
const SCREEN := Vector2(1.0, 0.62)
const HINT := "[1]–[8]  Another shadow      [W A S D]  Move your hands      [Space]  Move the ears      [Q]  Turn it round      [Esc]  Leave"
const ALONE := 14.0 ## Seconds before the visitor comes.

var shape := 0

var _paint: ShaderMaterial
var _card: StandardMaterial3D
var _station: PropStation
var _at := Vector2(0.0, 0.0)
var _wag := 0.0
var _flip := 1.0
var _light := 0.12
var _clock := 0.0
var _busy := 0.0
var _guest := 0.0 ## How far in the visitor is, 0 to 1.
var _guest_shape := 0
var _seen := false


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/lib/children_shadows.gdshader") as Shader
	_paint.set_shader_parameter(&"hands", load("res://art/grand_library/children/hands_shapes.webp"))
	var quad := QuadMesh.new()
	quad.size = SCREEN
	quad.material = _paint
	part(quad, MIDDLE).name = "Screen"
	_card = StandardMaterial3D.new()
	_card.albedo_texture = load("res://art/grand_library/children/hands_cards.webp") as Texture2D
	_card.uv1_scale = Vector3(0.25, 0.5, 1)
	_card.roughness = 0.9
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.2, 0.25)
	sheet.material = _card
	var card := part(sheet, Vector3(0.66, 1.18, 0.075))
	card.visibility_range_end = 0.0
	box(Vector3(0.22, 0.27, 0.008), Vector3(0.66, 1.18, 0.07), "lib_oak_dark_loose")
	_station = station("Make shadows with your hands", HINT, Vector3(1.5, 0.95, 0.22), MIDDLE + Vector3(0, 0, 0.0), MIDDLE + Vector3(0.12, 0.02, 1.02), MIDDLE + Vector3(0.12, 0.0, 0))
	_station.field_of_view = 55.0
	_station.pressed.connect(_on_pressed)
	_pick(0)
	_show()


func _on_pressed(event: InputEvent) -> void:
	if not (event is InputEventKey and event.is_pressed() and not event.is_echo()):
		return
	var code := (event as InputEventKey).physical_keycode
	if code >= KEY_1 and code <= KEY_8:
		_pick(code - KEY_1)
	elif code == KEY_Q:
		_flip = -_flip


func _pick(index: int) -> void:
	shape = index
	_card.uv1_offset = Vector3((index % 4) / 4.0, (index / 4) / 2.0, 0)
	if _station.in_use():
		sound("lib_children_slide", MIDDLE, -16.0, 1.2)
		_station.say_hint("This is %s.      %s" % [NAMES[index], HINT])


func is_visited() -> bool:
	return _guest > 0.5


func _process(delta: float) -> void:
	var here := _station.in_use()
	var goal := 1.0 if here else 0.12
	if not here and is_equal_approx(_light, goal) and _guest <= 0.0:
		return
	_clock += delta
	_light = move_toward(_light, goal, delta * 1.4)
	if here:
		_at = (_at + _station.stick() * Vector2(1, -1) * delta * 0.55).clamp(Vector2(-0.36, -0.16), Vector2(0.36, 0.14))
		_wag = lerpf(_wag, 0.5 + 0.5 * sin(_clock * 15.0) if _station.is_held() else 0.0, minf(delta * 14.0, 1.0))
		_busy += delta
	else:
		_busy = 0.0
	# The visitor comes for a while, waves its ears and goes.
	var wanted := 1.0 if here and fposmod(_busy, ALONE * 2.6) > ALONE and fposmod(_busy, ALONE * 2.6) < ALONE * 1.9 else 0.0
	if wanted > 0.0 and _guest <= 0.0:
		_guest_shape = posmod(shape + 1 + randi() % 6, 8)
	if wanted > 0.0 and _guest >= 0.95 and not _seen:
		_seen = true
		Captions.say(self, "That one isn't yours.", 2.5)
	_guest = move_toward(_guest, wanted if here else 0.0, delta * (0.5 if here else 3.0))
	_show()


func _show() -> void:
	var tremble := Vector2(sin(_clock * 1.7), cos(_clock * 2.3)) * 0.004
	_paint.set_shader_parameter(&"shape", shape)
	_paint.set_shader_parameter(&"at", _at + tremble)
	_paint.set_shader_parameter(&"flip", _flip)
	_paint.set_shader_parameter(&"wag", _wag)
	_paint.set_shader_parameter(&"shown", clampf((_light - 0.3) / 0.7, 0.0, 1.0))
	_paint.set_shader_parameter(&"lamp", _light)
	_paint.set_shader_parameter(&"guest", _guest_shape)
	_paint.set_shader_parameter(&"guest_at", Vector2(signf(-_at.x if absf(_at.x) > 0.05 else 1.0) * lerpf(0.75, 0.34, smoothstep(0.0, 1.0, _guest)), -0.12 + 0.02 * sin(_clock * 2.0)))
	_paint.set_shader_parameter(&"guest_wag", 0.5 + 0.5 * sin(_clock * 11.0) if _guest > 0.9 and sin(_clock * 0.9) > 0.3 else 0.0)
