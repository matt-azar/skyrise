class_name PierMoonRide
extends Prop
## A Trip to the Moon: six crescent boats on slow water, past eight painted scenes.
##
## The boats keep the same time apart and never meet. `clock` counts how many boats
## have come in, so whole numbers are rests with a boat at the dock. Nothing here
## draws or moves unless somebody is riding, or near the front.

## Somebody has come near the front, or gone away.
signal woken(near: bool)
## The boats have set off, or come to rest.
signal ran(running: bool)

const GROUP := &"pier_moon"
const BOATS := 6
const LAP := 108.0 ## Seconds around.
const STEP := 0.1 ## Metres between points of the path.
const NEAR := 15.0
const FRONT := -9.75 ## The wall with the moon in it.
const AHEAD := 5.5 ## How far before its lamps a scene is drawn, dark.
const ANYWHERE := 1000.0

var clock := 0.0
var trips := 0
var boats: Array[PierMoonBoat] = []
var scenes: Array[PierMoonScene] = []
var seat: PierSeat
## The boat with somebody in it, or -1.
var rider := -1

var _goal := 0.0
var _home_at := 0.0 # What the clock says when the rider's boat is home.
var _left_at := 0.0
var _pace := 0.0
var _path := PackedVector2Array()
var _times := PackedFloat32Array() # When a boat reaches each point, from 0 to 1.
var _bumps: Array[float] = []
var _bumped := 0.0
var _before := 0.0 # Where the rider's boat was last
var _side := 1.0
var _near := false
var _time := 0.0
var _mount: Node3D
var _voice: Voice
var _music: AudioStreamPlayer3D
var _water: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _pool: Node3D
var _spoken := -1


static func of(node: Node) -> PierMoonRide:
	return node.get_tree().get_first_node_in_group(GROUP) as PierMoonRide


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	process_priority = -2
	var ride := Building.read_json("res://data/pier_moon/ride.json")
	for point: Array in ride.path:
		_path.append(Vector2(point[0], point[1]))
	for bump: float in ride.bumps:
		_bumps.append(bump)
	var gear := PierMoonFlats.gear()
	for about: Dictionary in ride.scenes:
		var scene := PierMoonScene.make(about, gear)
		add_child(scene)
		scenes.append(scene)
	_time_path()
	_fill(ride.water, ride.level)
	for i: int in BOATS:
		var boat := PierMoonBoat.make(i + 1)
		add_child(boat)
		boats.append(boat)
	_mount = pivot(Vector3.ZERO)
	seat = PierSeat.add(self, "Ride to the moon", "Look around. The boat knows the way.   [Esc] Get off", Vector3(1.0, 1.3, 0.22), Vector3(0.4, 0.85, -8.06), _mount, Vector3(0, 0.99, 0.16))
	seat.began.connect(_board)
	seat.finished.connect(_get_off)
	_voice = Voice.add_to(self, Vector3.ZERO, -2.0)
	_voice.earshot = ANYWHERE # The rider's body is still at the gate.
	_music = loop("loop_pier_moon_box", Vector3(-4.3, 1.6, -9.9), -17.0, 13.0)
	_water = loop("loop_pier_moon_water", Vector3(0.4, 0.4, -8.8), -15.0, 11.0)
	_lamp = lamp(Vector3.ZERO, Color.WHITE, 0.0, 3.4)
	_lamp.visible = false
	_place_boats(0.0)
	var watch := Timer.new()
	watch.wait_time = 0.4
	watch.autostart = true
	watch.timeout.connect(_look_around)
	add_child(watch)
	set_process(false)


func capture() -> Variant:
	return {"trips": trips, "clock": ceilf(clock - 0.001)}


func restore(state: Variant) -> void:
	trips = int(state.get("trips", 0))
	clock = fposmod(float(state.get("clock", 0)), BOATS)
	_goal = clock
	_place_boats(0.0)


func is_running() -> bool:
	return clock < _goal


## How far a boat has gone from the dock, in metres.
func gone(boat: int) -> float:
	var t := fposmod(clock + boat, BOATS) / BOATS
	var i := clampi(_times.bsearch(t) - 1, 0, _times.size() - 2)
	return (i + inverse_lerp(_times[i], _times[i + 1], t)) * STEP


