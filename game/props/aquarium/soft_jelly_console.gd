class_name JellyConsole
extends Prop
## Plays the jelly columns: by hand from its row of pearls, or by itself.
## It also holds the "jellies" tank that the lighting desk talks to.

const SETTINGS: Array[String] = ["Off", "Drift", "Lullaby"]
const TURNS: Array[float] = [0.95, 0.0, -0.95]
## Notes that lie well together, from the lowest up.
const CHORDS: Array[Array] = [[0, 3], [2, 5], [0, 2, 4], [1, 4, 6], [2, 4], [0, 3, 5], [1, 3, 6], [2, 3, 5]]
## [column, beats]. The last note was never written in.
const LULLABY: Array[Array] = [
	[4, 2], [3, 1], [2, 2], [1, 1], [2, 1], [3, 1], [4, 1], [3, 3],
	[4, 2], [5, 1], [6, 2], [5, 1], [4, 1], [3, 1], [2, 1], [3, 3],
	[4, 2], [3, 1], [2, 2], [1, 1], [2, 1], [3, 1], [5, 1], [4, 3],
	[3, 2], [4, 1], [1, 2], [2, 1], [1, 1], [0, 1], [1, 1], [3, 3],
]
const MISSING := 2
const BEAT_SECONDS := 0.86
const TOP := Vector3(0, 1.005, 0)
const TILT := 0.42
## How far the player has to go before the last note comes.
const WALKED_OFF := 6.0
const EARSHOT := 15.0

var setting := 0
## The lullaby has been played and still wants its last note.
var owed := false

var _at := 0
var _wait := 0.0
var _alone := 0.0
var _chosen := 2
var _dial: Node3D
var _dial_handle: Interactable
var _pearls: Array[StandardMaterial3D] = []
var _pearl_places: Array[Vector3] = []
var _marker: MeshInstance3D
var _station: PropStation


func _ready() -> void:
	remember()
	var jellies := JellyTank.new()
	jellies.name = "Jellies"
	jellies.tank_id = "jellies"
	jellies.top_level = true
	add_child(jellies)
	jellies.global_position = Vector3(0, global_position.y, 0)
	var top := pivot(TOP)
	top.rotation.x = TILT
	_build(top)
	_station = station("Play the columns", "1 to 7: play   Left, right: choose   Space: play",
			Vector3(0.8, 0.2, 0.26), Vector3(0, 1.12, -0.14), Vector3(0, 1.62, 0.72), Vector3(0, 1.18, -0.9))
	_station.field_of_view = 72.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: _marker.show())
	_station.finished.connect(func() -> void: _marker.hide())
	_turn_to(setting, true)


func _process(delta: float) -> void:
	if _pearls.is_empty():
		return
	if owed:
		_wait_for_quiet(delta)
	if setting == 0:
		return
	_wait -= delta
	if _wait <= 0.0:
		if setting == 1:
			_drift()
		else:
			_next_note()


## The columns by note, low to high.
func columns() -> Array[JellyColumn]:
	var result: Array[JellyColumn] = []
	result.assign(get_tree().get_nodes_in_group(JellyColumn.GROUP))
	result.sort_custom(func(a: JellyColumn, b: JellyColumn) -> bool: return a.note < b.note)
	return result


func play(note: int, seconds: float, rise := 2.0) -> void:
	for column: JellyColumn in columns():
		if column.note == note:
			column.sing(seconds, rise)
	if note < _pearls.size():
		_pearls[note].emission_energy_multiplier = 2.2
		create_tween().tween_property(_pearls[note], "emission_energy_multiplier", 0.3, seconds + 0.8)


func turn_dial() -> void:
	_turn_to((setting + 1) % SETTINGS.size())
	sound("click", TOP, -8.0, 0.7)
	fact("jelly_console_" + SETTINGS[setting].to_lower())


func capture() -> Variant:
	return {"setting": setting, "owed": owed}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	owed = bool(saved.get("owed", false))
	_turn_to(clampi(int(saved.get("setting", 0)), 0, SETTINGS.size() - 1), true)


