class_name Prospera
extends Node3D
## The giant Pacific octopus in the den. She hides against the wall, comes to
## look at whoever looks at her, copies what they do, and likes jars.
## Now and then she is somewhere else.

signal jar_changed

enum { REST, WATCH, GLASS, EAT, STARTLED, JAR }

const GROUP := &"prospera"
const ARMS := 8
const JOINTS := ArmShapes.JOINTS
## Of the meshes, which are of a middling octopus.
const SIZE := 1.25
const LONG := ArmShapes.LONG * SIZE
const REACH := 0.86 * SIZE
const JAR_SECONDS := 50.0
const FAR := 12.0
## How likely she is to be out when the player comes back to the floor.
const OUT_CHANCE := 0.34
const BODY := preload("res://game/props/aquarium/soft_octopus.obj")

var tank: Tank
var species := "octopus"
var state := REST
## "shelf", "held", "tank" or "open".
var jar := "shelf"
var progress := 0.0
## The jar's lid lies on the floor outside. Nobody saw how.
var lid_out := false
## Which of the places outside the tank she is in, or -1.
var away := -1

var _was_away := true # Never out on the first visit.
var _head := Vector3.ZERO
var _turn := Quaternion.IDENTITY
var _speed := Vector3.ZERO
var _joints := PackedVector3Array()
var _unders := PackedVector3Array()
var _tips := PackedVector3Array()
var _stepping: Array[bool] = []
var _surface: Array[Vector3] = [] # Which way each arm's tip clings.
var _arms_skin: ShaderMaterial
var _body_skin: ShaderMaterial
var _eyes: Array[MeshInstance3D] = []
var _eye_skins: Array[ShaderMaterial] = []
var _body: Node3D
var _arm_mesh: MeshInstance3D
var _seen_for := 0.0
var _still_for := 0.0
var _busy := 0.0
var _taps := 0.0
var _tap_at := Vector3.ZERO
var _tap_wait := 0.0
var _bite := 0.0
var _clock := 0.0
var _mood := {"camo": 1.0, "pale": 0.0, "flush": 0.0, "bumps": 0.8, "lid": 0.7, "wide": 0.3}
var _shy := 0.0
var _glad := 0.0
var _tint := Color(0.72, 0.27, 0.15)
var _tint_from: Held
var _jar: PuzzleJar
var _lid: Hands.Dropped
var _twist_wait := 0.0


static func find(from: Node) -> Prospera:
	return from.get_tree().get_first_node_in_group(GROUP) as Prospera


func _init(new_tank: Tank) -> void:
	tank = new_tank
	name = "Prospera"


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(&"sea_life")
	add_to_group(FloorManager.PERSIST)
	_build()
	tank.startled.connect(_on_startled)
	_settle()
	_show()


# --- For others ---

## Where she is in the tank, for the spotter's card. She does not count while hidden.
func positions() -> PackedVector3Array:
	return PackedVector3Array([_head]) if away < 0 else PackedVector3Array()


## Somebody knocked by the tank: she comes to see.
func call_over() -> void:
	if away < 0:
		_shy = 0.0
		_seen_for = 3.0


## The slot beside the tank drops the jar in.
func take_jar() -> void:
	jar = "tank"
	progress = 0.0
	_glad = 1.0
	_place_jar(true)
	jar_changed.emit()


func jar_place() -> Vector3:
	return Vector3(tank.water.end.x - 0.52, tank.water.position.y + 0.02, tank.water.get_center().z + 0.35)


## The player has the lid again.
func lid_taken() -> void:
	lid_out = false


func go_out(place: int) -> void:
	away = place
	_body.visible = away < 0
	_arm_mesh.visible = away < 0
	for spot: ProsperaOut in _spots():
		spot.show_her(false)
	var spots := _spots()
	if away >= 0 and not spots.is_empty():
		spots[away % spots.size()].show_her(true)


func capture() -> Variant:
	return {"jar": jar, "progress": progress, "lid_out": lid_out, "away": away, "was_away": _was_away}


