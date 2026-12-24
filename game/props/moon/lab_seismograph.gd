class_name MoonLabSeismograph
extends Prop
## A drum of paper with a pen on it. The pen draws whatever shakes the ground: other parts' "thump" news,
## the player's own landings, and something very small and far down, every two minutes to the second.
##
## The trace follows only from the list of shakes, so the pen catches up when somebody comes to look.

const WIDE := 1024 # Pixels once around the drum,
const HIGH := 336 # and along it.
const TURN := 40.0 # Seconds for a turn.
const LINES := 14 # Turns before the sheet is full.
const SHEET := TURN * LINES
const GAP := HIGH / float(LINES + 1)
const QUAKE_EVERY := 3.0 * TURN # So they stand in a column, which nothing natural would do.
const QUAKE_AT := 9.0
const KNOCKS := 7
const RADIUS := 0.155
const LONG := 0.74
const PEN_TURN := 0.55 # Where around the drum the pen touches: at the front, high up.
const NEAR := 7.0
const BUDGET := 260 # Columns drawn in a frame at most.

## Seconds this instrument has run.
var time := 47.0
## [when, how strongly the pen moves in pixels, how long it goes on]
var shakes: Array[Vector3] = []
var sheet := 0

var _drawn := 0 # Columns, since the beginning.
var _image: Image
var _picture: ImageTexture
var _drum: Node3D
var _arm: Node3D
var _look: ShaderMaterial
var _ticking: AudioStreamPlayer3D
var _player: Player
var _pen_y := 0.0
var _wait := 0.0


func _ready() -> void:
	add_to_group(&"moon_lab_seismograph")
	_image = Image.create(WIDE, HIGH, false, Image.FORMAT_L8)
	_picture = ImageTexture.create_from_image(_image)
	_look = ShaderMaterial.new()
	_look.shader = preload("lab_drum.gdshader")
	_look.set_shader_parameter(&"trace", _picture)
	_look.set_shader_parameter(&"half_long", LONG / 2.0)
	var holder := pivot(Vector3(0, 1.0, -0.08))
	holder.rotation.z = -PI / 2.0 # The drum's own up is along +X.
	_drum = pivot(Vector3.ZERO, holder)
	var paper := CylinderMesh.new()
	paper.top_radius = RADIUS
	paper.bottom_radius = RADIUS
	paper.height = LONG
	paper.radial_segments = 48
	paper.rings = 0
	paper.material = _look
	part(paper, Vector3.ZERO, _drum)
	for y: float in [-1.0, 1.0]:
		cylinder(RADIUS + 0.004, 0.014, Vector3(0, y * (LONG / 2.0 + 0.003), 0), "#b4b9bb r0.3 m0.8", _drum)
		cylinder(0.018, 0.08, Vector3(0, y * (LONG / 2.0 + 0.04), 0), "#8b9194 r0.4 m0.7", _drum)
		for i: int in 3: # So that it can be seen to turn.
			cylinder(0.02, 0.004, Vector3(sin(TAU * i / 3.0) * 0.1, y * (LONG / 2.0 + 0.012), cos(TAU * i / 3.0) * 0.1), "#2a2d2e r0.7", _drum)
	# The pen rides on a rail in front.
	var touch := Vector3(0, 1.0 + sin(PEN_TURN) * RADIUS, -0.08 + cos(PEN_TURN) * RADIUS)
	cylinder(0.008, 0.86, Vector3(0, 1.0 + 0.16, 0.13), "#8b9194 r0.3 m0.8").rotation.z = PI / 2.0
	for x: float in [-0.42, 0.42]:
		rounded(Vector3(0.03, 0.4, 0.03), 0.008, Vector3(x, 0.97, 0.13), "#dfe2dc r0.45")
	_arm = pivot(Vector3(0, touch.y, touch.z))
	rounded(Vector3(0.05, 0.045, 0.045), 0.01, Vector3(0, 1.16 - touch.y, 0.13 - touch.z), "#d2571e r0.5", _arm)
	tube([Vector3(0, 1.16 - touch.y, 0.13 - touch.z), Vector3(0, 0.035, 0.035), Vector3(0, 0.001, 0.001)], 0.003, "#b4b9bb r0.38 m0.75", _arm)
	ball(0.006, Vector3(0, 0.006, 0.006), "#16204a r0.4", _arm)
	words("GROUND MOTION     INSTRUMENTS, 60 M SOUTH", 0.022, Vector3(0, 0.81, 0.105), Color("2a2d2e"), "sign").rotation.x = -0.3
	var close := station("Look at the paper", "[Esc]  Step back", Vector3(0.8, 0.36, 0.4), Vector3(0, 1.0, -0.06), Vector3(0, 1.42, 0.36), Vector3(0, 1.04, 0.0))
	close.field_of_view = 58.0
	close.began.connect(_read)
	var stamp := handle("Hit the desk", Vector3(1.4, 0.06, 0.2), Vector3(0, 0.76, 0.26), func(_who: Player) -> void:
		sound("thud", Vector3(0, 0.8, 0.2), -6.0)
		_shake(Vector3(-14, 0, 62) + MoonBase.middle + Vector3(9, 0, 0), 0.32))
	stamp.name = "Desk"
	_ticking = loop("loop_moon_lab_drum", Vector3(0.4, 1.0, 0), -18.0, 6.0)
	remember()
	_new_sheet()
	FloorManager.when_complete(_join)


