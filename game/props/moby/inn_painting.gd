class_name MobyInnPainting
extends Prop
## "A very large oilpainting so thoroughly besmoked, and every way defaced", that
## nobody can say what it is of. The player works at it: move the lamp, rub off the smoke, open
## the little window behind, stand back. It passes for five things before it is one.

const WIDE := 2.56
const HIGH := 1.6
const MIDDLE := 1.55 # Height of its middle.
const GRID := Vector2i(80, 50)
const CLOTH := 0.17 # Radius in meters.
const NEAR := 0.95
const FAR := 3.5
const BACK := 2.7 # Far enough to see what it is.
const PAUSE := 3.4 # Seconds between two ideas.

## What it looks like, and what it takes to think so.
const IDEAS: Array[Dictionary] = [
	{"id": "gale", "wiped": 0.05},
	{"id": "elements", "wiped": 0.10, "lamp": 1.6},
	{"id": "heath", "wiped": 0.20},
	{"id": "winter", "wiped": 0.20, "window": true},
	{"id": "stream", "wiped": 0.42},
	{"id": "whale", "wiped": 0.42, "window": true, "back": true},
]

var had := 0 ## How many ideas have come and gone.
var is_known := false
var is_window_open := false
var away := 1.7 ## How far off the player stands.

var _look: ShaderMaterial
var _smoke: Image
var _smoke_texture: ImageTexture
var _station: PropStation
var _lamp: Node3D
var _light: OmniLight3D
var _cloth: MeshInstance3D
var _lamp_x := -0.9
var _lamp_went := 0.0
var _point := Vector2(0, 0)
var _was := Vector2.INF
var _next := 0.0
var _idle := 0.0
var _rub := 0.0
var _voice: Voice


func _ready() -> void:
	add_to_group(&"moby_inn_painting")
	remember()
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/moby/inn_painting.gdshader") as Shader
	for id: String in ["oil", "soot"]:
		_look.set_shader_parameter(id, load(MobyInnParts.PICTURES + id + ".jpg"))
	_look.set_shader_parameter(&"strokes", load(MobyInnParts.PICTURES + "oil_normal.jpg"))
	for part_: StringName in [&"known", &"dawn", &"guessing"]:
		_look.set_shader_parameter(part_, 0.0)
	_smoke = Image.create_empty(GRID.x, GRID.y, false, Image.FORMAT_L8)
	_smoke_texture = ImageTexture.create_from_image(_smoke)
	_look.set_shader_parameter(&"wiped", _smoke_texture)
	var canvas := PlaneMesh.new() # A plane, because it has the tangents that the strokes need.
	canvas.orientation = PlaneMesh.FACE_Z
	canvas.size = Vector2(WIDE, HIGH)
	canvas.material = _look
	part(canvas, Vector3(0, MIDDLE, 0.055))
	part(HotelParts.shared("moby_inn_frame", _frame), Vector3(0, MIDDLE, 0))
	_lamp = pivot(Vector3.ZERO)
	part(HotelParts.shared("moby_inn_hand_lamp", _hand_lamp), Vector3.ZERO, _lamp)
	_light = lamp(Vector3(0, 0.42, 0.16), Color("ffb870"), 1.5, 4.2, _lamp)
	_light.light_specular = 0.6
	_cloth = part(HotelParts.shared("moby_inn_cloth", func() -> Array: return [HotelParts.box(0.17, 0.03, 0.13, 0, -0.015, 0, "#8f8468 r1", 0.014), HotelParts.turned(HotelParts.box(0.12, 0.025, 0.15, 0.03, 0.0, 0, "#7f7358 r1", 0.012), Vector3(8, 30, 12))]), Vector3.ZERO)
	_cloth.rotation.x = PI / 2.0
	_cloth.hide()
	_station = station("Study the painting", "[A] [D]  Move the lamp      [W] [S]  Nearer, farther      Mouse and hold [Space]  Rub with the cloth", Vector3(WIDE + 0.2, HIGH + 0.1, 0.1), Vector3(0, MIDDLE, 0.08), Vector3(0, 1.6, away), Vector3(0, MIDDLE, 0))
	_station.field_of_view = 60.0
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_station.pressed.connect(_on_pressed)
	_voice = Voice.add_to(self, Vector3(0, MIDDLE, 0.6))
	_place()
	_show_idea(0)
	set_process(false)


