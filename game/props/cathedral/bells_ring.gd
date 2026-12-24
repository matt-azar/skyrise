class_name CathedralBellsRing
extends Prop
## Eight ropes in a circle, and the band that rings them. The player takes one rope, and
## seven ringers nobody sees take the rest. The origin is on the floor in the middle.
##
## The band counts in beats, one for each blow, with an open beat before every
## handstroke lead. A bell sounds two beats after it is pulled. The others keep to
## the beat, and it waits when the player is late, as good ringers would.
##
## Angles are in degrees: 0 mouth down, -180 set at handstroke, 180 set at backstroke.

signal rang(bell: int)
signal over

const GROUP := &"cathedral_bells_ring"
const RADIUS := 1.9
const PULL_BEATS := 2.0 # From the pull to the blow
const STRIKE_AT := 0.64 # The share of a stroke done when the clapper meets the bell
const HOLD := 0.6 # Beats late at which the band waits
const EARLY := 1.7 # Beats ahead that still count
const CLEAN := 0.34
const RAISE: Array[float] = [35.0, 65.0, 100.0, 135.0, 165.0, 180.0]
const LOWER: Array[float] = [165.0, 135.0, 100.0, 65.0, 35.0, 0.0]
const QUICK := 0.2 # Seconds to a beat while the bells are low
const TOUCHES: Array[String] = ["rounds", "calls", "hunt", "bob", "last"]
const PEAL := 5026 # Changes before the last lead of Hester Vane's peal
const STANDING := 25.0 # Seconds the bells are left up
const ROPE_LOW := 0.92 # The foot of a sally at its lowest, in meters
const ROPE_REACH := 0.6 # How far a rope runs for each radian
const FLOOR_ABOVE := 5.0

var rows: Array[Array] = []
var row := 0
var struck := 0 ## Blows heard in this row
var mine := 0 ## The bell in the player's hands, or 0
var gap := 0.4 ## Seconds to a beat
var up := false ## Set mouth upward
var touch := ""
var rung: Array = [] ## Touches the player has rung to the end
var clean := 0
var pulled := 0

var _sizes: Array[float] = []
var _beats: Array[float] = [] # Seconds to a beat in each row
var _calls: Dictionary[int, String] = {}
var _start := 0 # The row the touch itself begins at, after the raising
var _beat := 0.0
var _next := 0
var _my_row := 0
var _pressed_early := false
var _now := 0.0
var _waited := 0.0
var _quiet := 0.0
var _queue: Array[Array] = [] # [time, bell, blow]
var _from: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0]
var _to: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0]
var _began: Array[float] = [-99, -99, -99, -99, -99, -99, -99, -99]
var _long: Array[float] = [1, 1, 1, 1, 1, 1, 1, 1]
var _chimed: Array[float] = [-99, -99, -99, -99, -99, -99, -99, -99]
var _late := ""
var _running := false
var _lowering := false
var _joined := false # The player rang the whole of it
var _ropes: Array[MeshInstance3D] = []
var _stations: Array[PropStation] = []
var _speakers: Array[AudioStreamPlayer3D] = []
var _sheet: CathedralBellsSheet
var _page: SubViewport
var _voice: Voice
var _asked := 0
var _ask: Interactable
var _ghost := -1.0


