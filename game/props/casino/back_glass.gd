class_name CasinoBackGlass
extends Prop
## One of the Eye's mirrors. Using it puts the camera under level 61's ceiling, to look
## round and closer. Glass number 1 is over the rehearsal table, where there is somebody
## to catch.

const STOREY := 4.0
const SHUTTER := 0.24
const CATCHES := 3
const NEAREST := 15.0
const WITH_BINOCULARS := 7.0
const WIDEST := 68.0
const CALLS: Array[String] = ["Marked cards", "A late bet", "A palmed chip", "A loaded die", "Nobody is cheating"]
const IDLE := "There is nobody to call here. Cases are called at glass 1."

enum Phase { WATCH, CALL, TOLD }

@export var number := "1"
@export var title := "The rehearsal table"
@export var eye: Array = [0.0, 3.6, 0.0] ## In level 61's metres.
@export var look := 0.0 ## Yaw and pitch it begins at, in degrees.
@export var tilt := -60.0
@export var swing: Array = [60.0, 30.0] ## How far it turns from there.
@export var rehearsal := false

var phase := Phase.WATCH

var _station: PropStation
var _cover: MeshInstance3D
var _smoke: ShaderMaterial
var _turn := Vector2.ZERO # Degrees from where it begins.
var _zoom := WIDEST
var _through := false
var _table: CasinoBackTable
var _voice: Voice
var _called := 0
var _visit := 0
var _shutter: Tween


func _ready() -> void:
	var glass := QuadMesh.new()
	glass.size = Vector2(1.44, 0.96)
	var depth := ShaderMaterial.new()
	depth.shader = load("res://game/props/casino/back_mirror.gdshader") as Shader
	depth.set_shader_parameter(&"seed", float(number.to_int()))
	depth.set_shader_parameter(&"glow", [Color("ffcf8e"), Color("ffb864"), Color("ff9a5c"), Color("ffc070"), Color("ffc070")][number.to_int() - 1])
	glass.material = depth
	part(glass, Vector3(0, 0.445, 0)).rotation.x = -PI / 2.0 + deg_to_rad(8.8)
	var plate := BowlingAssembly.new()
	plate.rounded(Vector3(0.6, 0.13, 0.012), 0.004, Vector3(0, 0.2, 0.536), "#d9a441 r0.35 m0.6")
	plate.text(number, 0.09, Vector3(-0.25, 0.2, 0.543), "#2a211a r0.6", "deco")
	plate.text(title.to_upper(), minf(0.042, 0.85 / title.length()), Vector3(0.05, 0.2, 0.543), "#2a211a r0.6", "sign")
	part(plate.build(), Vector3.ZERO)
	_cover = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	_smoke = ShaderMaterial.new()
	_smoke.shader = load("res://game/props/casino/back_glass.gdshader") as Shader
	_smoke.render_priority = 100
	card.material = _smoke
	_cover.mesh = card
	_cover.extra_cull_margin = 16384.0
	_cover.hide()
	add_child(_cover)
	_station = station("Look through glass %s: %s" % [number, title.to_lower()], "", Vector3(1.5, 0.3, 1.0), Vector3(0, 0.5, 0), Vector3(0, 1.45, 0.42), Vector3(0, 0.45, 0))
	_station.began.connect(_begin)
	_station.finished.connect(_leave)
	_station.pressed.connect(_on_pressed)
	if rehearsal:
		_voice = Voice.add_to(self, Vector3(0, 0.6, 0), -2.0)
		_voice.earshot = 40.0
	set_process(false)


func table() -> CasinoBackTable:
	if _table == null and rehearsal:
		_table = get_parent().get_node_or_null(^"BackRehearsal") as CasinoBackTable
	return _table


## Where the camera is while looking through.
func view() -> Transform3D:
	var at := Vector3(float(eye[0]), global_position.y - STOREY + float(eye[1]), float(eye[2]))
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(clampf(tilt + _turn.y, -89.0, 5.0)), deg_to_rad(look + _turn.x), 0)), at)


## For pictures and tests: a case, some seconds into its first round.
func show_moment(trick: String, seat: int, game: String, seconds: float) -> void:
	table().set_case(trick, seat, game)
	table().play()
	for i: int in ceili(seconds * 30.0):
		table()._process(1.0 / 30.0)


func _begin() -> void:
	_visit += 1
	var mine := _visit
	_turn = Vector2.ZERO
	_zoom = 44.0 if rehearsal else WIDEST
	_through = false
	phase = Phase.WATCH
	_station.field_of_view = 60.0
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, -1.0, -0.42)), Vector3(0, 0.95, 0.42))
	_stop_shutter() # It may still be closing from the last visit.
	_cover.hide()
	_smoke.set_shader_parameter(&"shut", 0.0)
	sound("casino_back_glass", Vector3(0, 0.45, 0), -8.0)
	await get_tree().create_timer(Player.STATION_SECONDS * 0.75, false).timeout
	if mine != _visit or not _station.in_use():
		return
	_cover.show()
	_fade(1.0)
	await get_tree().create_timer(SHUTTER, false).timeout
	if mine != _visit or not _station.in_use():
		return
	_through = true
	_aim()
	_fade(0.0)
	set_process(true)
	if table() != null:
		table().new_case()
		_voice.speak("casino_back/eye_start")
	_tell()