func capture() -> Variant:
	return {"wiped": Marshalls.raw_to_base64(_smoke.get_data().compress(FileAccess.COMPRESSION_DEFLATE)), "had": had, "known": is_known}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	had = int(saved.get("had", 0))
	is_known = bool(saved.get("known", false))
	var dots := Marshalls.base64_to_raw(String(saved.get("wiped", ""))).decompress(GRID.x * GRID.y, FileAccess.COMPRESSION_DEFLATE)
	if dots.size() == GRID.x * GRID.y:
		_smoke = Image.create_from_data(GRID.x, GRID.y, false, Image.FORMAT_L8, dots)
		_smoke_texture.update(_smoke)
	_show_idea(had - 1)
	_look.set_shader_parameter(&"known", 1.0 if is_known else 0.0)
	_station.prompt = "Look at the whale" if is_known else "Study the painting"


## How much of the smoke is off, from 0 to 1.
func wiped() -> float:
	var sum := 0
	for dot: int in _smoke.get_data():
		sum += dot
	return sum / 255.0 / (GRID.x * GRID.y)


## The little window at the back of the entry was opened or shut.
func set_window(now: bool, instant := false) -> void:
	is_window_open = now
	var dawn := 1.0 if now else 0.0
	if instant:
		_look.set_shader_parameter(&"dawn", dawn)
	else:
		create_tween().tween_property(_look, "shader_parameter/dawn", dawn, 1.6)


## Rubs the cloth over a place given from the painting's middle, in meters.
func rub(at: Vector2) -> void:
	for y: int in GRID.y:
		for x: int in GRID.x:
			var here := Vector2((x + 0.5) / GRID.x - 0.5, 0.5 - (y + 0.5) / GRID.y) * Vector2(WIDE, HIGH)
			var far := here.distance_to(at) / CLOTH
			if far < 1.0:
				var old := _smoke.get_pixel(x, y).r
				_smoke.set_pixel(x, y, Color(minf(old + (1.0 - far * far) * 0.5, 1.0), 0, 0))
	_smoke_texture.update(_smoke)


func _on_began() -> void:
	_was = Vector2.INF
	_next = 1.2
	_idle = 0.0
	away = 1.7
	set_process(true)
	if is_known:
		away = BACK + 0.3
		_voice.speak("moby_inn/whale")
	elif had == 0:
		Captions.say(self, "“Such unaccountable masses of shades and shadows.” Somebody has hung a cloth and a lamp by it.")


func _on_finished() -> void:
	if not _voice.is_inside_tree(): # The floor is being left.
		return
	_cloth.hide()
	_voice.quiet()
	_lamp_x = -0.9 if _lamp_x < 0.0 else 0.9
	_place()
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_point += Vector2(motion.screen_relative.x, -motion.screen_relative.y) * 0.0022 * maxf(away, 0.9)
		_point = _point.clamp(Vector2(-WIDE, -HIGH) / 2.0, Vector2(WIDE, HIGH) / 2.0)


func _process(delta: float) -> void:
	var stick := _station.stick()
	var before := _lamp_x
	_lamp_x = clampf(_lamp_x + stick.x * delta * 1.1, -1.3, 1.3)
	_lamp_went += absf(_lamp_x - before)
	away = clampf(away + stick.y * delta * 1.2, NEAR, FAR)
	_point += Input.get_vector(&"look_left", &"look_right", &"look_down", &"look_up") * delta * 1.4
	_point = _point.clamp(Vector2(-WIDE, -HIGH) / 2.0, Vector2(WIDE, HIGH) / 2.0)
	var reach := away < 2.3
	_cloth.visible = reach
	var holding := reach and (_station.is_held() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	_cloth.position = Vector3(_point.x, MIDDLE + _point.y, 0.085 if holding else 0.16)
	_rub -= delta
	if holding and (_was == Vector2.INF or _was.distance_to(_point) > 0.03):
		var from := _point if _was == Vector2.INF else _was
		for i: int in ceili(from.distance_to(_point) / 0.08) + 1:
			rub(from.move_toward(_point, i * 0.08))
		_was = _point
		_idle = 0.0
		if _rub <= 0.0:
			_rub = 0.42
			sound("moby_inn_wipe", _cloth.position, -13.0, randf_range(0.9, 1.1))
	elif not holding:
		_was = Vector2.INF
	_place()
	_next -= delta
	_idle += delta
	if not is_known and _next <= 0.0:
		_think()


func _place() -> void:
	_lamp.position = Vector3(_lamp_x, 0.648, 0.26 if _station.in_use() else 0.17)
	# From close by, the eyes go where the cloth is.
	var close := clampf(1.0 - (away - NEAR) / 1.4, 0.0, 1.0)
	var eye := Vector3(_point.x * close * 0.7, 1.58 + _point.y * close * 0.45, away)
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(_point.x * close * 0.85, MIDDLE + _point.y * close * 0.6, 0) - eye), eye - _station.position)


