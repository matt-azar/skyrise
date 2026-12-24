extends WhiteRoomBathFitting
## The bath: one block of marble with a hollow in it. A lever fills it, another
## empties it, and there is room for one. The head end is at -Z.

const FLOOR := 0.15
const FULL := 0.52
const FILL_SECONDS := 24.0
const DRAIN_SECONDS := 13.0
const ACROSS := 0.42
const LONG := 2.15 # How much longer than wide the hollow is.
const RIM := 0.62
## The hollow's half width at some heights.
const INSIDE: Array[Vector2] = [Vector2(0.29, 0.17), Vector2(0.36, 0.3), Vector2(0.39, 0.5), Vector2(0.405, 0.6)]
const SPOUT := Vector3(0.3, 0.83, 0.0)

var level := 0.0 # 0 to 1.
var running := false
var draining := false

var _water: MeshInstance3D
var _stream: MeshInstance3D
var _steam: CPUParticles3D
var _pour: AudioStreamPlayer3D
var _tap: Interactable
var _drain: Interactable
var _levers: Array[Node3D] = []
var _times_in := 0


func _ready() -> void:
	remember()
	var stone := Blocks.material("white_room_bath_marble_white")
	part(rim(Vector2(0.68, 1.18), Vector2(ACROSS, ACROSS * LONG), stone), Vector3(0, RIM, 0))
	part(Shapes.lathe(PackedVector2Array([Vector2(ACROSS, RIM), Vector2(0.405, 0.6), Vector2(0.39, 0.5), Vector2(0.36, 0.3), Vector2(0.29, 0.17), Vector2(0.18, 0.145), Vector2(0.0, 0.14)]), stone, 56, Vector2(1, LONG)), Vector3.ZERO)
	cylinder(0.035, 0.006, Vector3(0, 0.146, 0.5), GOLD)
	_water = water()
	add_child(_water)
	_stream = cylinder(0.014, 1.0, Vector3.ZERO, WATER)
	_steam = steam(self, Vector3(0, 0.7, 0), Vector3(0.26, 0.02, 0.62), 18, 0.42)
	_pour = loop("loop_penthouse_bedroom_bath", Vector3(0.3, 0.4, 0), -7.0, 14.0)
	for side: float in [-1.0, 1.0]:
		var lever := pivot(Vector3(0.56, RIM + 0.075, side * 0.2))
		rounded(Vector3(0.014, 0.014, 0.1), 0.006, Vector3(0, 0, side * 0.035), GOLD, lever)
		ball(0.013, Vector3(0, 0, side * 0.088), GOLD, lever)
		_levers.append(lever)
	_tap = handle("", Vector3(0.16, 0.2, 0.2), Vector3(0.56, RIM + 0.08, 0.23), func(_player: Player) -> void: _run(not running))
	_drain = handle("", Vector3(0.16, 0.2, 0.2), Vector3(0.56, RIM + 0.08, -0.23), func(_player: Player) -> void: _empty(not draining))
	var seat := get_node_or_null(^"Seat1") as Seat
	if seat != null:
		seat.prompt = "Get in the bath"
		seat.used.connect(_get_in)
	live()
	_show()


func more() -> Variant:
	return [level, draining]


func restore_more(state: Variant) -> void:
	var saved := state as Array
	level = float(saved[0])
	draining = bool(saved[1])
	_show()


func _run(now: bool) -> void:
	running = now
	sound("hotel_tap_squeak", _levers[1].position, -14.0, 1.3)
	if now:
		if draining:
			_empty(false)
		_pour.play()
	else:
		_pour.stop()
	_show()


func _empty(now: bool) -> void:
	draining = now
	sound("click", _levers[0].position, -12.0)
	if now and level > 0.05:
		sound("penthouse_bedroom_drain", Vector3(0, 0.2, 0.5), -5.0)
	_show()


func _get_in(_player: Player) -> void:
	_times_in += 1
	if level < 0.3:
		Captions.say(self, "Cold stone, cut for someone lying very still.")
		return
	sound(S + "splash", Vector3(0, 0.5, 0), -6.0, 0.8)
	Captions.say(self, "Exactly as warm as you are. It is hard to say where the water starts." if _times_in == 1 else by_age([
		"From here the mirror is straight ahead. It was meant to be.",
		"Somebody has put the towel within reach.",
		"The water remembers where you sit.",
		"It never gets cold. You could stay.",
	]))


func _process(delta: float) -> void:
	if running:
		level = minf(level + delta / FILL_SECONDS, 1.0)
		_pour.pitch_scale = 0.8 + level * 0.4
	if draining:
		level = maxf(level - delta / DRAIN_SECONDS, 0.0)
	if running and level >= 1.0:
		_run(false)
		Captions.say(self, "It stops by itself, one finger below the edge.")
	_show()


func _show() -> void:
	set_process(running or (draining and level > 0.0))
	_tap.prompt = "Stop the water" if running else "Run a bath"
	_drain.prompt = "Close the drain" if draining else "Open the drain"
	_levers[1].rotation.x = -0.6 if running else 0.0
	_levers[0].rotation.x = 0.6 if draining else 0.0
	var at := lerpf(FLOOR, FULL, level)
	var wide := INSIDE[0].x
	for i: int in INSIDE.size() - 1:
		if at >= INSIDE[i].y:
			wide = remap(at, INSIDE[i].y, INSIDE[i + 1].y, INSIDE[i].x, INSIDE[i + 1].x)
	_water.visible = level > 0.01
	_water.position.y = at
	_water.scale = Vector3(wide, 1, wide * LONG)
	((_water.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"stir", 3.0 if running or draining else 1.0)
	_steam.emitting = level > 0.15
	_steam.position.y = at + 0.12
	_stream.visible = running
	if running:
		_stream.position = Vector3(SPOUT.x, (SPOUT.y + at) / 2.0, 0)
		_stream.scale.y = SPOUT.y - at