func _turn_to(new_setting: int, instant := false) -> void:
	setting = new_setting
	_at = 0
	_wait = 1.2
	if setting == 2:
		owed = false
	for column: JellyColumn in columns():
		if not instant and setting != 1:
			column.hush()
	_dial_handle.prompt = "Turn the dial (%s)" % SETTINGS[setting]
	if instant:
		_dial.rotation.y = TURNS[setting]
	else:
		create_tween().tween_property(_dial, "rotation:y", TURNS[setting], 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Slow chords that never come round the same way.
func _drift() -> void:
	var chord := CHORDS[randi() % CHORDS.size()]
	var long := randf_range(4.5, 7.5)
	for i: int in chord.size():
		create_tween().tween_callback(play.bind(chord[i], long, 0.55)).set_delay(i * randf_range(0.5, 1.3) + 0.01)
	_wait = long + randf_range(1.0, 3.5)


func _next_note() -> void:
	if _at >= LULLABY.size():
		_turn_to(0)
		owed = true
		_alone = 0.0
		return
	var note := LULLABY[_at]
	var slowing := 1.0 + 0.5 * maxf(0.0, (_at - LULLABY.size() + 5) / 5.0)
	var long := float(note[1]) * BEAT_SECONDS * slowing
	play(note[0], long * 0.8)
	_at += 1
	_wait = long


## Comes only when the player has gone off, but can still hear.
func _wait_for_quiet(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var away := player.global_position - global_position
	var is_off := absf(away.y) < 2.0 and away.length() > WALKED_OFF and away.length() < EARSHOT and player.station == null
	_alone = _alone + delta if is_off else 0.0
	if _alone > 2.5:
		owed = false
		play(MISSING, 5.5, 0.6)
		fact("jelly_last_note")


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < _pearls.size():
		_choose(picked)
		_play_by_hand()
	elif event.is_action_pressed(&"left"):
		_choose(maxi(_chosen - 1, 0))
	elif event.is_action_pressed(&"right"):
		_choose(mini(_chosen + 1, _pearls.size() - 1))
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		_play_by_hand()


func _play_by_hand() -> void:
	if setting != 0:
		_turn_to(0)
	play(_chosen, 1.7)
	if _chosen == MISSING:
		owed = false # Somebody has finished it.


func _choose(which: int) -> void:
	_chosen = which
	_marker.position = _pearl_places[which] - Vector3(0, 0.004, 0)


func _build(top: Node3D) -> void:
	_dial = pivot(Vector3(0, 0.0235, 0.17), top)
	_dial.scale = Vector3.ONE * 1.45
	lathe([Vector2(0.052, 0), Vector2(0.052, 0.012), Vector2(0.044, 0.016), Vector2(0.04, 0.036), Vector2(0.034, 0.04), Vector2(0, 0.04)],
			Vector3.ZERO, "aq_brass", _dial)
	rounded(Vector3(0.012, 0.014, 0.086), 0.005, Vector3(0, 0.043, -0.006), "#f0ead8 r0.4", _dial)
	for i: int in SETTINGS.size():
		var way := Vector3(-sin(TURNS[i]), 0, -cos(TURNS[i]))
		var label := words(SETTINGS[i].to_upper(), 0.03, _dial.position + Vector3(0, 0.001, 0) + way * Vector3(0.19, 0, 0.125), Color(0.78, 0.76, 0.68), "", top)
		label.rotation.x = -PI / 2.0
	_dial_handle = handle("Turn the dial", Vector3(0.34, 0.2, 0.2), Vector3(0, 0.99, 0.2), func(_player: Player) -> void: turn_dial())
	_dial_handle.name = "Dial"
	for i: int in JellyColumn.COLORS.size():
		var turn := lerpf(-1.05, 1.05, i / 6.0)
		var at := Vector3(sin(turn) * 0.27, 0.024, 0.05 - cos(turn) * 0.25)
		var pearl := StandardMaterial3D.new()
		pearl.albedo_color = Color(0.93, 0.9, 0.86).lerp(JellyColumn.COLORS[i], 0.12)
		pearl.roughness = 0.18
		pearl.emission_enabled = true
		pearl.emission = JellyColumn.COLORS[i].lerp(Color.WHITE, 0.25)
		pearl.emission_energy_multiplier = 0.3
		part(Shapes.sphere(Vector3(0.05, 0.04, 0.05), pearl, 16), at, top)
		_pearls.append(pearl)
		_pearl_places.append(at)
	_marker = lathe([Vector2(0.03, 0), Vector2(0.036, 0), Vector2(0.036, 0.004), Vector2(0.03, 0.004), Vector2(0.03, 0)],
			_pearl_places[_chosen], "#fff4d8 g1.5", top)
	_marker.hide()
