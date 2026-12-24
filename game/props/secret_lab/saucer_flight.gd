class_name LabSaucerFlight
extends Node
## Taking the craft out over the city and bringing it home.
##
## The player's body stays beside the seat. Only the craft's `body` moves, with the
## player's eyes in it. Whatever ends a flight, `_come_home` puts everything back.
## What is looked at steers, the walking keys push, and the craft leans into it all.

signal left ## Out of the hangar, with the visitor flying.
signal came_home

const CRUISE := 40.0 # Meters a second.
const HURRY := 165.0
const CLIMB := 26.0
const HOMEWARD := 210.0
const GRIP := 1.15 ## How soon it goes the way it is asked, in shares a second.
const CEILING := 620.0
const LIMITS := Rect2(-2150, -2950, 4700, 5350)
const RADIUS := 5.3 ## What it keeps clear around it.
const BELOW := 1.5 ## From the pivot to its underside.
const DOOR_PATIENCE := 4.5 # Seconds before it looks whether the way is free.
const MOUTH := Vector3(-9, 207.0, -40) ## Outside the bay, where the visitor takes over.
const APPROACH := Vector3(-9, 212, -78)
const PORCH := Vector3(-9, 262, -430) ## Over the park. The way home from there is clear.
const LONG_WAY := 497.0 ## Higher than everything.
const LEAN_IN := Vector3(0, 0.08, -0.52)
const HINT := "W A S D: glide    Space, Ctrl: up, down    Shift: hurry    Q: light    V: from outside    H: home"

enum { HOME, WAKING, LEAVING, FLYING, HOMING, DOCKING, SETTLING }

var craft: LabSaucerCraft
var state := HOME
var at := Vector3.ZERO ## Where the craft's pivot is.
var speed := Vector3.ZERO
var aim := Vector2.ZERO ## Yaw and pitch of the visitor's eyes.
var turned := 0.0 ## The craft's own yaw.
var lean := Vector2.ZERO ## Pitch and roll.
var is_outside_view := false
var bumps := 0

var outside: Node3D ## Everything that is only there for a flight. It counts from the street.
var tower: LabSaucerTower
var beam: LabSaucerBeam
var marks: LabSaucerMarks
var windows: LabSaucerWindows
var signals: LabSaucerSignals

var _since := 0.0
var _clock := 0.0
var _dock: Vector3
var _outward := 0.0 # How far the eyes are outside, 0 to 1.
var _from := Transform3D.IDENTITY # Where docking began.
var _from_speed := Vector3.ZERO
var _dock_seconds := 1.0
var _door := false
var _asked := false
var _been_out := false
var _hidden: Array[Node3D] = []
var _to_show: Array[Node3D] = []
var _ambience: Node
var _was_ambience := Node.PROCESS_MODE_INHERIT
var _bump_wait := 0.0
var _idle := 0.0 # Seconds since the mouse was moved.
var _motes: MultiMeshInstance3D
var _air: ShaderMaterial
var _escort: MultiMesh
var _escort_node: MultiMeshInstance3D
var _party := 0.0
var _back := 12.0 # How far behind the eyes outside are.
var _leaning := 0.0 # How far the visitor leans over the dish to see down.
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
var _fast := 0.0
var _told_lawn := false
var _posing := false


func _init(owner_craft: LabSaucerCraft) -> void:
	craft = owner_craft


func _ready() -> void:
	process_priority = -2 # Before the seat, which is before the player's camera.
	_dock = craft.to_global(LabSaucerCraft.PIVOT)
	at = _dock
	craft.seat.began.connect(_wake)
	craft.seat.finished.connect(_come_home)
	craft.seat.pressed.connect(_on_pressed)
	craft.seat.turned.connect(_on_turned)
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var lab := SecretLab.of(craft)
	if lab == null:
		return
	lab.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"door":
			_door = bool(about.get("open", false)))
	if not _kept().get("figures", []).is_empty() or not _kept().get("trail", []).is_empty():
		_make_outside() # The lawn can be seen from the hangar's doors.
		marks = LabSaucerMarks.new()
		outside.add_child(marks)


func _kept() -> Dictionary:
	var lab := SecretLab.of(craft)
	return lab.memory.get_or_add("saucer", {}) if lab != null else {}


## True from sitting down until everything is back in its place.
func is_out() -> bool:
	return state != HOME


## True once the craft has left its place in the hangar.
func is_away() -> bool:
	return state in [LEAVING, FLYING, HOMING, DOCKING]


func _make_outside() -> void:
	if outside == null:
		outside = Node3D.new()
		outside.name = "Outside"
		outside.top_level = true
		craft.add_child(outside)
		outside.global_transform = Transform3D.IDENTITY