func restore(saved: Variant) -> void:
	var was := saved as Dictionary
	jar = String(was.get("jar", "shelf"))
	progress = float(was.get("progress", 0.0))
	lid_out = bool(was.get("lid_out", false))
	if jar == "open" or (jar == "held" and not Hands.has(self, "puzzle_jar")):
		# Back on its shelf and shut. The keepers must have seen to it.
		jar = "shelf"
		lid_out = false
	elif jar == "tank":
		progress = 1.0 # She had all the time she wanted.
		jar = "open"
		lid_out = true
	_place_jar(false)
	if lid_out:
		FloorManager.when_complete(_leave_lid)
	_was_away = int(was.get("away", -1)) >= 0
	if not _was_away and jar == "shelf" and randf() < OUT_CHANCE:
		FloorManager.when_complete(_go_somewhere)
	jar_changed.emit()


func _go_somewhere() -> void:
	var spots := _spots()
	if not spots.is_empty():
		go_out(randi() % spots.size())


func _spots() -> Array[ProsperaOut]:
	var result: Array[ProsperaOut] = []
	result.assign(get_tree().get_nodes_in_group(ProsperaOut.GROUP))
	return result


# --- What she does ---

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if away >= 0:
		return
	if jar == "tank":
		_open_jar(delta)
	elif jar == "open" and not lid_out and progress >= 1.0 and not _is_watched():
		lid_out = true
		_leave_lid()
	if not tank.awake or not _is_near():
		return
	_clock += delta
	_think(delta)
	_move(delta)
	_move_arms(delta)
	_show()


func _eye() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return tank.to_local(camera.global_position) if camera != null else Vector3(12, 5.6, -2.7)


func _is_near() -> bool:
	return _eye().distance_squared_to(tank.water.get_center()) < FAR * FAR


func _is_watched() -> bool:
	return tank.awake and _eye().distance_to(tank.water.get_center()) < 6.0


func _think(delta: float) -> void:
	var eye := _eye()
	var out := eye.x - tank.water.end.x
	var beside := absf(eye.z - tank.water.get_center().z) - tank.water.size.z / 2.0
	var is_close := out > 0.0 and out < 1.7 and beside < 0.5
	var is_there := out > 0.0 and out < 4.5 and beside < 2.0
	_seen_for = _seen_for + delta if is_close else maxf(_seen_for - delta * 0.5, 0.0)
	_shy = maxf(_shy - delta, 0.0)
	_glad = maxf(_glad - delta * 0.09, 0.0)
	_taps = maxf(_taps - delta * 0.4, 0.0)
	_tap_wait -= delta
	_busy -= delta
	var morsel := tank.nearest_morsel(_head, ["shrimp", "squid"])
	if _shy > 0.0:
		state = STARTLED
	elif morsel != null:
		state = EAT
		_eat(morsel, delta)
	elif jar == "tank":
		state = JAR
	elif is_there and _seen_for > 1.4:
		state = GLASS
	elif is_there:
		state = WATCH
	elif state != REST:
		_still_for += delta
		if _still_for > 5.0:
			state = REST
	if state != REST and is_there:
		_still_for = 0.0
	_study()


func _eat(morsel: Morsel, delta: float) -> void:
	_bite -= delta
	if _bite <= 0.0 and _head.distance_to(morsel.at) < 0.5:
		_bite = 0.3
		_glad = 1.0
		morsel.eat()
		morsel.eat()


## She takes on some of the color of what the player holds up.
func _study() -> void:
	var held := Hands.carried(self) if state == GLASS else null
	if held != _tint_from:
		_tint_from = held
		_tint = Color(0.72, 0.27, 0.15)
		if held != null:
			_glad = maxf(_glad, 0.35)
			var found := _color_of(held)
			if found.a > 0.0:
				_tint = _tint.lerp(found, 0.75)


func _color_of(held: Held) -> Color:
	var best := Color(0, 0, 0, 0)
	for node: Node in held.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var paint := mesh.get_active_material(0) as BaseMaterial3D
		if paint != null and (best.a == 0.0 or paint.albedo_color.s > best.s):
			best = paint.albedo_color
			best.a = 1.0
	return best


func _on_startled(at: Vector3) -> void:
	if away >= 0:
		return
	_taps += 1.0
	if state in [GLASS, WATCH, JAR] and _taps < 3.0:
		# She answers a tap with a tap in the same place.
		_tap_at = Vector3(tank.water.end.x, at.y, at.z)
		_tap_wait = 0.9
		_busy = 3.2
		_seen_for = maxf(_seen_for, 2.0)
	else:
		_shy = 5.0
		_taps = 0.0
		_glad = 0.0
		tank.sound("aquarium_suckers", _head, -12.0, 0.8)