func _leave() -> void:
	_visit += 1
	set_process(false)
	Captions.offer(self, [])
	if table() != null:
		table().stop()
		_voice.quiet()
	_stop_shutter()
	if not is_inside_tree():
		return
	if not _through:
		_cover.hide()
		return
	_through = false
	# Dark while the eye comes back up through the floor.
	_smoke.set_shader_parameter(&"shut", 1.0)
	_shutter = create_tween()
	_shutter.tween_interval(Player.STATION_SECONDS * 0.7)
	_shutter.tween_method(_shut, 1.0, 0.0, 0.2)
	_shutter.tween_callback(_cover.hide)


func _fade(to: float) -> void:
	_stop_shutter()
	_shutter = create_tween()
	_shutter.tween_method(_shut, 1.0 - to, to, SHUTTER)


func _stop_shutter() -> void:
	if _shutter != null:
		_shutter.kill()


func _shut(amount: float) -> void:
	_smoke.set_shader_parameter(&"shut", amount)


func _process(delta: float) -> void:
	var pan := Input.get_vector(&"look_left", &"look_right", &"look_down", &"look_up") * 1.4
	var stick := _station.stick()
	pan.x += stick.x
	if pan != Vector2.ZERO:
		_move(Vector2(-pan.x, pan.y) * delta * _zoom * 0.75)
	if stick.y != 0.0:
		_closer(-stick.y * delta * 1.1)
	_aim()


func _on_pressed(event: InputEvent) -> void:
	if not _through:
		return
	if event is InputEventMouseMotion:
		_move((event as InputEventMouseMotion).screen_relative * -rad_to_deg(Player.MOUSE_RADIANS) * Settings.mouse_sensitivity * _zoom / 75.0)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_closer(0.12)
			MOUSE_BUTTON_WHEEL_DOWN:
				_closer(-0.12)
	elif phase == Phase.CALL and Captions.picked(event) >= 0:
		if Captions.picked(event) < CALLS.size():
			call_it(_called, CasinoBackTable.TRICKS[Captions.picked(event)])
	elif event.is_action_pressed(&"fire") and _station.is_held():
		if table() == null:
			Captions.say(self, IDLE, 4.0)
		elif phase == Phase.WATCH:
			_ask()
		elif phase == Phase.CALL:
			_watch()


func _move(by: Vector2) -> void:
	_turn.x = _turn.x + by.x if float(swing[0]) > 170.0 else clampf(_turn.x + by.x, -float(swing[0]), float(swing[0]))
	_turn.y = clampf(_turn.y + by.y, -float(swing[1]), float(swing[1]))


func _closer(by: float) -> void:
	_zoom = clampf(_zoom * (1.0 - by), WITH_BINOCULARS if Hands.has(self, "casino_binoculars") else NEAREST, WIDEST)


func _aim() -> void:
	_station.field_of_view = _zoom
	_station.aim(view())


## Calls whichever seat the middle of the glass is on.
func _ask() -> void:
	var at := view()
	var way := -at.basis.z
	var down := at.origin.y - table().to_global(Vector3(0, CasinoBackTable.TOP, 0)).y
	_called = table().seat_at(at.origin + way * down / maxf(-way.y, 0.05))
	table().mark(_called)
	phase = Phase.CALL
	Captions.offer(self, CALLS)
	sound("click", Vector3.ZERO, -10.0)
	_station.say_hint("The %s seat. What do you call?      [Space]  Keep watching" % CasinoBackTable.NAMES[_called])


func _watch() -> void:
	phase = Phase.WATCH
	Captions.offer(self, [])
	if table() != null:
		table().mark(-1)
	_tell()


## Says that a seat does something, and hears what the pit makes of it.
func call_it(seat: int, trick: String) -> void:
	var answer := table().judge(seat, trick)
	_watch()
	if answer != "right":
		sound("casino_back_wrong", Vector3.ZERO, -16.0)
		_voice.speak("casino_back/eye_" + answer)
		return
	phase = Phase.TOLD
	var book := Casino.book(self, "back")
	book["catches"] = int(book.get("catches", 0)) + 1
	var caught: Array = book.get_or_add("caught", [])
	if trick != "clean" and not trick in caught:
		caught.append(trick)
	table().mark(table().seat if trick != "clean" else -1)
	sound("casino_back_right", Vector3.ZERO, -6.0)
	var done := int(book.catches) == CATCHES
	_voice.speak("casino_back/eye_" + trick)
	_tell()
	var mine := _visit
	await get_tree().create_timer(5.5, false).timeout
	if done:
		Casino.win(self, "eye")
		fact("casino_eye")
	if mine != _visit or not _station.in_use():
		return
	_voice.speak("casino_back/eye_done" if done else "casino_back/eye_next")
	table().new_case()
	_watch()


func _tell() -> void:
	var keys := "[Mouse]  Look      [W] [S]  Closer, farther      "
	if table() == null:
		_station.say_hint("Glass %s: %s      %s[Esc]  Step back" % [number, title.to_lower(), keys])
		return
	var catches := int(Casino.book(self, "back").get("catches", 0))
	_station.say_hint(keys + "[Space]  Call the seat you're looking at      " + ("Right calls: %d of %d" % [catches, CATCHES] if catches < CATCHES else "Right calls: %d" % catches))