## Makes everything for a flight, a little in each frame. Called when somebody comes in.
func make_ready() -> void:
	if signals != null or _asked:
		return
	_asked = true
	for step: Callable in [_make_outside, _make_tower, _make_beam, _make_marks, _make_windows, _make_motes, _make_signals]:
		if not is_inside_tree():
			return
		step.call()
		await get_tree().process_frame


func _finish_making() -> void:
	_make_outside()
	for step: Callable in [_make_tower, _make_beam, _make_marks, _make_windows, _make_motes, _make_signals]:
		step.call()


func _make_tower() -> void:
	if tower == null:
		tower = LabSaucerTower.new()
		outside.add_child(tower)
		tower.visible = false


func _make_beam() -> void:
	if beam == null:
		beam = LabSaucerBeam.new()
		outside.add_child(beam)


func _make_marks() -> void:
	if marks == null:
		marks = LabSaucerMarks.new()
		outside.add_child(marks)
	if not marks.pressed.is_connected(_on_pressed_grass):
		marks.pressed.connect(_on_pressed_grass)


func _make_windows() -> void:
	if windows == null:
		windows = LabSaucerWindows.new()
		windows.map = craft.map
		outside.add_child(windows)
		windows.visible = false


func _make_signals() -> void:
	if signals == null:
		signals = LabSaucerSignals.new()
		outside.add_child(signals)
		signals.visible = false
		signals.answered.connect(_on_answered)


func _make_motes() -> void:
	if _motes != null:
		return
	_air = ShaderMaterial.new()
	_air.shader = load("res://game/props/secret_lab/saucer_motes.gdshader")
	var quad := QuadMesh.new()
	quad.material = _air
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = 110
	for i: int in 110:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = many
	_motes.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.layers = City.OUTDOORS
	_motes.visible = false
	outside.add_child(_motes)
	# The lights that answered go along, once all have.
	var dot := SphereMesh.new()
	dot.radius = 0.16
	dot.height = 0.32
	dot.radial_segments = 10
	dot.rings = 5
	dot.material = Blocks.paint("#ffd9b0 g2")
	_escort = MultiMesh.new()
	_escort.transform_format = MultiMesh.TRANSFORM_3D
	_escort.mesh = dot
	_escort.instance_count = LabSaucerSignals.PLACES.size()
	_escort_node = MultiMeshInstance3D.new()
	_escort_node.multimesh = _escort
	_escort_node.custom_aabb = _motes.custom_aabb
	_escort_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_escort_node.visible = false
	outside.add_child(_escort_node)


# Going out

func _wake() -> void:
	_finish_making()
	craft.map.start()
	state = WAKING
	_since = 0.0
	_been_out = false
	at = _dock
	speed = Vector3.ZERO
	turned = 0.0
	lean = Vector2.ZERO
	aim = Vector2.ZERO
	is_outside_view = false
	_outward = 0.0
	_leaning = 0.0
	_idle = 0.0
	_fast = 0.0
	craft.wanted = 0.8
	craft.cabin.ripple(LabSaucerCraft.CHAIR)
	craft.sound("lab_saucer_melt", LabSaucerCraft.PIVOT, -4.0)
	_tell(&"door_wanted", {"open": true})
	set_process(true)
	_place()


func _tell(what: StringName, about: Dictionary) -> void:
	var lab := SecretLab.of(craft)
	if lab != null:
		lab.tell(what, about)


func _set_out() -> void:
	state = LEAVING
	_since = 0.0
	_been_out = true
	craft.sound("lab_saucer_lift", LabSaucerCraft.PIVOT, 0.0)
	_tell(&"flight", {"away": true})
	craft.go_outdoors(true)
	tower.visible = true
	tower.card.visible = false
	windows.visible = true
	signals.visible = true
	_motes.visible = true
	_play_loops(true)
	var home := craft.seat.player.get_parent()
	_ambience = home.get_node_or_null(^"Ambience")
	if _ambience != null: # The hangar's vents and echo stay behind.
		_was_ambience = _ambience.process_mode
		_ambience.process_mode = Node.PROCESS_MODE_DISABLED


func _way_is_free() -> bool:
	if _door:
		return true
	if _since < DOOR_PATIENCE:
		return false
	# Nobody has answered. Go if nothing is in the way, and don't wait forever.
	var space := craft.get_world_3d().direct_space_state
	for x: float in [-3.0, 0.0, 3.0]:
		var query := PhysicsRayQueryParameters3D.create(_dock + Vector3(x, 0.4, -5.2), _dock + Vector3(x, 0.4, -9.0), 1)
		if not space.intersect_ray(query).is_empty():
			return _since > 25.0
	return true


