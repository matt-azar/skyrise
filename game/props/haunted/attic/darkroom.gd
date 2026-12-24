class_name HauntedDarkroom
extends HauntedAtticProp
## Mr. Finch's darkroom: a red lamp and three trays. It prints an exposed plate
## in hand, or else the next picture on the box camera's roll. Prints hang on
## the line, and the last eight are kept with the house.

const GROUP := &"haunted_darkroom"
const TRAYS: Array[Vector3] = [Vector3(-0.42, 0.93, 0.08), Vector3(0.0, 0.93, 0.08), Vector3(0.42, 0.93, 0.08)]
const KEEP_PRINTS := 8
const KEEP_FILM := 8
const ROCK_SECONDS := 7.0

## Pictures not printed yet: {"picture", "caption", "who", "finch"}.
var film: Array = []
var prints: Array = []
var memory: Dictionary = {}

var _station: PropStation
var _paper: Node3D
var _image: StandardMaterial3D
var _white: StandardMaterial3D
var _line: Node3D
var _count: Label3D
var _now: Dictionary = {}
var _tray := -1
var _bath := 0.0
var _slosh := 0.0
var _busy := false
var _armed := false
var _voice: Voice
var _glow: OmniLight3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_glow = lamp(Vector3(0.0, 1.95, 0.3), Color("ff2c16"), 1.3, 3.0)
	_white = paint(Color("efe6d0"))
	_paper = pivot(TRAYS[0])
	sheet(Vector2(0.27, 0.21), _white, Vector3.ZERO, _paper).rotation.x = -PI / 2.0
	_image = StandardMaterial3D.new()
	_image.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_image.roughness = 0.4
	sheet(Vector2(0.24, 0.18), _image, Vector3(0, 0.001, 0), _paper).rotation.x = -PI / 2.0
	_paper.hide()
	_line = pivot(Vector3(0, 1.86, 0.02))
	tube([Vector3(-1.1, 1.9, 0.02), Vector3(-0.5, 1.872, 0.02), Vector3(0, 1.862, 0.02), Vector3(0.5, 1.872, 0.02), Vector3(1.1, 1.9, 0.02)], 0.003, "#a08a5e r0.95")
	_count = words("", 0.034, Vector3(0.86, 1.36, -0.13), Color("ffb0a0"), "hand")
	_voice = Voice.add_to(self, Vector3(0.6, 1.5, 0.9))
	_station = station("Print a picture", "", Vector3(1.3, 0.3, 0.5), Vector3(0, 1.0, 0.08), Vector3(0, 1.52, 0.56), Vector3(0, 0.93, 0.08))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			next_tray())
	_station.began.connect(_begin)
	show_film()
	set_process(false)


func show_film() -> void:
	_count.text = "%d on the roll" % film.size() if not film.is_empty() else ""


func _begin() -> void:
	if _tray >= 0: # Still in the bath from last time.
		_station.say_hint("[Space]  Rock the tray      [D]  Next tray")
		set_process(true)
		return
	if Hands.has(self, HauntedPlateCamera.EXPOSED):
		_now = Hands.carried(self).data.duplicate()
		Hands.of(_station.player).discard()
	elif not film.is_empty():
		_now = film.pop_front()
		show_film()
	else:
		Captions.say(self, "Nothing to print. The big camera takes a plate, and the box camera is on the shelf.")
		_station.leave.call_deferred()
		return
	_station.say_hint("[Space]  Rock the tray      [D]  Next tray")
	var shot := HauntedFilm.unpack(_now.get("picture", ""))
	_image.albedo_texture = ImageTexture.create_from_image(shot) if shot != null else null
	_bath = 0.0
	_tray = 0
	_show_bath()
	_paper.position = TRAYS[0] + Vector3(-0.3, 0.2, 0)
	_paper.show()
	create_tween().tween_property(_paper, ^"position", TRAYS[0], 0.6).set_trans(Tween.TRANS_SINE)
	sound("hotel_slosh", TRAYS[0], -14.0)
	Captions.say(self, "Into the developer. It is quite blank.")
	set_process(true)


func _process(delta: float) -> void:
	if _tray != 0:
		set_process(false)
		return
	if not _station.is_held():
		_paper.rotation.z = lerpf(_paper.rotation.z, 0.0, 6.0 * delta)
		return
	rock(delta)
	_slosh -= delta
	_paper.rotation.z = sin(Time.get_ticks_msec() * 0.0045) * 0.05
	if _slosh <= 0.0:
		_slosh = 1.4
		sound("hotel_slosh", TRAYS[0], -16.0, randf_range(0.9, 1.1))


func rock(seconds: float) -> void:
	var before := _bath
	_bath = minf(_bath + seconds / ROCK_SECONDS, 1.35)
	_show_bath()
	if before < 0.55 and _bath >= 0.55 and _now.get("finch", false):
		Captions.say(self, "The chair comes first. Then the man in it.")
	elif before < 0.7 and _bath >= 0.7 and not String(_now.get("who", "")).is_empty():
		Captions.say(self, "There was nobody there when you took this.")
	elif before < 1.0 and _bath >= 1.0:
		Captions.say(self, "There it is. Next tray.")