func _open_jar(delta: float) -> void:
	if _shy <= 0.0 and _head.distance_to(jar_place()) < 0.75:
		progress += delta / JAR_SECONDS
	elif not _is_near() or not tank.awake:
		progress += delta / JAR_SECONDS
	_jar.lid.rotation.y = progress * TAU * 2.5
	_jar.lid.position.y = PuzzleJar.LID_AT + progress * 0.012
	_twist_wait -= delta
	if _twist_wait <= 0.0:
		_twist_wait = randf_range(3.0, 6.0)
		tank.sound("aquarium_jar_twist", jar_place(), -17.0, randf_range(0.8, 1.0))
	if progress >= 1.0:
		progress = 1.0
		jar = "open"
		_jar.show_lid(false)
		tank.sound("aquarium_jar_pop", jar_place(), -8.0)
		tank.feed(&"shrimp", jar_place() + Vector3(0, 0.3, 0))
		_glad = 1.0
		Facts.announce(&"device_used", "prospera_jar")
		jar_changed.emit()


## The lid, wet, on the floor in front of the glass.
func _leave_lid() -> void:
	if is_instance_valid(_lid):
		return
	_lid = Hands.Dropped.new(PuzzleJar.held_lid())
	tank.add_child(_lid)
	_lid.position = Vector3(tank.water.end.x + 0.75, 4.02, tank.water.get_center().z + 0.5)
	_lid.rotation.y = 1.1
	_lid.tree_exited.connect(lid_taken)
	tank.sound("aquarium_jar_pop", _lid.position, -14.0, 1.4)