func _process(delta: float) -> void:
	if craft.seat.player == null or _posing:
		return
	delta = minf(delta, 0.1)
	_since += delta
	_clock += delta
	_idle += delta
	match state:
		WAKING:
			craft.hatch = 1.0 - smoothstep(0.1, 1.5, _since)
			craft.clear = smoothstep(1.2, 3.6, _since)
			if _since > 3.4 and craft.map.is_ready and _way_is_free():
				_set_out()
		LEAVING:
			_leave(delta)
		FLYING:
			_fly(delta, craft.seat.stick(), _climbing(), Input.is_action_pressed(&"sprint"))
			if _since > 6.0 and _is_at_the_door():
				_dock_now()
		HOMING:
			_go_home(delta)
		DOCKING:
			_do_dock(delta)
		SETTLING:
			craft.hatch = smoothstep(0.6, 2.0, _since)
			craft.clear = 1.0 - smoothstep(0.2, 1.8, _since)
			aim.y = lerpf(aim.y, 0.0, 1.0 - exp(-1.5 * delta))
			if _since > 2.1:
				craft.seat.leave()
				return
	_leaning = move_toward(_leaning, 1.0 if is_away() else 0.0, delta / 2.0)
	_show_floor_by_and_by()
	_place()
	if is_away():
		_tick_outside(delta)


func _climbing() -> float:
	return (1.0 if Input.is_action_pressed(&"fire") else 0.0) - (1.0 if Input.is_action_pressed(&"crouch") else 0.0)


func _leave(delta: float) -> void:
	# Up a little, then out, slowly at first. The legs fold as it goes.
	var along := maxf(_since - 1.0, 0.0)
	var way := 0.5 * 2.7 * along * along
	speed = Vector3(0, 0, -2.7 * along)
	at = _dock + Vector3(0, 0.5 * smoothstep(0.0, 1.6, _since), -way)
	at.y = lerpf(at.y, MOUTH.y, smoothstep(12.0, 32.0, way))
	turned = lerp_angle(turned, aim.x, 1.0 - exp(-0.7 * delta) if way > 9.0 else 0.0)
	lean = lean.lerp(Vector2(-0.07 * smoothstep(0.0, 1.0, along), 0.02 * sin(_since * 2.0)), 1.0 - exp(-2.0 * delta))
	if _dock.z - way < MOUTH.z:
		_take_over()


func _take_over() -> void:
	state = FLYING
	_since = 0.0
	_hide_floor()
	craft.seat.say_hint(HINT)
	left.emit()


## Moves it as asked: `push` as from a stick, `climb` from -1 to 1.
func _fly(delta: float, push: Vector2, climb: float, hurry: bool) -> void:
	# Looking a little up or down still flies level.
	var pitch := signf(aim.y) * maxf(absf(aim.y) - 0.1, 0.0)
	var ahead := Basis.from_euler(Vector3(pitch if push.y < 0.0 else 0.0, aim.x, 0))
	var wish := ahead * Vector3(push.x * 0.8, 0, push.y * (1.0 if push.y < 0.0 else 0.7)) * (HURRY if hurry else CRUISE)
	wish.y += climb * CLIMB * (2.4 if hurry else 1.0)
	var fast := hurry and wish.length() > CRUISE
	if fast and _fast < 0.15:
		craft.sound("lab_saucer_burst", Vector3.ZERO, -4.0)
		_say(&"burst")
	_fast = move_toward(_fast, 1.0 if fast else 0.0, delta / 0.7)
	_steer(delta, wish, GRIP * (1.5 if fast else 1.0))


func _steer(delta: float, wish: Vector3, grip: float) -> void:
	var before := speed
	# Near the edge of what it knows of the city, it comes round by itself.
	var flat := Vector2(at.x, at.z)
	var inside := flat.clamp(LIMITS.position, LIMITS.end)
	var over := inside - flat
	if not over.is_zero_approx():
		var much := clampf(over.length() / 160.0, 0.0, 1.0)
		var home := over.normalized()
		wish = wish.lerp(Vector3(home.x, 0, home.y) * maxf(wish.length(), CRUISE), much)
		var there := atan2(-home.x, -home.y)
		aim.x += wrapf(there - aim.x, -PI, PI) * (1.0 - exp(-0.9 * much * delta))
	wish.y = minf(wish.y, (CEILING - at.y) * 0.6)
	speed = speed.lerp(wish, 1.0 - exp(-grip * delta))
	var steps := maxi(ceili(speed.length() * delta / 2.0), 1)
	for i: int in steps:
		_step(delta / steps)
	turned = lerp_angle(turned, aim.x, 1.0 - exp(-3.2 * delta))
	# It leans the way it is pushed, and rights itself.
	var pushed := (speed - before) / maxf(delta, 0.001)
	var local := Basis(Vector3.UP, turned).inverse() * (pushed * 0.012 + speed * 0.0016)
	var goal := Vector2(clampf(local.z, -0.42, 0.42), clampf(-local.x, -0.5, 0.5))
	lean = lean.lerp(goal, 1.0 - exp(-2.6 * delta))