func _think() -> void:
	var idea := IDEAS[had]
	var rubbed := wiped()
	if rubbed < float(idea.wiped):
		_hint("The cloth is there. Hold [Space] and rub." if had == 0 else "More of the smoke will come off.")
	elif idea.has("lamp") and _lamp_went < float(idea.lamp):
		_hint("Try the lamp from the other side.")
	elif idea.has("window") and not is_window_open:
		_hint("It wants more light. There is a little window toward the back, behind you.")
	elif idea.has("back") and away < BACK:
		_hint("Too near. Stand back from it.")
	else:
		_have_idea()


func _hint(text: String) -> void:
	if _idle > 5.0:
		_idle = 0.0
		Captions.say(self, text)


func _have_idea() -> void:
	var id := String(IDEAS[had].id)
	had += 1
	_next = PAUSE
	_idle = 0.0
	if id != "whale":
		_show_idea(had - 1, true)
		sound("moby_inn_creak_%d" % (had % 3), Vector3(0, MIDDLE, 0), -16.0, 0.7)
		_voice.speak("moby_inn/" + id)
		return
	is_known = true
	_station.prompt = "Look at the whale"
	sound("moby_inn_whale", Vector3(0, MIDDLE, 0), -5.0)
	create_tween().tween_property(_look, "shader_parameter/known", 1.0, 5.5)
	fact("moby_inn_painting")
	_voice.speak("moby_inn/leviathan")
	await get_tree().create_timer(6.5, false).timeout
	if _station.in_use():
		_voice.speak("moby_inn/whale")


func _show_idea(index: int, slowly := false) -> void:
	index = clampi(index, 0, IDEAS.size() - 2)
	var now := load(MobyInnParts.PICTURES + String(IDEAS[index].id) + ".jpg") as Texture2D
	var before := _look.get_shader_parameter(&"idea") as Texture2D
	_look.set_shader_parameter(&"idea_before", before if slowly and before != null else now)
	_look.set_shader_parameter(&"idea", now)
	_look.set_shader_parameter(&"turning", 0.0 if slowly else 1.0)
	if slowly:
		var tween := create_tween().set_parallel()
		tween.tween_property(_look, "shader_parameter/turning", 1.0, 2.2)
		tween.tween_property(_look, "shader_parameter/guessing", 1.0, 2.2)
	else:
		_look.set_shader_parameter(&"guessing", 1.0 if had > 0 else 0.0)


static func _frame() -> Array:
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		for step: Array in [[0.11, 0.05, 0.0, "#2a1c12 r0.6"], [0.055, 0.075, 0.02, "#4a331d r0.5"], [0.018, 0.085, -0.035, "#7a5f34 r0.5 m0.5"]]:
			var w: float = step[0]
			var d: float = step[1]
			var out: float = step[2]
			parts.append(HotelParts.box(WIDE + 0.2, w, d, 0, side * (HIGH / 2.0 + 0.05 + out) - w / 2.0, d / 2.0, step[3], 0.006))
			parts.append(HotelParts.box(w, HIGH + 0.2, d, side * (WIDE / 2.0 + 0.05 + out), -HIGH / 2.0 - 0.1, d / 2.0, step[3], 0.006))
		parts.append(HotelParts.box(0.3, 0.045, 0.16, side * 0.9, -0.965, 0.10, "#33241a r0.7")) # Brackets for the lamp
	parts.append(HotelParts.box(2.75, 0.022, 0.17, 0, -0.925, 0.17, "#33241a r0.7", 0.005))
	return parts


static func _hand_lamp() -> Array:
	return [
		HotelParts.lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.058, 0.012), Vector2(0.03, 0.022), Vector2(0.045, 0.045), Vector2(0.045, 0.075), Vector2(0.018, 0.092), Vector2(0.014, 0.105), Vector2(0, 0.105)] as Array[Vector2], 0, 0, 0, MobyInnParts.BRASS),
		HotelParts.tube([Vector3(0.05, 0.02, 0), Vector3(0.09, 0.03, 0), Vector3(0.09, 0.07, 0), Vector3(0.045, 0.07, 0)] as Array[Vector3], 0.005, MobyInnParts.BRASS),
		HotelParts.lathe([Vector2(0, 0), Vector2(0.008, 0.012), Vector2(0.006, 0.03), Vector2(0, 0.055)] as Array[Vector2], 0, 0.105, 0, "#ffb45e g3"),
	]