func _join() -> void:
	var base := MoonBase.of(self)
	if base == null:
		return
	base.news.connect(_on_news)
	_player = base.player()
	if _player != null:
		_player.landed.connect(_on_landed)
		_player.stepped.connect(_on_stepped)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.landed.disconnect(_on_landed)
		_player.stepped.disconnect(_on_stepped)


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"thump":
		_shake(about.get("at", global_position), float(about.get("size", 0.3)))


## Coming down is told to everyone. It comes back here as news.
func _on_landed(speed: float) -> void:
	var base := MoonBase.of(self)
	if speed > 1.0 and base != null and not base.player_place().is_empty():
		base.tell(&"thump", {"at": _player.global_position, "size": clampf((speed - 0.6) / 6.0, 0.05, 1.0), "player": true})


## Footsteps are felt only right beside the instrument.
func _on_stepped(_speed: float) -> void:
	if _player.global_position.distance_to(ear()) < 14.0:
		_shake(_player.global_position, 0.05)


## Where the instrument outside is.
static func ear() -> Vector3:
	return MoonBase.middle + Vector3(-16.4, -3.5, 60.4)


func _shake(at: Vector3, size: float) -> void:
	var away := Vector2(at.x - ear().x, at.z - ear().z).length()
	# Dry rock swallows nothing, so everything rings on for a long time.
	shakes.append(Vector3(time + away / 900.0, 70.0 * size / (1.0 + away / 55.0), 1.2 + 9.0 * size))
	if shakes.size() > 300:
		shakes = shakes.slice(-200)


func _process(delta: float) -> void:
	time += delta
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < NEAR
	if _ticking.playing != near:
		_ticking.playing = near
	if not near:
		return
	_catch_up(BUDGET)
	_drum.rotation.y = -TAU * time / TURN + PI / 2.0 - PEN_TURN
	_arm.position.x = (_pen_y / HIGH - 0.5) * LONG


## Draws what is missing, and starts a new sheet when one is full.
func _catch_up(budget: int) -> void:
	var goal := int(time / TURN * WIDE)
	var first := int(time / SHEET) * LINES * WIDE
	if first / (LINES * WIDE) != sheet:
		sound("moon_lab_print", Vector3(0, 1.0, 0), -10.0, 1.2)
		sheet = first / (LINES * WIDE)
		_new_sheet()
	_drawn = maxi(_drawn, first)
	if _drawn >= goal:
		return
	var end := mini(goal, _drawn + budget)
	var active := shakes.filter(func(shake: Vector3) -> bool: return shake.x < end * TURN / WIDE and shake.x + shake.z * 1.6 > _drawn * TURN / WIDE)
	while _drawn < end:
		_draw(_drawn, active)
		_drawn += 1
	_picture.update(_image)


func _new_sheet() -> void:
	_image.fill(Color.BLACK)
	_drawn = sheet * LINES * WIDE
	_picture.update(_image)


## One column of the trace.
func _draw(column: int, active: Array) -> void:
	var when := column * TURN / WIDE
	var amount := 0.45
	for shake: Vector3 in active:
		var since := when - shake.x
		if since >= 0.0 and since < shake.z * 1.6:
			amount += shake.y * exp(-3.2 * since / shake.z) * minf(1.0, 0.4 + since * 4.0)
	var quake := fposmod(when - QUAKE_AT, QUAKE_EVERY)
	if quake < KNOCKS * 0.9:
		amount += 6.5 * exp(-9.0 * fmod(quake, 0.9))
	var line := (column / WIDE) % LINES
	var middle := (line + 1 + float(column % WIDE) / WIDE) * GAP - GAP * 0.5
	var up := amount * (0.25 + 0.75 * _dice(column * 2))
	var down := amount * (0.25 + 0.75 * _dice(column * 2 + 1))
	var top := clampi(roundi(middle - up), 0, HIGH - 1)
	var bottom := clampi(roundi(middle + down), 0, HIGH - 1)
	for y: int in range(top, bottom + 1):
		_image.set_pixel(column % WIDE, y, Color.WHITE)
	_pen_y = middle + (up if column % 2 == 0 else -down)


static func _dice(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


func _read() -> void:
	var recent := shakes.filter(func(shake: Vector3) -> bool: return shake.y > 1.5 and time - shake.x < 30.0)
	if not recent.is_empty():
		var last := recent.back() as Vector3
		Captions.say(self, "%s That was %d seconds ago." % ["A big one, still ringing." if last.y > 12.0 else "A small bump.", maxi(roundi(time - last.x), 1)])
	elif time > QUAKE_AT + QUAKE_EVERY:
		Captions.say(self, "Quiet. Except those little ones, seven at a time, always in the same column.")
	else:
		Captions.say(self, "Quiet. Try jumping.")


## How far the pen is swinging right now, for tests.
func swing() -> float:
	var most := 0.0
	for shake: Vector3 in shakes:
		if time >= shake.x:
			most = maxf(most, shake.y * exp(-3.2 * (time - shake.x) / shake.z))
	return most


func capture() -> Variant:
	var kept_shakes: Array = []
	for shake: Vector3 in shakes:
		if time - shake.x < SHEET:
			kept_shakes.append([shake.x, shake.y, shake.z])
	return {"time": time, "shakes": kept_shakes}


func restore(state: Variant) -> void:
	time = float(state.get("time", time))
	shakes.clear()
	for row: Array in state.get("shakes", []):
		shakes.append(Vector3(row[0], row[1], row[2]))
	sheet = int(time / SHEET)
	_new_sheet()