static func of(node: Node) -> CathedralBellsRing:
	return node.get_tree().get_first_node_in_group(GROUP) as CathedralBellsRing if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	Sounds.set_up()
	var rope := _rope_mesh()
	for i: int in 8:
		var way := _way(i)
		var node := part(rope, way * RADIUS)
		node.rotation.y = atan2(way.x, way.z)
		node.set_instance_shader_parameter(&"loop_side", -1.0)
		node.custom_aabb = AABB(Vector3(-0.2, 0.0, -0.1), Vector3(0.4, 4.75, 0.2))
		node.visibility_range_end = 16.0
		_ropes.append(node)
		var hold := station(_prompt(i + 1), "", Vector3(0.3, 1.7, 0.3), way * RADIUS + Vector3.UP * 1.35, way * RADIUS + Vector3(0.36, 1.68, 0.7), way * RADIUS + Vector3(0.0, 2.02, -1.9))
		hold.name = "Rope%d" % (i + 1)
		hold.rotation.y = atan2(way.x, way.z)
		hold.field_of_view = 66.0
		hold.began.connect(_take.bind(i + 1))
		hold.finished.connect(_let_go)
		hold.pressed.connect(_on_pressed)
		_stations.append(hold)
		var speaker := AudioStreamPlayer3D.new()
		speaker.bus = Sounds.ROOM_BUS
		speaker.max_polyphony = 3
		speaker.unit_size = 9.0
		add_child(speaker)
		speaker.position = _bell_place(i + 1)
		_speakers.append(speaker)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0))
	_voice.earshot = 7.0
	_build_lantern()
	_ask = handle("Let them ring", Vector3(0.9, 0.84, 0.9), Vector3(0, 2.29, 0), func(_player: Player) -> void: ask())
	_place_ropes()
	set_process(false)


# --- What the lantern shows

func is_ringing() -> bool:
	return _running and not _lowering


func title() -> String:
	return CathedralBellsMethods.NAMES[touch] if is_ringing() else "The Ringers' Lantern"


func remark() -> String:
	if not is_ringing():
		return "The bells are up" if up else "The bells are down"
	if row < _start:
		return "Raising the bells"
	if touch == "last":
		return "%s of 5,040%s" % [_with_comma(PEAL + 1 + row - _start), "" if _late.is_empty() else "    " + _late]
	return "%s    %d of %d%s" % ["Handstroke" if row % 2 == 0 else "Backstroke", row - _start + 1, rows.size() - _start, "" if _late.is_empty() else "    " + _late]


func advice() -> Array[String]:
	if mine > 0:
		return ["Follow the blue line, place by place.", "Pull when your lamp turns gold.", "The bell speaks a moment after.", "If you are late, they wait."]
	return ["Take a rope.", "The other seven know their places."]


func my_place() -> int:
	return rows[mini(_my_row, rows.size() - 1)].find(mine) if mine > 0 and not rows.is_empty() else -1


func is_due() -> bool:
	return mine > 0 and _my_row < rows.size() and _my_row >= _start and _beat >= _due(_my_row) - 0.45


static func _with_comma(number: int) -> String:
	return "%d,%03d" % [number / 1000, number % 1000]


func _show() -> void:
	if _here() == 0:
		_sheet.queue_redraw()
		_page.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Taking a rope

func _prompt(bell: int) -> String:
	return "Take the %s rope" % ["treble's", "second", "third", "fourth", "fifth", "sixth", "seventh", "tenor's"][bell - 1]


func _take(bell: int) -> void:
	mine = bell
	_quiet = 0.0
	_pressed_early = false
	_my_row = 0
	while _my_row < rows.size() and _my_row * 8 + rows[_my_row].find(bell) < _next:
		_my_row += 1
	_joined = false
	_offer()
	_show()


func _let_go() -> void:
	mine = 0 # Whoever stands behind takes it over.
	_joined = false
	_quiet = STANDING - 5.0
	Captions.offer(self, [])
	_show()


func _offer() -> void:
	if mine == 0:
		return
	var choices: Array[String] = []
	if not _running:
		for id: String in TOUCHES:
			choices.append(CathedralBellsMethods.NAMES[id])
		_stations[mine - 1].say_hint("[1] to [5]  Ring with the others      [Space]  Pull      [Left] [Right]  Slower, faster")
	else:
		_stations[mine - 1].say_hint("[Space]  Pull when your lamp is gold      [X]  Stand")
	Captions.offer(self, choices)