## One short step, kept out of roofs and walls.
func _step(delta: float) -> void:
	var next := at + speed * delta
	var push := Vector3.ZERO
	var rise := 0.0
	for i: int in 9:
		var way := Vector3.ZERO if i == 8 else Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0))
		var there := next + way * RADIUS
		var deep := craft.map.height_at(there.x, there.z) + 1.2 - (next.y - BELOW)
		if deep <= 0.0:
			continue
		if deep < 5.0 or i == 8:
			rise = maxf(rise, deep)
		else:
			push -= way
	if not push.is_zero_approx():
		var away := push.normalized()
		var into := speed.dot(away)
		if into < 0.0:
			speed -= away * into * 1.35
			_bump(-into)
		next = at + speed * delta + away * delta * 6.0
		# In a corner nothing may be left but to stay.
		if craft.map.height_at(next.x, next.z) > next.y - BELOW + 4.0:
			next = at + Vector3(0, delta * 12.0, 0)
			speed *= 0.5
	elif rise > 0.0:
		if speed.y < -4.0:
			_bump(-speed.y * 0.6)
		speed.y = maxf(speed.y, minf(rise * 3.0, 30.0))
		next.y = maxf(next.y, at.y) + minf(rise, delta * 40.0)
	at = next


## Nothing breaks. It rings, and shivers a little.
func _bump(hard: float) -> void:
	if hard < 3.0 or _bump_wait > 0.0:
		return
	_bump_wait = 0.5
	bumps += 1
	craft.send_pulse()
	craft.sound("lab_saucer_bump", Vector3.ZERO, clampf(hard * 0.6 - 16.0, -14.0, 0.0), randf_range(0.9, 1.1))


# Coming home

func go_home() -> void:
	if state == FLYING:
		state = HOMING
		_since = 0.0
		is_outside_view = false
		beam.on = false
		craft.seat.say_hint("It knows the way.    Any key: fly on")
		craft.sound("lab_saucer_answer", Vector3.ZERO, -6.0, 0.75)


func _go_home(delta: float) -> void:
	if craft.seat.stick() != Vector2.ZERO or _climbing() != 0.0:
		state = FLYING
		_since = 0.0
		craft.seat.say_hint(HINT)
		return
	# Over everything to the park, and down from there, where nothing stands in the way.
	var goal := APPROACH
	var flat := Vector2(at.x - APPROACH.x, at.z - APPROACH.z)
	var in_lane := at.z < -60.0 and at.z > -520.0 and absf(flat.x) < 34.0
	if not in_lane:
		var far := Vector2(at.x - PORCH.x, at.z - PORCH.z).length()
		goal = PORCH + Vector3(0, clampf((far - 60.0) * 0.9, 0.0, LONG_WAY - PORCH.y), 0)
		if at.y < goal.y - 25.0 and craft.map.height_at(at.x, at.z) + 40.0 > at.y - 30.0:
			goal.x = lerpf(goal.x, at.x, 0.8) # Up out of the streets first
			goal.z = lerpf(goal.z, at.z, 0.8)
	var to := goal - at
	if in_lane and to.length() < 34.0:
		_dock_now()
		return
	var pace := clampf(to.length() * 0.75, 14.0, HOMEWARD if not in_lane else 80.0)
	_fast = move_toward(_fast, 1.0 if pace > CRUISE * 1.6 else 0.0, delta)
	if _idle > 1.2:
		var way := Vector3(-9, 206, 0) - at if in_lane else to
		aim.x += wrapf(atan2(-way.x, -way.z) - aim.x, -PI, PI) * (1.0 - exp(-1.3 * delta))
		aim.y = lerpf(aim.y, clampf(atan2(way.y, Vector2(way.x, way.z).length()), -0.6, 0.3), 1.0 - exp(-1.3 * delta))
	_steer(delta, to.normalized() * pace, 1.5)


func _is_at_the_door() -> bool:
	return at.z > -34.0 and at.z < -15.0 and absf(at.x + 9.0) < 9.0 and at.y > 200.0 and at.y < 214.0