func _place_jar(sinks: bool) -> void:
	var is_in := jar in ["tank", "open"]
	if is_in and _jar == null:
		_jar = PuzzleJar.new_in(tank)
		tank.add_child(_jar)
	if _jar == null:
		return
	_jar.visible = is_in
	_jar.show_lid(jar == "tank")
	_jar.position = jar_place()
	if sinks:
		_jar.position.y = tank.water.end.y - 0.25
		create_tween().tween_property(_jar, "position", jar_place(), 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


# --- Moving ---

func _wanted_place() -> Transform3D:
	var water := tank.water
	var eye := _eye()
	var home := Vector3(water.position.x + 0.75, water.position.y + 0.08, water.position.z + 0.85)
	if tank.facts.has("home"): # Where the scenery leaves room for her.
		home = SeaLife.vector(tank.facts.home)
	match state:
		GLASS:
			var at := Vector3(water.end.x - 0.4, clampf(eye.y - 0.2, water.position.y + 0.2, water.end.y - 0.55),
					clampf(eye.z, water.position.z + 0.6, water.end.z - 0.6))
			at += Vector3(0, sin(_clock * 0.5) * 0.02, sin(_clock * 0.31) * 0.05)
			return Transform3D(_facing(eye, 0.5 + 0.25 * sin(_clock * 0.17), 0.42), at)
		EAT:
			var morsel := tank.nearest_morsel(_head, ["shrimp", "squid"])
			if morsel != null:
				var from := (_head - morsel.at) * Vector3(1, 0, 1)
				var beside := from.normalized() * 0.16 if from.length() > 0.02 else Vector3(-0.16, 0, 0)
				return Transform3D(_facing(morsel.at, 0.0, 0.1), morsel.at + beside + Vector3(0, 0.12, 0))
		JAR:
			var at := jar_place() + Vector3(-0.23, 0.16, 0.03)
			return Transform3D(_facing(eye, 0.45, 0.15), at)
		STARTLED:
			return Transform3D(_facing(eye, 0.3, 0.0), Vector3(water.position.x + 0.45, water.position.y + 0.25, water.position.z + 0.5))
		WATCH:
			return Transform3D(_facing(eye, 0.35, 0.05), home + Vector3(0.12, 0.09, 0.05))
	return Transform3D(_facing(Vector3(water.end.x, home.y, water.get_center().z), 0.4, -0.08), home)


## Upright, looking at something with one eye more than the other. Tipping back
## brings the suckers toward it.
func _facing(toward: Vector3, aside: float, back: float) -> Basis:
	var way := (toward - _head) * Vector3(1, 0, 1)
	if way.length() < 0.05:
		way = Vector3.RIGHT
	return Basis(Vector3.UP, atan2(way.x, way.z) + aside) * Basis(Vector3.RIGHT, -back)


func _move(delta: float) -> void:
	var wanted := _wanted_place()
	var water := tank.water
	var inside := AABB(water.position + Vector3(0.45, 0.07, 0.48), water.size - Vector3(0.8, 0.55, 0.96))
	wanted.origin = wanted.origin.clamp(inside.position, inside.end)
	var hurry := 7.0 if state == STARTLED else 1.5
	_speed = _speed.lerp((wanted.origin - _head) * (2.6 if state == STARTLED else 1.1), 1.0 - exp(-hurry * delta))
	_speed = _speed.limit_length(1.6 if state == STARTLED else 0.34)
	_head += _speed * delta
	_turn = _turn.slerp(wanted.basis.get_rotation_quaternion(), 1.0 - exp(-(4.0 if state == STARTLED else 1.3) * delta))
	var goal := {"camo": 0.0, "pale": 0.0, "flush": _glad, "bumps": 0.12, "lid": 0.0, "wide": 0.45 + 0.4 * _glad}
	match state:
		REST:
			goal.merge({"camo": 0.93, "bumps": 1.0, "lid": 0.72, "wide": 0.1, "flush": 0.0}, true)
		WATCH:
			goal.merge({"camo": 0.55, "bumps": 0.6, "lid": 0.2, "flush": 0.0}, true)
		STARTLED:
			goal.merge({"pale": 0.9, "bumps": 0.0, "wide": 1.0, "flush": 0.0}, true)
	for key: String in _mood:
		var rate := 5.0 if state == STARTLED else 0.9
		_mood[key] = lerpf(_mood[key], goal[key], 1.0 - exp(-rate * delta))


## Where one arm wants its tip, and which way it clings there.
func _wanted_tip(arm: int) -> Array[Vector3]:
	var water := tank.water
	var turn := TAU * (arm + 0.5) / ARMS
	var basis_now := Basis(_turn)
	var out := basis_now * Vector3(sin(turn), 0, cos(turn))
	out = (out * Vector3(1, 0, 1)).normalized()
	var ground := water.position.y + 0.02
	var glass := water.end.x - 0.02
	if state == GLASS or (state == WATCH and arm in [0, 7] and _seen_for > 0.4):
		# Spread like a star, leaving a window in front of her eyes.
		var angle: float = [0.9, 1.5, 2.05, 2.75, -2.75, -2.05, -1.5, -0.9][arm]
		var spread: float = [0.8, 0.95, 0.95, 0.6, 0.6, 0.95, 0.95, 0.8][arm]
		var held := _tint_from
		var eye := _eye()
		if arm in [0, 7] and _busy > 0.0 and (_tap_at.z > _head.z) == (arm == 0):
			return [_tap_at + Vector3(-0.02, 0, 0), Vector3.RIGHT]
		if held != null and arm in [0, 7]:
			# Both front arms feel for the thing through the glass.
			var side := 0.07 if arm == 0 else -0.07
			return [Vector3(glass, eye.y - 0.18 + 0.05 * sin(_clock * 1.1 + arm), eye.z + side * (1.0 + 0.7 * sin(_clock * 0.8 + arm))), Vector3.RIGHT]
		var at := Vector3(glass, _head.y + 0.08 + cos(angle) * spread, _head.z + sin(angle) * spread)
		if at.y < ground + 0.03:
			return [Vector3(glass - 0.1 - 0.1 * absf(cos(angle)), ground, at.z), Vector3.DOWN]
		return [at, Vector3.RIGHT]
	if state == EAT and arm in [0, 7, 1, 6]:
		var morsel := tank.nearest_morsel(_head, ["shrimp", "squid"])
		if morsel != null:
			return [morsel.at + out * 0.04, Vector3.DOWN]
	if state == JAR and arm in [0, 1, 2, 5, 6, 7]:
		# Front arms turn the lid, the others hold on.
		var turning := arm * 0.85 + (sin(_clock * 1.3) * 1.1 if arm in [0, 7] else 0.12 * sin(_clock * 0.5 + arm))
		var up := 0.195 if arm in [0, 7] else 0.05 + 0.03 * (arm % 3)
		var ring := Vector3(cos(turning), 0, sin(turning)) * (0.055 if arm in [0, 7] else 0.08)
		return [jar_place() + Vector3(0, up, 0) + ring, -ring.normalized()]
	if state == STARTLED:
		return [_head - _speed.normalized() * 0.3 + out * 0.22 - Vector3(0, 0.15, 0), Vector3.DOWN]
	var long := 0.52 + 0.2 * sin(arm * 2.4)
	return [Vector3(_head.x, ground, _head.z) + out * long, Vector3.DOWN]


func _move_arms(delta: float) -> void:
	var water := tank.water.grow(-0.012)
	var basis_now := Basis(_turn)
	for arm: int in ARMS:
		var wanted := _wanted_tip(arm)
		var goal := wanted[0].clamp(water.position, water.end)
		var gap := goal.distance_to(_tips[arm])
		# Arms let go and take a new hold, one now and one then.
		if gap > (0.05 if state in [EAT, JAR] or _busy > 0.0 else 0.2 + 0.04 * (arm % 3)):
			_stepping[arm] = true
		elif gap < 0.02:
			_stepping[arm] = false
		if _stepping[arm]:
			_tips[arm] = _tips[arm].lerp(goal, 1.0 - exp(-(6.0 if state == STARTLED else 2.6) * delta))
		_surface[arm] = _surface[arm].lerp(wanted[1], 1.0 - exp(-3.0 * delta)).normalized()
		_bend_arm(arm, basis_now, water, minf(gap, 0.3), delta)
	if _busy > 0.0 and _tap_wait <= 0.0 and _tap_wait > -1.0:
		_tap_wait = -2.0
		tank.sound("button", _tap_at, -18.0, 0.75)


func _bend_arm(arm: int, basis_now: Basis, water: AABB, lift: float, delta: float) -> void:
	var turn := TAU * (arm + 0.5) / ARMS
	var out := basis_now * Vector3(sin(turn), 0, cos(turn))
	var down := basis_now * Vector3.DOWN
	var cling := _surface[arm]
	var from := _head + out * 0.075 * SIZE + basis_now * Vector3(0, 0.022 * SIZE, 0)
	var tip := _tips[arm]
	if from.distance_to(tip) > REACH:
		tip = from + (tip - from).normalized() * REACH
	# Lies along what it clings to before the tip, and lets go as it steps.
	var spare := maxf(LONG - from.distance_to(tip), 0.0)
	var along := (tip - from)
	along = (along - cling * along.dot(cling)).normalized()
	var a := from + out * (0.25 + spare * 0.2) + down * 0.03
	if state in [JAR, EAT]:
		a = from + out * (0.12 + spare * 0.12) + down * 0.14 # Draped over it.
	var b := tip - along * (0.32 + spare * 0.12) - cling * lift * 0.5
	var curl_side := cling.cross(along) * (1.0 if arm % 2 == 0 else -1.0)
	var curl := (3.4 if state == REST else 2.4) + 0.6 * sin(_clock * 0.5 + arm * 1.9)
	if state in [JAR, EAT] or (arm in [0, 7] and _busy > 0.0):
		curl = 0.0 # To the very tip.
	curl *= signf(curl_side.dot(Vector3.ONE) + 0.01)
	var last := from
	var way := Vector3.ZERO
	for j: int in JOINTS:
		var t := float(j) / (JOINTS - 1)
		var at := _bezier(from, a, b, tip, t)
		if t > 0.6 and curl != 0.0: # The tip rolls up, tighter toward the end.
			var s := (t - 0.6) / 0.4
			way = way.rotated(cling, curl * 0.42 * s)
			at = last + way * (1.0 - 0.42 * s)
		else:
			way = (at - last).limit_length(LONG / (JOINTS - 1))
		last = at
		var loose := sin(t * PI) * 0.022 + t * 0.008
		at += Vector3(sin(_clock * 0.9 + t * 6.0 + arm * 1.3), cos(_clock * 0.7 + t * 5.0 + arm), sin(_clock * 0.8 - t * 5.5 + arm * 2.1)) * loose
		var thick := ArmShapes.radius(t) * 0.75 * SIZE
		at = at.clamp(water.position + Vector3.ONE * thick, water.end - Vector3.ONE * thick)
		var i := arm * JOINTS + j
		var quick := lerpf(16.0, 3.2, t) if state != STARTLED else lerpf(30.0, 5.0, t)
		_joints[i] = from if j == 0 else _joints[i].lerp(at, 1.0 - exp(-quick * delta))
		var under := down.lerp(cling, smoothstep(0.1, 0.55, t)).normalized()
		_unders[i] = _unders[i].lerp(under, 1.0 - exp(-6.0 * delta))


func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	return a.bezier_interpolate(b, c, d, t)


## Puts everything where it wants to be at once.
func _settle() -> void:
	_head = _wanted_place().origin
	_turn = _wanted_place().basis.get_rotation_quaternion()
	for arm: int in ARMS:
		var wanted := _wanted_tip(arm)
		_tips[arm] = wanted[0]
		_surface[arm] = wanted[1]
	for i: int in 3:
		_move_arms(10.0)


func _show() -> void:
	_body.transform = Transform3D(Basis(_turn).scaled(Vector3.ONE * SIZE), _head)
	_arms_skin.set_shader_parameter(&"joints", _joints)
	_arms_skin.set_shader_parameter(&"unders", _unders)
	var light := (_arms_skin.get_shader_parameter(&"skin_light") as Color).lerp(_tint, 0.03)
	for skin: ShaderMaterial in [_arms_skin, _body_skin]:
		for key: String in ["camo", "pale", "flush", "bumps"]:
			skin.set_shader_parameter(key, _mood[key])
		skin.set_shader_parameter(&"cloud_at", _clock)
		skin.set_shader_parameter(&"skin_light", light)
	var breath := pow(0.5 + 0.5 * sin(_clock * (1.4 if state == REST else 2.3 + _glad * 2.0)), 1.5)
	_body_skin.set_shader_parameter(&"breath", breath)
	var target := _eye()
	if state == JAR and fmod(_clock, 9.0) < 6.0:
		target = jar_place() + Vector3(0, 0.15, 0)
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		var middle := _body.transform * _eyes[i].position
		var out := Basis(_turn) * Vector3(side, 0.05, 0.35).normalized()
		var way := (target - middle).normalized()
		var angle := out.angle_to(way)
		if angle > 0.75:
			way = out.slerp(way, 0.75 / angle)
		_eyes[i].basis = Basis(_turn).inverse() * Basis.looking_at(way)
		_eye_skins[i].set_shader_parameter(&"lid", _mood.lid)
		_eye_skins[i].set_shader_parameter(&"wide", _mood.wide)
		_eye_skins[i].set_shader_parameter(&"lid_color", light.lerp(Color(0.4, 0.5, 0.5), _mood.camo * 0.8))


func _build() -> void:
	_joints.resize(ARMS * JOINTS)
	_unders.resize(ARMS * JOINTS)
	_tips.resize(ARMS)
	for i: int in ARMS:
		_stepping.append(false)
		_surface.append(Vector3.DOWN)
	var camo := Color(0.45, 0.62, 0.66).darkened(0.22)
	_arms_skin = tank.wet(preload("res://game/props/aquarium/soft_arm.gdshader"), {"camo_color": camo, "skin_light": _tint, "thick": SIZE})
	_body_skin = tank.wet(preload("res://game/props/aquarium/soft_body.gdshader"), {"camo_color": camo, "skin_light": _tint})
	_arm_mesh = MeshInstance3D.new()
	_arm_mesh.name = "Arms"
	_arm_mesh.mesh = ArmShapes.build(ARMS, true)
	_arm_mesh.material_override = _arms_skin
	_arm_mesh.custom_aabb = tank.water
	_plain(_arm_mesh, self)
	_body = Node3D.new()
	_body.name = "Head"
	add_child(_body)
	var body := MeshInstance3D.new()
	body.mesh = BODY
	body.material_override = _body_skin
	_plain(body, _body)
	for side: float in [1.0, -1.0]:
		var skin := tank.wet(preload("res://game/props/aquarium/soft_eye.gdshader"))
		var ball := MeshInstance3D.new()
		ball.mesh = Shapes.sphere(Vector3.ONE * 0.074, null, 20)
		ball.material_override = skin
		ball.position = Vector3(side * 0.117, 0.188, 0.002)
		_plain(ball, _body)
		_eyes.append(ball)
		_eye_skins.append(skin)


func _plain(node: MeshInstance3D, parent: Node3D) -> void:
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