func _on_pressed(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if (event.is_action_pressed(&"fire") and not event.is_echo()) or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
		pull_mine()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _running:
		if key.physical_keycode == KEY_X:
			stand()
	elif Captions.picked(event) >= 0 and Captions.picked(event) < TOUCHES.size():
		begin(TOUCHES[Captions.picked(event)])
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		gap = clampf(gap + (0.05 if event.is_action_pressed(&"left") else -0.05), 0.25, 0.6)
		Captions.say(self, "%.1f seconds to a change." % (gap * 8.5), 2.0)


## Pulls the rope in the player's hands.
func pull_mine() -> void:
	if mine == 0:
		return
	if not _running:
		_quiet = 0.0
		if up:
			if _is_still(mine):
				_queue.append([_now + _swing(mine, 180.0 if _to[mine - 1] < 0.0 else -180.0, gap), mine, -1])
				_wake()
		else:
			chime(mine)
		return
	if _lowering or _my_row >= rows.size() or _my_row < _start:
		return
	var early := _due(_my_row) - _beat
	if early > EARLY:
		return
	_pull_row(-early)


func _pull_row(error: float) -> void:
	pulled += 1
	if absf(error) <= CLEAN:
		clean += 1
	_late = "clean" if absf(error) <= CLEAN else "a little early" if error < 0.0 else "a little late"
	var wait := clampf(-error - 0.5, 0.0, EARLY) * gap # A pull far ahead is held back a moment.
	_swing_blow(mine, _my_row, wait)
	_my_row += 1
	_waited = 0.0
	_show()


# --- Ringing

## Has the band ring by itself, a different touch each time, or stand if they are ringing.
func ask() -> void:
	if _running:
		stand()
		return
	begin(["rounds", "calls", "hunt", "bob"][_asked % 4])
	_asked += 1


func begin(id: String) -> bool:
	if _running:
		return false
	if id == "last" and mine == 1:
		Captions.say(self, "The treble is taken. Try another rope for the last change.")
		return false
	touch = id
	var made := CathedralBellsMethods.touch(id)
	rows.clear()
	_sizes.clear()
	_beats.clear()
	_calls.clear()
	if not up:
		for i: int in RAISE.size():
			_add_row(CathedralBellsMethods.ROUNDS, RAISE[i], lerpf(QUICK, gap, float(i) / RAISE.size()))
	_start = rows.size()
	for i: int in (made.rows as Array).size():
		_add_row(made.rows[i], 180.0, gap)
	for at: int in made.calls:
		_calls[at + _start] = made.calls[at]
	_run(-3.4 / _beats[0])
	_voice.speak("cathedral_bells/look_to")
	for bell: int in range(1, 9): # Whoever was left at backstroke comes back to hand first.
		if up and _to[bell - 1] > 0.0:
			_swing(bell, -180.0, gap)
	_joined = mine > 0
	pulled = 0
	clean = 0
	_offer()
	return true


## Goes straight to a moment in a touch, with the player's rope pulled for them. For pictures.
func skip_to(id: String, seconds: float) -> void:
	begin(id)
	for i: int in int(seconds * 20.0):
		if is_due() and _beat >= _due(_my_row):
			pull_mine()
		_process(0.05)


func _add_row(order: Array, size: float, seconds: float) -> void:
	rows.append(order)
	_sizes.append(size)
	_beats.append(seconds)


func _run(from: float) -> void:
	_beat = from
	_next = 0
	_my_row = 0
	row = 0
	struck = 0
	_late = ""
	_waited = 0.0
	_running = true
	_ask.prompt = "Ask them to stand"
	_wake()
	_show()


## Comes to an end at the next backstroke.
func stand() -> void:
	if not _running or _lowering:
		return
	var last := maxi((maxi(_next, 1) - 1) / 8, _start) + 1
	last += 1 - last % 2
	if last + 1 < rows.size():
		for list: Array in [rows, _sizes, _beats]:
			list.resize(last + 1)
		_calls[last] = "thats_all"
	_joined = false


func _lower() -> void:
	if not up or _running:
		return
	for bell: int in range(1, 9):
		if _to[bell - 1] > 0.0:
			_swing(bell, -180.0, gap)
	rows.clear()
	_sizes.clear()
	_beats.clear()
	_calls.clear()
	for i: int in LOWER.size():
		_add_row(CathedralBellsMethods.ROUNDS, LOWER[i], lerpf(gap, QUICK, float(i + 1) / LOWER.size()))
	_start = rows.size()
	_lowering = true
	up = false
	_run(-4.0)


## The beat at which the player's bell should be pulled in a row.
func _due(at: int) -> float:
	return _beat_of(at * 8 + rows[at].find(mine))


static func _beat_of(blow: int) -> float:
	return blow + floorf(blow / 16.0)


func _process(delta: float) -> void:
	_now += delta
	if _running:
		_count(delta)
	while not _queue.is_empty() and float(_queue[0][0]) <= _now:
		var blow: Array = _queue.pop_front()
		_sound(int(blow[1]), int(blow[2]))
	if _ghost > 0.0:
		_ghost -= delta
		if _ghost <= 0.0 and up and not _running: # Whoever has the treble is pleased.
			_queue.append([_now + _swing(1, 180.0 if _to[0] < 0.0 else -180.0, 0.55), 1, -1])
	if _running and _next >= rows.size() * 8 and _queue.is_empty() and (mine == 0 or _lowering or _my_row >= rows.size()):
		_end()
	if _here() == 0:
		_place_ropes()
	if not _running:
		_quiet += delta
		if up and _quiet > STANDING and (mine == 0 or _quiet > STANDING * 3.0):
			_lower()
		elif not up and _quiet > 6.0 and _queue.is_empty():
			_place_ropes()
			set_process(false)


func _count(delta: float) -> void:
	var at := clampi(int(_beat / 8.5), 0, rows.size() - 1)
	_beat += delta / _beats[at]
	if mine > 0 and not _lowering and _my_row < rows.size():
		if _my_row < _start: # Raising needs no help.
			if _beat >= _due(_my_row):
				_swing_blow(mine, _my_row, 0.0)
				_my_row += 1
		elif _beat > _due(_my_row) + HOLD:
			_beat = _due(_my_row) + HOLD
			_waited += delta
			if _waited > 20.0:
				_waited = 0.0
				Captions.say(self, "They stand, and wait for you to be ready.")
				_joined = false
				_pull_row(HOLD)
				stand()
	while _next < rows.size() * 8 and _beat >= _beat_of(_next):
		var bell: int = rows[_next / 8][_next % 8]
		if bell != mine or _lowering:
			_swing_blow(bell, _next / 8, 0.0)
		if _next % 8 == 0:
			if _next / 8 == 0 and not _lowering:
				_voice.speak("cathedral_bells/trebles_going")
			_call(_next / 8)
		_next += 1


func _call(at: int) -> void:
	if _calls.has(at):
		_voice.speak("cathedral_bells/" + _calls[at])


func _swing_blow(bell: int, at: int, wait: float) -> void:
	var size := _sizes[at] * (1.0 if at % 2 == 0 else -1.0)
	var strikes := _now + wait + _swing(bell, size, _beats[at], wait)
	if _sizes[at] < 1.0:
		return
	_queue.append([strikes, bell, at * 8 + rows[at].find(bell)])
	_queue.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## Sets a bell going to the other side. Returns the seconds until it sounds.
func _swing(bell: int, to: float, seconds: float, wait := 0.0) -> float:
	var i := bell - 1
	_from[i] = angle(bell)
	_to[i] = to
	_began[i] = _now + wait
	_long[i] = PULL_BEATS * seconds / STRIKE_AT
	_chimed[i] = -99.0
	var here := _here()
	if here == 0:
		sound("cathedral_bells_rope", _way(i) * RADIUS + Vector3.UP * 1.8, -14.0 if bell != mine else -7.0, randf_range(0.92, 1.08))
	elif here == 1:
		Sounds.play(_speakers[i], "cathedral_bells_swing", Vector3.ZERO, -12.0, 1.25 - 0.05 * bell)
	return _long[i] * STRIKE_AT


## A short pull on a bell that hangs mouth down.
func chime(bell: int) -> void:
	if up or _running or _now - _chimed[bell - 1] < 0.45:
		return
	_chimed[bell - 1] = _now
	_queue.append([_now + 0.36, bell, -1])
	_wake()
	if _here() == 0:
		sound("cathedral_bells_rope", _way(bell - 1) * RADIUS + Vector3.UP * 1.8, -12.0, 1.1)


func _wake() -> void:
	_quiet = 0.0
	set_process(true)


func _is_still(bell: int) -> bool:
	return _now >= _began[bell - 1] + _long[bell - 1]


func _end() -> void:
	_running = false
	_ask.prompt = "Let them ring"
	if _lowering:
		_lowering = false
		rows.clear()
		_offer()
		_show()
		return
	up = true
	_quiet = 0.0
	_voice.speak("cathedral_bells/stand")
	if _joined and mine > 0:
		if not rung.has(touch):
			rung.append(touch)
		if touch == "last":
			_come_home()
		else:
			Captions.say(self, "\"Stand.\"  Clean blows: %d of %d." % [clean, pulled], 5.0)
	rows.clear()
	_offer()
	_show()
	over.emit()


func _come_home() -> void:
	Captions.say(self, "5,040. The bells have come home.", 5.0)
	_ghost = 7.0
	var here := Cathedral.of(self)
	if here != null:
		here.memory["bells_home"] = true
		here.tell(&"bells_home")
	get_tree().create_timer(5.2, false).timeout.connect(func() -> void: Cathedral.keep(self, "bells"))


# --- Bells

## How far a bell has swung, in degrees.
func angle(bell: int) -> float:
	var i := bell - 1
	var since := _now - _chimed[i]
	if since < 5.0:
		return 34.0 * sin(TAU * since / 1.5) * exp(-since * 1.0) * (1.0 - smoothstep(4.0, 5.0, since))
	var share := clampf((_now - _began[i]) / _long[i], 0.0, 1.0)
	return lerpf(_from[i], _to[i], share * share * share * (share * (share * 6.0 - 15.0) + 10.0))


## How far the clapper stands from the middle of its bell, in degrees.
func clapper(bell: int) -> float:
	var i := bell - 1
	var since := _now - _chimed[i]
	if since < 5.0:
		return -34.0 * 0.8 * sin(TAU * since / 1.5) * exp(-since * 1.0) * (1.0 - smoothstep(4.0, 5.0, since))
	var share := clampf((_now - _began[i]) / _long[i], 0.0, 1.0)
	var way := signf(_to[i] - _from[i])
	var before := -31.0 * way if absf(_from[i]) > 20.0 else 0.0
	var after := 31.0 * way if absf(_to[i]) > 20.0 else 0.0
	return lerpf(before, after, smoothstep(STRIKE_AT - 0.17, STRIKE_AT, share))


## True while any bell or rope is on the move.
func is_moving() -> bool:
	return is_processing()


## The clock's hammer on the tenor. False while the bells are up and it is held off.
func hammer() -> bool:
	if up or _running:
		return false
	_play(8, 0.0)
	_tell(8)
	return true


## A blow that swings nothing, from the chiming frame.
func tap(bell: int) -> void:
	_play(bell, -3.0)
	_tell(bell)


func _sound(bell: int, blow: int) -> void:
	_play(bell, -2.0 if blow < 0 else 0.0)
	_tell(bell)
	if blow >= 0 and is_ringing():
		row = blow / 8
		struck = blow % 8 + 1
		_show()


func _tell(bell: int) -> void:
	rang.emit(bell)
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"rang", {"bell": bell})