func _dock_now() -> void:
	state = DOCKING
	_since = 0.0
	is_outside_view = false
	beam.on = false
	_fast = 0.0
	_from = Transform3D(Basis(Vector3.UP, turned), at)
	_from_speed = speed.limit_length(30.0)
	_dock_seconds = 5.0 + at.distance_to(_dock) / 16.0
	_to_show.append_array(_hidden)
	_hidden.clear()
	_tell(&"door_wanted", {"open": true})
	craft.seat.say_hint("")


func _do_dock(delta: float) -> void:
	# A curve to the mouth, straight through it, and down onto the legs.
	var k := clampf(_since / _dock_seconds, 0.0, 1.0)
	var before := at
	var over := _dock + Vector3(0, 0.5, 0)
	var mouth := over + Vector3(0, 0.2, -16.0)
	var out := clampf((_from.origin.z - _dock.z) / -16.0, 1.0, 6.0)
	var share := clampf(0.35 * out, 0.4, 0.68)
	if k < share:
		var t := k / share
		var seconds := _dock_seconds * share
		var end := Vector3(0, 0, 16.0 / (_dock_seconds * (1.0 - share)) * 1.7)
		at = _hermite(_from.origin, _from_speed * seconds, mouth, end * seconds, t)
	else:
		var t := (k - share) / (1.0 - share)
		at = mouth.lerp(over, 1.0 - pow(1.0 - t, 1.7))
	at.y -= 0.5 * smoothstep(0.93, 1.0, k)
	speed = (at - before) / maxf(delta, 0.001)
	# It backs its seat to the ramp as it comes in.
	turned = lerp_angle(turned, 0.0, 1.0 - exp(-0.9 * delta)) if k > share * 0.9 else turned
	if _idle > 1.0:
		var goal := PI if k < share * 0.95 else 0.0
		aim.x = lerp_angle(aim.x, goal, 1.0 - exp(-1.1 * delta))
		aim.y = lerpf(aim.y, -0.05, 1.0 - exp(-1.1 * delta))
	lean = lean.lerp(Vector2.ZERO, 1.0 - exp(-2.0 * delta))
	if k >= 1.0:
		at = _dock
		turned = 0.0
		lean = Vector2.ZERO
		_settle()


func _hermite(a: Vector3, a_way: Vector3, b: Vector3, b_way: Vector3, t: float) -> Vector3:
	var u := t * t
	var c := u * t
	return a * (2.0 * c - 3.0 * u + 1.0) + a_way * (c - 2.0 * u + t) + b * (3.0 * u - 2.0 * c) + b_way * (c - u)


func _settle() -> void:
	state = SETTLING
	_since = 0.0
	craft.sound("lab_saucer_land", LabSaucerCraft.PIVOT, -2.0)
	_put_back()


## The end of every flight, landed or not.
func _come_home() -> void:
	if state == HOME:
		return
	var was_out := _been_out
	state = HOME
	set_process(false)
	_posing = false
	_put_back()
	at = _dock
	turned = 0.0
	lean = Vector2.ZERO
	speed = Vector3.ZERO
	_outward = 0.0
	is_outside_view = false
	craft.hatch = 1.0
	craft.clear = 0.0
	craft.seat.field_of_view = 0.0
	_place()
	craft.seat.view.transform = Transform3D(Basis.IDENTITY, LabSaucerCraft.EYE)
	if not craft.is_inside_tree() or craft.is_queued_for_deletion():
		return
	_tell(&"door_wanted", {"open": false})
	if was_out:
		_tell(&"flight", {"away": false})
		_kept()["flights"] = int(_kept().get("flights", 0)) + 1
		SecretLab.stamp(craft, "flight")
	came_home.emit()


## Gives the building back everything a flight took from it.
func _put_back() -> void:
	for piece: Node3D in _hidden + _to_show:
		if is_instance_valid(piece):
			piece.visible = true
	_hidden.clear()
	_to_show.clear()
	for node: Node3D in [tower, windows, signals, _motes, _escort_node]:
		if node != null:
			node.visible = false
	if beam != null:
		beam.quiet()
	if signals != null:
		signals.quiet()
	_party = 0.0
	craft.go_outdoors(false)
	_play_loops(false)
	if is_instance_valid(_ambience):
		_ambience.process_mode = _was_ambience
		_ambience.set(&"room", {"unknown": true}) # So its next look sets the echo again.
	_ambience = null


# The floor, which is out of sight most of the time

func _hide_floor() -> void:
	var floors := FloorManager.containing(craft)
	if floors == null or not _hidden.is_empty():
		return
	var groups: Array[Node] = []
	for node: Node in floors.floor_root.get_children():
		if node.name == &"Generated":
			groups.append_array(node.get_children())
		else:
			_hide_piece(node)
	for group: Node in groups:
		for node: Node in group.get_children():
			_hide_piece(node)
	tower.card.visible = true