## The picture comes up out of the white, a little dark if it is left in.
func _show_bath() -> void:
	var tone := 1.0 - clampf((_bath - 1.05) / 0.3, 0.0, 1.0) * 0.35
	_image.albedo_color = Color(HauntedFilm.TINT.r * tone, HauntedFilm.TINT.g * tone, HauntedFilm.TINT.b * tone, smoothstep(0.1, 1.0, _bath))


func next_tray() -> void:
	if _busy or _tray < 0:
		return
	if _tray == 0 and _bath < 0.85:
		Captions.say(self, "Not yet. Rock the tray.")
		return
	_busy = true
	_tray += 1
	if _tray < TRAYS.size():
		var move := create_tween().set_trans(Tween.TRANS_SINE)
		move.tween_property(_paper, ^"position", (_paper.position + TRAYS[_tray]) / 2.0 + Vector3.UP * 0.14, 0.35)
		move.tween_property(_paper, ^"position", TRAYS[_tray], 0.35)
		sound("hotel_slosh", TRAYS[_tray], -16.0, 1.2)
		Captions.say(self, "Stop bath. It stops." if _tray == 1 else "Fixer. Now it can bear to be looked at. Then hang it up.")
		await move.finished
	else:
		_hang()
	_busy = false


func _hang() -> void:
	_paper.hide()
	_tray = -1
	prints.append(_now)
	while prints.size() > KEEP_PRINTS:
		var oldest := 0
		while prints[oldest].get("finch", false) and oldest < prints.size() - 1: # That one is kept.
			oldest += 1
		prints.remove_at(oldest)
	hang_prints()
	sound("click", Vector3(0, 1.8, 0), -14.0, 1.4)
	fact("haunted_attic_print")
	var real: bool = _now.get("finch", false)
	var said := String(_now.get("caption", ""))
	_station.leave()
	if not real:
		Captions.say(self, said + ".")
		return
	memory["honest"] = _now.picture
	var at_home := house()
	if at_home == null or at_home.is_rested("finch"):
		return
	at_home.gutter(global_position, 9.0, 3.0)
	var ghost := HauntedGhost.add_to(self, "finch", Vector3(0.95, 0, 1.35), -2.5)
	ghost.watches = true
	ghost.appear(2.0, 0.9)
	var leave := create_tween()
	leave.tween_interval(1.6)
	leave.tween_callback(_voice.speak.bind("haunted_attic/finch_goodbye"))
	leave.tween_interval(5.0)
	leave.tween_callback(func() -> void:
		at_home.rest("finch")
		ghost.fade(3.0))
	leave.tween_interval(3.5)
	leave.tween_callback(ghost.queue_free)


func hang_prints() -> void:
	for old: Node in _line.get_children():
		_line.remove_child(old)
		old.queue_free()
	for i: int in prints.size():
		var entry: Dictionary = prints[i]
		var home := pivot(Vector3(-0.98 + i * 0.28, 0.03 * pow((i - 3.5) / 3.5, 2.0), 0), _line)
		home.rotation.z = [0.02, -0.03, 0.01, 0.03, -0.02, 0.015, -0.01, 0.02][i % 8]
		box(Vector3(0.012, 0.045, 0.012), Vector3(0, -0.005, 0.004), "haunted_wood", home)
		_print(entry, home, Vector3(0, -0.125, 0))
		handle("Take the print", Vector3(0.26, 0.24, 0.04), Vector3(0, -0.125, 0), func(by: Player) -> void: _hold(by, entry), home)


func _print(entry: Dictionary, parent: Node3D, at: Vector3, glow := 0.0) -> void:
	sheet(Vector2(0.262, 0.23), _white, at, parent)
	sheet(Vector2(0.24, 0.18), HauntedFilm.face(entry.get("picture", ""), glow), at + Vector3(0, 0.015, 0.0012), parent)
	words(String(entry.get("caption", "")), 0.02, at + Vector3(0, -0.092, 0.002), Color("3a2a20"), "hand", parent)


## A copy to carry, to hold up against the place itself.
func _hold(by: Player, entry: Dictionary) -> void:
	var held := Held.new(&"finch_print", "Photograph", Vector3(0.24, 0.004, 0.2))
	var lying := pivot(Vector3.ZERO, held)
	lying.rotation.x = -PI / 2.0
	_print(entry, lying, Vector3(0, 0, 0.002), 0.22)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.16, -0.13, -0.4))
	sound("page", Vector3(0, 1.8, 0), -12.0)
	Hands.of(by).take(held)


func capture() -> Variant:
	return {"film": film, "prints": prints, "memory": memory}


func restore(state: Variant) -> void:
	film = (state.get("film", []) as Array).duplicate()
	prints = (state.get("prints", []) as Array).duplicate()
	memory = (state.get("memory", {}) as Dictionary).duplicate()
	show_film()
	hang_prints()