## Full beside the bells, dull through the floor below them, and faint in the church.
func _play(bell: int, loud: float) -> void:
	var speaker := _speakers[bell - 1]
	var place := _here()
	var file := "cathedral_bells_%s_%d" % ["ring" if place == 1 else "low", bell]
	if speaker.stream == null or not speaker.stream.resource_path.ends_with(file + ".ogg"):
		speaker.stream = Sounds.stream(file)
	speaker.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE if place == 1 else AudioStreamPlayer3D.ATTENUATION_DISABLED
	speaker.volume_db = loud + ({1: -1.0, 0: -9.0, -1: -20.0, -2: -23.0, -3: -30.0}[place] as float)
	speaker.play()


## The storey the player is on, counted from this one: 1 is the belfry, -2 the church.
func _here() -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0
	var height := camera.global_position.y - global_position.y
	return 1 if height > FLOOR_ABOVE else 0 if height > -0.3 else -1 if height > -4.5 else -2 if height > -9.5 else -3


func _bell_place(bell: int) -> Vector3:
	var tower := get_tree().get_first_node_in_group(CathedralBellsBelfry.GROUP) as CathedralBellsBelfry if is_inside_tree() else null
	return Vector3(0, FLOOR_ABOVE + 1.4, 0) if tower == null else to_local(tower.place_of(bell))