func _hide_piece(node: Node) -> void:
	var piece := node as Node3D
	if piece != null and piece.visible and piece != craft and not piece.is_ancestor_of(craft):
		piece.visible = false
		_hidden.append(piece)


## The floor comes back a few pieces in each frame, behind the bright card in the doorway.
func _show_floor_by_and_by() -> void:
	if state == FLYING and not _hidden.is_empty() and at.distance_to(MOUTH) < 75.0 and _since > 8.0:
		_to_show.append_array(_hidden)
		_hidden.clear()
	elif state == FLYING and _to_show.is_empty() and _hidden.is_empty() and at.distance_to(MOUTH) > 130.0:
		_hide_floor()
	if _to_show.is_empty():
		return
	for i: int in mini(14, _to_show.size()):
		var piece: Node3D = _to_show.pop_back()
		if is_instance_valid(piece):
			piece.visible = true
	if _to_show.is_empty():
		tower.card.visible = false


# What is seen and heard

func _place() -> void:
	var tilt := Basis(Vector3.UP, turned) * Basis.from_euler(Vector3(lean.x, 0, lean.y))
	var bob := Vector3(0, 0.22 * sin(_clock * 0.9) + 0.08 * sin(_clock * 2.3), 0) * (clampf(1.0 - speed.length() / 25.0, 0.0, 1.0) if state in [FLYING, HOMING] else 0.0)
	craft.body.global_transform = Transform3D(tilt, at + bob) * Transform3D(Basis.IDENTITY, -LabSaucerCraft.PIVOT)
	var folded := smoothstep(0.3, 2.2, _since) if state == LEAVING else 1.0 if state in [FLYING, HOMING] \
			else 1.0 - smoothstep(0.72, 0.93, _since / _dock_seconds) if state == DOCKING else 0.0
	craft.legs.position.y = 0.75 * folded
	craft.legs.scale = Vector3(1.0 - 0.2 * folded, 1.0 - 0.62 * folded, 1.0 - 0.2 * folded)
	craft.legs.visible = folded < 0.99
	if state == HOME:
		craft.shows_from(true)
		craft.room.visible = true
		craft.cabin.things.visible = true
		return
	var seat := craft.seat
	var roll := Basis(Vector3.BACK, lean.y * 0.4)
	var look := Basis.from_euler(Vector3(aim.y, aim.x, 0))
	var eye := craft.body.global_transform * LabSaucerCraft.EYE
	_outward = move_toward(_outward, 1.0 if is_outside_view else 0.0, get_process_delta_time() / 0.7)
	eye += craft.body.global_basis * LEAN_IN * _leaning
	if _outward > 0.0:
		# As far back as there is room for.
		var back := look * Vector3(0, 0.19, 0.98)
		var room := 6.5
		while room < 18.0:
			var there := at + back * (room + 2.0)
			if craft.map.height_at(there.x, there.z) + 1.5 > there.y:
				break
			room += 1.0
		_back = lerpf(_back, room, 1.0 - exp(-(9.0 if room < _back else 2.0) * get_process_delta_time()))
		eye = eye.lerp(at + bob + back * _back, smoothstep(0.0, 1.0, _outward))
	craft.shows_from(_outward > 0.28)
	seat.view.global_transform = Transform3D(look * roll, eye)
	seat.field_of_view = Settings.field_of_view + 15.0 * smoothstep(0.0, 1.0, _fast)


func _tick_outside(delta: float) -> void:
	_bump_wait = maxf(_bump_wait - delta, 0.0)
	craft.wanted = 0.45 + clampf(speed.length() / HURRY, 0.0, 1.0) * 0.45 + (0.2 if beam.on else 0.0)
	_air.set_shader_parameter(&"middle", craft.seat.view.global_position)
	_air.set_shader_parameter(&"speed", speed)
	var under := at - craft.body.global_basis.y * (BELOW - 0.2)
	beam.tick(delta, under, craft.map)
	if state == FLYING or state == HOMING:
		windows.tick(delta, at, speed.length())
		signals.tick(delta, at, beam.foot, beam.on)
		if beam.on and beam.foot.y < 1.0 and under.y < LabSaucerBeam.REACH and craft.map.ground_at(at.x, at.z) == &"park":
			marks.press(delta, Vector2(at.x, at.z), Vector2(speed.x, speed.z).length())
			_say(&"lawn")
		else:
			marks.lift()
	marks.tick(delta)
	_tick_escort(delta)
	_mix(delta)