## Sends the boats on by one, even with nobody in them.
func send() -> void:
	if rider >= 0:
		return
	_goal = minf(maxf(_goal, ceilf(clock - 0.001)) + 1.0, clock + 3.0)
	sound("pier_bell", Vector3(1.3, 1.2, -8.0), -8.0)
	_near = true
	_wake()


func _board() -> void:
	# The boat nearest the dock, even if it has only just left.
	var nearest := INF
	for i: int in BOATS:
		var past := fposmod(clock + i, BOATS)
		var away := minf(past, BOATS - past)
		if away < nearest:
			nearest = away
			rider = i
	var past := fposmod(clock + rider, BOATS)
	_home_at = roundf(clock + (BOATS - past) + (BOATS if past > BOATS / 2.0 else 0))
	_left_at = clock
	_goal = _home_at
	_spoken = -1
	for i: int in scenes.size(): # She gets one scene further every trip.
		scenes[i].place_her(i == trips % 7)
	sound("pier_bell", Vector3(1.3, 1.2, -8.0), -6.0)
	sound("pier_creak_1", Vector3(0.4, 0.4, -8.6), -12.0)
	_wake()


func _get_off() -> void:
	if not _voice.is_inside_tree(): # The floor is being taken away.
		return
	var share := (clock - _left_at) / maxf(_home_at - _left_at, 0.01)
	if share > 0.6: # Most of the way to the moon counts.
		trips += 1
		Pier.punch(self, "moon")
	if clock < _home_at - 0.001: # The boats float on to the next rest.
		_goal = minf(_goal, ceilf(clock))
	rider = -1
	_voice.quiet()
	_music.position = Vector3(-4.3, 1.6, -9.9)
	_show_scenes(-1.0)


func _process(delta: float) -> void:
	_time += delta
	_advance(delta)
	_bumped = move_toward(_bumped, 0.0, delta * 0.9)
	_place_boats(delta)
	var at := -1.0
	if rider >= 0:
		at = gone(rider)
		_tell(at)
		_music.position = boats[rider].position + Vector3(0, 0.6, 0)
		if clock >= _home_at:
			seat.leave()
			at = -1.0
	elif _is_inside(_eye()):
		at = _nearest(_eye())
	_show_scenes(at)
	for scene: PierMoonScene in scenes:
		if scene.visible:
			scene.run(delta, inverse_lerp(scene.from, scene.to, at))


func _advance(delta: float) -> void:
	if not is_running():
		return
	var left := (_goal - clock) * LAP / BOATS
	_pace = move_toward(_pace, clampf(left / 1.8, 0.06, 1.0), delta * 0.6)
	clock += delta * _pace * BOATS / LAP
	if clock >= _goal:
		clock = _goal
		_pace = 0.0
		ran.emit(false)
		sound("pier_moon_bump_1", Vector3(0.4, 0.4, -8.4), -14.0, 0.9)
		if rider < 0 and clock >= BOATS:
			clock -= BOATS
			_goal = clock


func _place_boats(delta: float) -> void:
	if rider >= 0:
		var now := gone(rider)
		for bump: float in _bumps:
			if now >= bump and now - bump < 0.5 and _bumped < 0.05 and delta > 0.0 and _before < bump:
				_bumped = 1.0
				_side = -_side
				sound("pier_moon_bump_%d" % (randi() % 2), boats[rider].position + Vector3(0, 0.3, -0.5), -7.0, randf_range(0.92, 1.08))
		_before = now
	for i: int in BOATS:
		var at := gone(i)
		var here := _at(at)
		var nose := _at(at + 0.34)
		var tail := _at(at - 0.34)
		var kick := _bumped * _bumped * _side if i == rider else 0.0
		var beat := _time + i * 2.1
		var turned := Basis(Vector3.UP, atan2(tail.x - nose.x, tail.y - nose.y) + 0.018 * sin(beat * 0.63) + 0.09 * kick * cos(_bumped * 9.0))
		var rocked := Basis.from_euler(Vector3(0.014 * sin(beat * 0.9) + 0.02 * kick, 0, 0.024 * sin(beat * 1.23) + 0.07 * kick * sin(_bumped * 11.0)))
		boats[i].transform = Transform3D(turned * rocked, Vector3(here.x, 0.30 + 0.007 * sin(beat * 1.6), here.y) + turned.x * 0.03 * kick)
	if rider >= 0:
		_mount.transform = boats[rider].transform


