class_name HauntedHarp
extends Prop
## A harp to run a hand across. The strings are tuned to the waltz. One or two of
## them sound by themselves when the player is not looking. The player's side is +Z.

const COUNT := 24
const LOWEST := 45
const SCALE: Array[int] = [0, 2, 3, 5, 7, 8, 11] ## A minor, with its leading note.
const SAMPLES: Array[int] = [48, 60, 72, 84]
const KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON, KEY_APOSTROPHE,
	KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BACKSLASH]

var plucked := 0

var _strings: Array[MeshInstance3D] = []
var _tweens: Array[Tween] = []
var _station: PropStation
var _last := Vector2.INF


## Where a string meets the soundboard and the neck.
static func ends(which: int) -> Array[Vector3]:
	var t := which / float(COUNT - 1)
	return [Vector3(lerpf(-0.3, 0.36, t), lerpf(0.36, 1.08, t), 0), Vector3(lerpf(-0.3, 0.36, t), lerpf(1.63, 1.4, t) - 0.13 * sin(t * PI), 0)]


func _ready() -> void:
	for i: int in COUNT:
		var place := ends(i)
		var tall := place[1].y - place[0].y
		var paint := "#d9cfb4 r0.4"
		match i % 7:
			2:
				paint = "#a02a24 r0.4"
			5:
				paint = "#23305e r0.4"
		var string := part(Blocks.cylinder_mesh(Vector3(0.0034 - i * 0.00007, tall, 0.0034 - i * 0.00007), paint), (place[0] + place[1]) / 2.0)
		string.visibility_range_end = 12.0
		_strings.append(string)
		_tweens.append(null)
	_station = station("Play the harp", "Draw the mouse across the strings, or [A] to ['] and [Q] to [\\]      [Esc]  Leave", Vector3(0.8, 1.3, 0.3), Vector3(0, 1.05, 0), Vector3(0.05, 1.34, 0.92), Vector3(0.03, 1.05, 0))
	_station.wants_mouse = true
	_station.field_of_view = 58.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _last = Vector2.INF)
	HauntedWaltzStrip.add_to(self, 4, Vector3(0.02, 1.12, 0.006), Vector3(0, 0, 0.35), true)
	HauntedHouse.behind_back(self, 31.0, Vector3(0, 1.1, 0), _stray)
	Blocks.light_from_probes(self)


func note_of(which: int) -> int:
	return LOWEST + 12 * (which / 7) + SCALE[which % 7]


func pluck(which: int, force := 1.0) -> void:
	plucked += 1
	var note := note_of(which)
	var best := SAMPLES[0]
	for own: int in SAMPLES:
		if absi(own - note) < absi(best - note):
			best = own
	sound("haunted_parlor_harp_%d" % best, _strings[which].position, linear_to_db(clampf(force, 0.1, 1.0)) - 5.0, pow(2.0, (note - best) / 12.0))
	if _tweens[which] != null:
		_tweens[which].kill()
	var string := _strings[which]
	var home := ends(which)[0].x
	string.position.x = home + 0.004
	_tweens[which] = create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tweens[which].tween_property(string, ^"position:x", home, 1.1)


func _stray() -> void:
	var house := HauntedHouse.of(self)
	if house != null and house.player_place() == "music" and randf() < 0.5:
		var first := randi_range(5, COUNT - 6)
		for i: int in randi_range(1, 4):
			pluck(first + i * 2 - (i % 2), 0.25)
			await get_tree().create_timer(0.3, false).timeout


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var which := KEYS.find(key.physical_keycode)
		if which >= 0 and which < COUNT:
			pluck(which)
	var motion := event as InputEventMouseMotion
	if motion != null:
		_sweep(motion.position)
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var at := _under(click.position)
		for i: int in COUNT:
			if absf(at.x - ends(i)[0].x) < 0.014 and _spans(i, at.y):
				pluck(i)
				return


## Plucks every string between where the hand was and where it is.
func _sweep(mouse: Vector2) -> void:
	var at := _under(mouse)
	if _last != Vector2.INF and at != Vector2.INF:
		for i: int in COUNT:
			var x := ends(i)[0].x
			if (x - _last.x) * (x - at.x) < 0.0 and _spans(i, lerpf(_last.y, at.y, 0.5)):
				pluck(i, clampf(0.35 + absf(at.x - _last.x) * 5.0, 0.35, 1.0))
	_last = at


func _spans(which: int, y: float) -> bool:
	return y > ends(which)[0].y and y < ends(which)[1].y


func _under(mouse: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(global_basis.z.normalized(), global_position).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return Vector2.INF
	var local := to_local(hit)
	return Vector2(local.x, local.y)