func _tick_escort(delta: float) -> void:
	var all := LabSaucerSignals.finds(SecretLab.of(craft)).size() >= LabSaucerSignals.PLACES.size()
	_escort_node.visible = all and state != LEAVING
	if all:
		for i: int in _escort.instance_count:
			var angle := _clock * 0.7 + TAU * i / _escort.instance_count
			var out := Vector3(sin(angle) * 7.6, -0.7 + 0.5 * sin(_clock * 1.1 + i * 2.0), cos(angle) * 7.6)
			_escort.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + craft.body.global_basis * out))
	if _party > 0.0: # Every window near by wants to see.
		_party -= delta
		windows.tick(delta * 2.0, at, 30.0, true)


func _play_loops(on: bool) -> void:
	for id: StringName in [&"loop_lab_saucer_drive", &"loop_lab_saucer_wind", &"loop_lab_saucer_beam", &"loop_city", &"loop_city_far"]:
		if not _loops.has(id):
			if not on:
				continue
			var player := AudioStreamPlayer.new()
			player.stream = Sounds.stream(id)
			add_child(player)
			_loops[id] = player
		_loops[id].volume_linear = 0.0
		if on:
			_loops[id].play()
		else:
			_loops[id].stop()


## The hum rises with speed, the wind comes in over it, and the city lies under both.
func _mix(delta: float) -> void:
	var fast := clampf(speed.length() / HURRY, 0.0, 1.2)
	var high := clampf(at.y / 260.0, 0.0, 1.0)
	var wanted: Dictionary[StringName, float] = {
		&"loop_lab_saucer_drive": 0.30 + 0.25 * fast,
		&"loop_lab_saucer_wind": 0.55 * pow(fast, 1.3),
		&"loop_lab_saucer_beam": 0.4 * beam.strength,
		&"loop_city": 0.55 * (1.0 - high),
		&"loop_city_far": 0.45 * high,
	}
	for id: StringName in _loops:
		_loops[id].volume_linear = lerpf(_loops[id].volume_linear, wanted[id], 1.0 - exp(-3.0 * delta))
	var pitch := 0.8 + 0.75 * fast + 0.1 * clampf(speed.y / 40.0, -1.0, 1.0)
	_loops[&"loop_lab_saucer_drive"].pitch_scale = lerpf(_loops[&"loop_lab_saucer_drive"].pitch_scale, pitch, 1.0 - exp(-4.0 * delta))
	_loops[&"loop_lab_saucer_wind"].pitch_scale = 0.8 + 0.5 * fast


## One line the first time something happens in a flight.
func _say(what: StringName) -> void:
	if what == &"lawn" and not _told_lawn:
		_told_lawn = true
		Captions.say(craft, "The grass lies down for you. Hold still over it.", 4.0)


func _on_pressed_grass(_kind: int) -> void:
	craft.sound("lab_saucer_press", Vector3.ZERO, -4.0)


func _on_answered(id: String) -> void:
	for place: Dictionary in LabSaucerSignals.PLACES:
		if place.id == id:
			craft.sound("lab_saucer_answer", Vector3.ZERO, 0.0, place.pitch)
	craft.send_pulse()
	craft.cabin.ripple(LabSaucerCabin.DISH)
	if LabSaucerSignals.finds(SecretLab.of(craft)).size() == LabSaucerSignals.PLACES.size():
		_party = 14.0
		craft.sound("lab_saucer_chord", Vector3.ZERO, 0.0)
		get_tree().create_timer(6.5, false).timeout.connect(func() -> void:
			if is_away():
				Captions.say(craft, "All eight have answered. They would like to come along.", 6.0))


# Input

func _on_turned(by: Vector2) -> void:
	_idle = 0.0
	aim.x = wrapf(aim.x + by.x, -PI, PI)
	aim.y = clampf(aim.y + by.y, deg_to_rad(-85), deg_to_rad(80))