## Says each scene's words once, as its lamps come on.
func _tell(at: float) -> void:
	for i: int in scenes.size():
		if i > _spoken and at >= scenes[i].from and at < scenes[i].to:
			_spoken = i
			sound("pier_moon_lamp", scenes[i].lamp_at, -9.0, randf_range(0.95, 1.05))
			if scenes[i].horn != Vector3.ZERO:
				_voice.position = scenes[i].horn
			_voice.speak(scenes[i].words)
	_music.volume_db = move_toward(_music.volume_db, -19.0 if _voice.is_speaking() else -12.0, 0.2)


## Draws the scenes around a place on the path, and lights the ones that are there.
func _show_scenes(at: float) -> void:
	var lit: PierMoonScene
	for scene: PierMoonScene in scenes:
		scene.visible = at >= 0.0 and at > scene.from - AHEAD and at < scene.to + 1.5
		var on := scene.visible and at >= scene.from and at < scene.to
		if on != scene.is_lit():
			scene.light(on, rider < 0)
		if on:
			lit = scene
	if at < 0.0 and _near: # A little of the first one shows through the mouth.
		scenes[0].visible = true
	_lamp.visible = lit != null
	if lit != null:
		_lamp.position = lit.lamp_at + Vector3(0.25, 1.1, 0)
		_lamp.light_color = lit.lamp_color
		_lamp.light_energy = 0.9


func _look_around() -> void:
	var near := _eye().distance_to(Vector3(0, 1.5, -9.0)) < NEAR and absf(_eye().y - 1.5) < 2.4
	if rider < 0 and near != _near:
		_near = near
		_wake()
	if not near and rider < 0 and is_running(): # Nobody sees them drift in.
		clock = _goal


func _wake() -> void:
	set_process(_near or rider >= 0)
	woken.emit(_near)
	ran.emit(is_running())
	for speaker: AudioStreamPlayer3D in [_music, _water]:
		if _near and not speaker.playing:
			speaker.play()
		elif not _near:
			speaker.stop()
	if not _near:
		_show_scenes(-1.0)
		scenes[0].visible = false


func _eye() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return to_local(camera.global_position) if camera != null else Vector3.INF


func _is_inside(eye: Vector3) -> bool:
	return eye.z < FRONT - 0.1 and eye.z > -14.9 and eye.x > -6.0 and eye.x < 7.9 and eye.y > 0.0 and eye.y < 3.8


func _nearest(eye: Vector3) -> float:
	var best := 0
	for i: int in _path.size():
		if _path[i].distance_squared_to(Vector2(eye.x, eye.z)) < _path[best].distance_squared_to(Vector2(eye.x, eye.z)):
			best = i
	return best * STEP


func _at(distance: float) -> Vector2:
	var i := fposmod(distance / STEP, _path.size())
	return _path[int(i)].lerp(_path[(int(i) + 1) % _path.size()], fmod(i, 1.0))


## Boats dawdle in the scenes and hurry along the front.
func _time_path() -> void:
	var total := 0.0
	for i: int in _path.size() + 1:
		_times.append(total)
		total += 1.0 if _path[i % _path.size()].y < FRONT else 0.72
	var whole := _times[-1]
	for i: int in _times.size():
		_times[i] /= whole


func _fill(rects: Array, level: float) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/moon_water.gdshader")
	_pool = pivot(Vector3.ZERO)
	for outside: bool in [true, false]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var found: Array = rects.filter(func(rect: Array) -> bool: return (float(rect[1]) >= FRONT - 0.01) == outside)
		if outside:
			found.append([1.18, -9.66, 3.62, -9.34]) # The mill race
		for rect: Array in found:
			var corners: Array[Vector3] = [Vector3(rect[0], level, rect[1]), Vector3(rect[2], level, rect[1]), Vector3(rect[2], level, rect[3]), Vector3(rect[0], level, rect[3])]
			for k: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(corners[k])
		tool.set_material(paint)
		var sheet := part(tool.commit(), Vector3.ZERO, _pool)
		sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