# --- Ropes

## Clockwise from the northwest, as ringers stand.
func _way(i: int) -> Vector3:
	var at := deg_to_rad(202.5 + 45.0 * i)
	return Vector3(cos(at), 0, sin(at))


func _place_ropes() -> void:
	for i: int in 8:
		var turn := deg_to_rad(angle(i + 1) + 120.0)
		_ropes[i].set_instance_shader_parameter(&"drop", ROPE_LOW + ROPE_REACH * (sqrt(turn * turn + 0.04) - 0.2))


## The height of the foot of a sally, for tests.
func sally(bell: int) -> float:
	return ROPE_LOW + ROPE_REACH * absf(deg_to_rad(angle(bell) + 120.0))


func _rope_mesh() -> ArrayMesh:
	const SIDES := 8
	var heights := PackedFloat32Array()
	var sizes := PackedFloat32Array()
	for i: int in 53: # The tail, in steps short enough to bend
		heights.append(-2.08 + i * 0.04)
		sizes.append(0.0105)
	for i: int in 11:
		heights.append(0.012 + i * 0.07)
		sizes.append([0.018, 0.034, 0.038, 0.039, 0.038, 0.037, 0.038, 0.037, 0.034, 0.028, 0.0105][i])
	heights.append_array([1.6, 4.4])
	sizes.append_array([0.0105, 0.0105])
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var marks := PackedVector2Array()
	var corners := PackedInt32Array()
	for i: int in heights.size():
		for k: int in SIDES + 1:
			var way := Vector3(cos(TAU * k / SIDES), 0, sin(TAU * k / SIDES))
			points.append(way * sizes[i] + Vector3.UP * heights[i])
			normals.append(way)
			marks.append(Vector2(float(k) / SIDES, heights[i]))
			if i > 0 and k > 0:
				var a := (i - 1) * (SIDES + 1) + k - 1
				var b := a + SIDES + 1
				corners.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/cathedral/bells_rope.gdshader") as Shader
	mesh.surface_set_material(0, material)
	return mesh


# --- The lantern

func _build_lantern() -> void:
	_page = SubViewport.new()
	_page.size = CathedralBellsSheet.SIZE
	_page.disable_3d = true
	_page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_page)
	_sheet = CathedralBellsSheet.new()
	_sheet.ring = self
	_sheet.size = CathedralBellsSheet.SIZE
	_page.add_child(_sheet)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _page.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = _page.get_texture()
	paper.emission_energy_multiplier = 0.32
	paper.roughness = 0.9
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var face := QuadMesh.new()
	face.size = Vector2(1.08, 0.81)
	face.material = paper
	for i: int in 4:
		var side := pivot(Vector3(0, 2.29, 0))
		side.rotation.y = PI / 2.0 * i
		part(face, Vector3(0, 0, 0.557), side)
	lamp(Vector3(0, 1.78, 0), Color("ffb56b"), 1.1, 6.0)


func capture() -> Variant:
	return {"rung": rung, "gap": gap, "asked": _asked}


func restore(state: Variant) -> void:
	rung = ((state as Dictionary).get("rung", []) as Array).duplicate()
	gap = float((state as Dictionary).get("gap", gap))
	_asked = int((state as Dictionary).get("asked", 0))