func _on_pressed(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or state not in [FLYING, HOMING]:
		return
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	var click := event as InputEventMouseButton
	if event.is_action_pressed(&"extra") or (click != null and click.button_index == MOUSE_BUTTON_LEFT):
		switch_beam()
	elif (key != null and key.physical_keycode == KEY_V) or (button != null and button.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		is_outside_view = not is_outside_view
		craft.sound("lab_saucer_petal", Vector3.ZERO, -8.0)
	elif (key != null and key.physical_keycode == KEY_H) or (button != null and button.button_index == JOY_BUTTON_Y):
		go_home()


func switch_beam() -> void:
	if state == FLYING:
		beam.on = not beam.on
		craft.sound("lab_saucer_beam", Vector3.ZERO, -4.0, 1.0 if beam.on else 0.8)


# Pictures

## Goes straight to a moment and stops the clock there. The seat must be in use.
##   room       with the buds open, and stars as far as `a`
##   sitting    just after sitting down
##   clear      still in the hangar, with the hull turned clear
##   out        leaving by the bay
##   fly        over a place: which one of SCENES
func pose(moment: String, a := 0.0, _b := 0.0) -> void:
	craft.map.wait()
	craft.cabin.raised = true
	_posing = true
	craft.awake = 0.5
	match moment:
		"room": # Everything in the room that can open has, and the ceiling is a sky.
			craft.cabin._stars = a
			for bud: LabSaucerCabin.Bud in craft.cabin.buds:
				bud.open = 1.0
				craft.cabin._tick_buds(0.0, craft.visitor())
			craft.room_look.set_shader_parameter(&"stars", a)
			state = HOME
			craft.apply()
			return
		"sitting":
			state = WAKING
			aim = Vector2.ZERO
			craft.hatch = 0.0
			craft.clear = a
		"dock":
			craft.hatch = 0.0
			craft.clear = 1.0
			state = LEAVING
			_set_out()
			at = _dock + Vector3(0, 0.6, -a)
			state = LEAVING
			_since = 3.0
		"fly":
			_pose_scene(int(a))
	_leaning = 1.0 if is_away() else 0.0
	craft._dark = _leaning
	_back = 17.0
	for i: int in 60:
		craft.cabin.tick(0.1, craft.visitor(), true)
	craft.apply()
	_place()
	if is_away():
		for i: int in 30:
			_tick_outside(0.1)
			_outward = 1.0 if is_outside_view else 0.0
		_place()


## Eight places worth a picture: where, which way it looks, how fast, and what is on.
const SCENES: Array[Dictionary] = [
	{"at": Vector3(-9, 246, -190), "aim": Vector2(182, -4), "speed": Vector3(2, 0, 6)}, # Back at the tower
	{"at": Vector3(330, 120, 700), "aim": Vector2(200, -6), "speed": Vector3(20, 0, 60)}, # Down an avenue
	{"at": Vector3(88, 74, -572), "aim": Vector2(4, -34), "speed": Vector3.ZERO, "beam": true, "lawn": true},
	{"at": Vector3(-40, 230, -330), "aim": Vector2(172, -7), "speed": Vector3(3, 0, 12), "outside": true},
	{"at": Vector3(700, 38, 560), "aim": Vector2(180, 2), "speed": Vector3(0, 0, 45), "low": true},
	{"at": Vector3(-3, 42, 800), "aim": Vector2(188, -27), "speed": Vector3(0, 0, 4), "outside": true, "beam": true},
	{"at": Vector3(260, 190, -900), "aim": Vector2(20, -24), "speed": Vector3(0, 0, -20)}, # Signals over the park
	{"at": Vector3(-9, 206.8, -34), "aim": Vector2(180, -2), "speed": Vector3(0, 0, 4)}, # Coming home
]


func _pose_scene(which: int) -> void:
	var scene := SCENES[which]
	if state == WAKING:
		_set_out()
	state = FLYING
	_since = 0.0
	craft.hatch = 0.0
	craft.clear = 1.0
	_hide_floor()
	at = scene.at
	aim = Vector2(deg_to_rad(scene.aim.x), deg_to_rad(scene.aim.y))
	turned = aim.x
	speed = scene.speed
	lean = Vector2(-0.10 if speed.length() > 10.0 else 0.0, 0.10 if speed.length() > 10.0 else 0.0)
	is_outside_view = scene.get("outside", false)
	_outward = 1.0 if is_outside_view else 0.0
	beam.quiet()
	beam.on = scene.get("beam", false)
	if which == 7:
		_put_back_floor_now()
	if scene.has("lawn"):
		marks.figures.clear()
		marks.trail.clear()
		for i: int in 5:
			marks.figures.append([[68, 110, 122, 30, 80][i], [-640, -690, -628, -690, -585][i], [26, 26, 15, 15, 15][i], [3, 4, 1, 6, 2][i], 40 * i])
		for i: int in 60:
			marks.trail.append_array([roundf(88.0 + 64.0 * sin(TAU * i / 60.0)), roundf(-655.0 + 64.0 * cos(TAU * i / 60.0))])
		marks.draw_all()
	if scene.has("low"):
		for i: int in 60:
			windows.tick(0.1, at + speed * (i * 0.1 - 1.0) * 0.4, 45.0)


func _put_back_floor_now() -> void:
	for piece: Node3D in _hidden:
		piece.visible = true
	_hidden.clear()
	tower.card.visible = false
