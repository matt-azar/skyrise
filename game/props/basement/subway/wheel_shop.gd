class_name SubwayWheelShop
extends Prop
## Three pairs of wheels on a track with a turntable. They roll when pushed, a tap
## tells a cracked wheel from a good one, and each pair belongs on one of two sidings.
##
## The main track runs along X and the scrap siding along +Z, with the turntable at
## the origin. A pair's place is how far it is from the middle of the table.

const MAIN := 0
const SCRAP := 1
const RADIUS := 0.41
const RAIL := 0.06
const EDGE := 1.25 ## Of the turntable.
const STARTS: Array[float] = [-6.3, -4.4, -2.5]
## How far a pair can roll on each track.
const ENDS: Array[Vector2] = [Vector2(-6.6, 6.0), Vector2(-0.9, 4.95)]
const PUSH := 0.72 ## Meters a second that one push adds.
const FASTEST := 2.4
const ROLLING := 0.13 ## Lost speed each second.
const DIP := 1.1 ## The table is hollow in the middle, and holds what rolls in slowly.
const TURN_SECONDS := 1.7
const STEEL := "#918a7e r0.3 m0.75"
const CAST := "#6a2c20 r0.55 m0.15"

var lines: Array[int] = [MAIN, MAIN, MAIN]
var places: Array[float] = [-6.3, -4.4, -2.5]
var speeds: Array[float] = [0.0, 0.0, 0.0]
var cracked := 3 ## The pair times two, plus one for the wheel on the far side.
var pushes := 0
var best := 0
var table := MAIN ## The track the table lies along.
var is_sorted := false

var _pairs: Array[AnimatableBody3D] = []
var _axles: Array[Node3D] = []
var _deck: Node3D
var _lever: Node3D
var _hammer: Node3D
var _chalk: Label3D
var _roll: AudioStreamPlayer3D
var _turning := -1.0 # From 0 to 1, or -1.
var _angle := 0.0
var _rest := 0.0


func _ready() -> void:
	remember()
	_deck = pivot(Vector3.ZERO)
	_build_deck()
	_lever = pivot(Vector3(1.62, 0.5, -1.3))
	cylinder(0.02, 0.62, Vector3(0, 0.31, 0), STEEL, _lever)
	ball(0.034, Vector3(0, 0.63, 0), "#8f2018 r0.4", _lever)
	_lever.rotation.z = -0.4
	handle("Turn the table", Vector3(0.6, 0.6, 0.35), Vector3(1.68, 0.85, -1.3), _pull)
	for i: int in 3:
		_build_pair(i)
	_hammer = pivot(Vector3.ZERO)
	var head := (load("res://art/models/cross_pein_hammer/cross_pein_hammer.gltf") as PackedScene).instantiate() as Node3D
	head.scale = Vector3.ONE * 1.3
	_hammer.add_child(head)
	_hammer.hide()
	var slate := pivot(Vector3(2.62, 1.12, -1.255))
	slate.rotation.x = -0.12
	words("Strike both wheels.\nA good wheel rings.", 0.078, Vector3(0, 0.13, 0.024), Color("ddd8ca"), "hand", slate)
	_chalk = words("", 0.085, Vector3(0, -0.13, 0.024), Color("ddd8ca"), "hand", slate)
	handle("Start again", Vector3(0.84, 0.6, 0.12), Vector3(2.62, 1.12, -1.22), func(_player: Player) -> void:
		sound("bowling_chalk", Vector3(2.62, 1.1, -1.2), -8.0)
		start_again(randi() % 6))
	for sign: Array in [["GOOD", Vector3(6.84, 1.3, 0), -PI / 2.0], ["SCRAP", Vector3(0, 1.3, 5.79), PI]]:
		var painted := words(sign[0] as String, 0.2, sign[1] as Vector3, Color("e4d9bd"), "sign")
		painted.rotation.y = float(sign[2])
	_roll = loop("loop_subway_handcar", Vector3(0, 0.3, 0), -40.0, 26.0)
	Blocks.light_from_probes(self)
	_show()
	set_physics_process(false)


func capture() -> Variant:
	return {"lines": lines, "places": places, "cracked": cracked, "pushes": pushes, "best": best, "table": table, "sorted": is_sorted}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	lines.assign((kept.lines as Array).map(func(value: Variant) -> int: return int(value)))
	places.assign((kept.places as Array).map(func(value: Variant) -> float: return float(value)))
	speeds.assign([0.0, 0.0, 0.0])
	cracked = int(kept.cracked)
	pushes = int(kept.pushes)
	best = int(kept.best)
	table = int(kept.table)
	is_sorted = bool(kept.sorted)
	_turning = -1.0
	_angle = -table * PI / 2.0
	_show()
	set_physics_process(true)


func start_again(new_cracked: int) -> void:
	cracked = new_cracked
	pushes = 0
	is_sorted = false
	table = MAIN
	_turning = -1.0
	_angle = 0.0
	lines.assign([MAIN, MAIN, MAIN])
	places.assign(STARTS)
	speeds.assign([0.0, 0.0, 0.0])
	_show()


func is_still() -> bool:
	return _turning < 0.0 and speeds.all(func(speed: float) -> bool: return speed == 0.0)


## Pushes a pair along its track. `way` is 1 away from the start of the track.
func push(pair: int, way: float) -> void:
	speeds[pair] = clampf(speeds[pair] + way * PUSH, -FASTEST, FASTEST)
	pushes += 1
	is_sorted = false
	_rest = 0.0
	sound("subway_wheels_push", _pairs[pair].position, -8.0, randf_range(0.92, 1.08))
	_show()
	set_physics_process(true)
	fact("subway_wheel_push")


## Turns the table a quarter, with whatever stands in the middle of it.
func turn() -> bool:
	if _turning >= 0.0:
		return false
	for i: int in 3:
		if lines[i] == table and absf(places[i]) > 0.06 and absf(places[i]) < EDGE + RADIUS:
			return false
	_turning = 0.0
	sound("subway_table_turn", Vector3.UP * 0.1, -4.0)
	set_physics_process(true)
	return true


func _pull(_player: Player) -> void:
	var worked := turn()
	var pull := create_tween()
	pull.tween_property(_lever, ^"rotation:z", 0.4 if worked else -0.25, 0.22 if worked else 0.08)
	pull.tween_property(_lever, ^"rotation:z", -0.4, 0.5 if worked else 0.12)
	sound("subway_lever" if worked else "subway_lever_stuck", _lever.position, -6.0)
	if not worked and _turning < 0.0:
		Captions.say(self, "The wheels are not in the middle of the table.")


func _on_pushed(player: Player, pair: int) -> void:
	var side := "x" if lines[pair] == MAIN else "z"
	var from := to_local(player.global_position)
	var gap := places[pair] - float(from[side])
	if absf(gap) < 0.3: # Beside it: the way they look.
		gap = (global_basis.inverse() * -player.camera.global_basis.z)[side]
	push(pair, signf(gap) if gap != 0.0 else 1.0)


func _on_struck(_player: Player, pair: int, side: int) -> void:
	var is_bad := cracked == pair * 2 + side
	var body := _pairs[pair]
	var out := -1.0 if side == 0 else 1.0
	var at := body.transform * Vector3(0.16, 0.12, out * 0.83)
	sound("subway_wheel_bad" if is_bad else "subway_wheel_good", at, -2.0, 1.0 + 0.02 * pair)
	Captions.say(self, "The wheel makes a dull sound." if is_bad else "The wheel rings.")
	fact("subway_wheel_struck")
	_hammer.show()
	_hammer.position = at
	_hammer.rotation = Vector3(0, body.rotation.y + (0.0 if out > 0.0 else PI), 0)
	_hammer.rotate_object_local(Vector3.RIGHT, 0.9)
	var swing := create_tween()
	swing.tween_property(_hammer, ^"rotation:x", 0.0, 0.07)
	swing.tween_property(_hammer, ^"rotation:x", 0.8, 0.2)
	swing.tween_callback(_hammer.hide)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := to_local(player.global_position) if player != null else Vector3.INF
	if _turning >= 0.0:
		_turn_on(delta, near)
	for step: int in 2:
		_roll_on(delta / 2.0, near)
	var fastest := 0.0
	for i: int in 3:
		if absf(speeds[i]) > fastest:
			fastest = absf(speeds[i])
			_roll.position = _pairs[i].position
	if (fastest > 0.03) != _roll.playing:
		_roll.playing = fastest > 0.03
	_roll.volume_db = linear_to_db(clampf(fastest / 1.6, 0.01, 1.0)) - 4.0
	_roll.pitch_scale = 0.55 + fastest * 0.22
	_place()
	_rest = _rest + delta if is_still() else 0.0
	if _rest > 0.5:
		_check()
		set_physics_process(false)


func _turn_on(delta: float, near: Vector3) -> void:
	if Vector2(near.x, near.z).length() < EDGE + 0.35 and absf(near.y) < 1.5:
		return # It waits for whoever stands on it.
	_turning += delta / TURN_SECONDS
	_angle = -PI / 2.0 * (table + smoothstep(0.0, 1.0, _turning))
	if _turning < 1.0:
		return
	_turning = -1.0
	for i: int in 3:
		if lines[i] == table and absf(places[i]) < EDGE:
			lines[i] = 1 - table
			places[i] = 0.0
	table = 1 - table
	_angle = -PI / 2.0 * table
	sound("subway_points", Vector3.UP * 0.1, -8.0)


func _roll_on(delta: float, near: Vector3) -> void:
	for i: int in 3:
		var open := table == lines[i] and _turning < 0.0
		var on_table := absf(places[i]) < 1.0
		if on_table and not open:
			continue
		if on_table:
			speeds[i] = (speeds[i] - DIP * places[i] * delta) * exp(-0.45 * delta)
			speeds[i] = move_toward(speeds[i], 0.0, 0.02 * delta)
			if absf(speeds[i]) < 0.03 and absf(places[i]) < 0.05:
				if speeds[i] != 0.0:
					sound("subway_joint", Vector3.UP * 0.1, -20.0)
				speeds[i] = 0.0
				places[i] = 0.0
		else:
			speeds[i] = move_toward(speeds[i], 0.0, ROLLING * delta)
		if speeds[i] == 0.0:
			continue
		if _is_in_way(i, near):
			speeds[i] = 0.0
			continue
		var before := places[i]
		places[i] += speeds[i] * delta
		var low := ENDS[lines[i]].x
		var high := ENDS[lines[i]].y
		if not open:
			if before < 0.0:
				high = -EDGE - RADIUS
			else:
				low = EDGE + RADIUS
		if places[i] < low or places[i] > high:
			places[i] = clampf(places[i], low, high)
			_bump(i, absf(speeds[i]))
			speeds[i] *= -0.28 if absf(speeds[i]) > 0.15 else 0.0
		elif absf(before) > EDGE != (absf(places[i]) > EDGE):
			sound("subway_joint", _pairs[i].position, -14.0, 1.2)
	for i: int in 3:
		for j: int in range(i + 1, 3):
			if lines[i] == lines[j]:
				_meet(i, j)


## Two pairs on one track knock together, and the one that was struck rolls on.
func _meet(i: int, j: int) -> void:
	var gap := places[j] - places[i]
	var room := RADIUS * 2.0 + 0.02
	if absf(gap) >= room:
		return
	var way := signf(gap) if gap != 0.0 else 1.0
	var closing := (speeds[i] - speeds[j]) * way
	var over := room - absf(gap)
	var moving := i if absf(speeds[i]) >= absf(speeds[j]) else j
	places[moving] += over * way * (-1.0 if moving == i else 1.0)
	if closing <= 0.0:
		return
	_bump(i, closing)
	var middle := (speeds[i] + speeds[j]) / 2.0
	speeds[i] = middle - way * closing * 0.38
	speeds[j] = middle + way * closing * 0.38


func _bump(pair: int, hard: float) -> void:
	if hard > 0.12:
		sound("subway_wheels_meet", _pairs[pair].position, lerpf(-20.0, -2.0, clampf(hard / 1.6, 0.0, 1.0)), randf_range(0.95, 1.05))


func _is_in_way(pair: int, near: Vector3) -> bool:
	var along := near.x if lines[pair] == MAIN else near.z
	var across := near.z if lines[pair] == MAIN else near.x
	var gap := along - places[pair]
	return absf(near.y) < 1.5 and absf(across) < 0.8 + Player.RADIUS and gap * speeds[pair] > 0.0 and absf(gap) < RADIUS + Player.RADIUS + 0.04


## The good pairs belong past the table on the main track, and the bad one on the siding.
func _check() -> void:
	if is_sorted:
		return
	for i: int in 3:
		@warning_ignore("integer_division")
		var wanted := SCRAP if cracked / 2 == i else MAIN
		if lines[i] != wanted or places[i] < EDGE:
			return
	is_sorted = true
	best = pushes if best == 0 else mini(best, pushes)
	sound("bowling_chalk", Vector3(2.62, 1.1, -1.2), -8.0)
	Captions.say(self, "All the wheels are on the right track. It took %d pushes." % pushes)
	fact("subway_wheels_sorted")
	_show()


func _show() -> void:
	_chalk.text = "Pushes  %d\nBest  %s" % [pushes, str(best) if best > 0 else "-"]
	_place()


func _place() -> void:
	_deck.rotation.y = _angle
	for i: int in 3:
		var body := _pairs[i]
		if lines[i] == table and absf(places[i]) < EDGE and _turning >= 0.0:
			body.transform = Transform3D(Basis(Vector3.UP, _angle), Vector3.ZERO)
		elif lines[i] == MAIN:
			body.transform = Transform3D(Basis.IDENTITY, Vector3(places[i], 0, 0))
		else:
			body.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0, 0, places[i]))
		_axles[i].rotation.z = -places[i] / RADIUS


func _build_deck() -> void:
	lathe([Vector2(0, 0.0), Vector2(1.22, 0.0), Vector2(1.22, 0.04), Vector2(1.17, 0.04), Vector2(1.17, 0.012), Vector2(0, 0.012)], Vector3.ZERO, "#33191a r0.5 m0.3", _deck)
	for i: int in 13:
		var x := (i - 6) * 0.178
		var half := sqrt(1.165 * 1.165 - pow(absf(x) + 0.085, 2.0)) if absf(x) < 1.06 else 0.36
		box(Vector3(0.17, 0.034, half * 2.0), Vector3(x, 0.017, 0), ["#5a4331 r0.85", "#4e3a2b r0.85", "#64503b r0.85"][(i * 5) % 3] as String, _deck)
	for z: float in [-0.72, 0.72]:
		box(Vector3(1.86, 0.03, 0.07), Vector3(0, 0.045, z), STEEL, _deck)
		box(Vector3(1.8, 0.012, 0.14), Vector3(0, 0.04, z), CAST, _deck)
	for i: int in 8:
		var turned := TAU * (i + 0.5) / 8.0
		cylinder(0.022, 0.014, Vector3(cos(turned) * 1.195, 0.046, sin(turned) * 1.195), STEEL, _deck)
	BarMesh.merge(_deck)


func _build_pair(number: int) -> void:
	var body := AnimatableBody3D.new()
	body.name = "Wheels%d" % (number + 1)
	body.sync_to_physics = false
	add_child(body)
	Blocks.add_shape(body, "Solid", Vector3(0.8, 0.8, 1.6), Vector3(0, RAIL + 0.4, 0))
	var axle := pivot(Vector3(0, RAIL + RADIUS, 0), body)
	BarMesh.once("subway_wheel_pair", axle, _build_wheels.bind(axle))
	_pairs.append(body)
	_axles.append(axle)
	handle("Push the wheels", Vector3(0.94, 0.86, 1.44), Vector3(0, RAIL + 0.43, 0), _on_pushed.bind(number), body)
	for side: int in 2:
		handle("Strike the wheel", Vector3(0.66, 0.66, 0.16), Vector3(0, RAIL + RADIUS, 0.86 * (-1.0 if side == 0 else 1.0)), _on_struck.bind(number, side), body)


func _build_wheels(axle: Node3D) -> void:
	cylinder(0.062, 1.36, Vector3.ZERO, STEEL, axle).rotation.x = PI / 2.0
	cylinder(0.05, 1.78, Vector3.ZERO, STEEL, axle).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		# The outline runs from the inner face to the outer one: flange, tread, rim.
		var rim := lathe([Vector2(0.33, -0.055), Vector2(0.435, -0.055), Vector2(0.442, -0.04), Vector2(0.41, -0.022), Vector2(0.405, 0.055), Vector2(0.395, 0.062), Vector2(0.34, 0.062), Vector2(0.33, 0.05), Vector2(0.33, -0.055)], Vector3(0, 0, side * 0.72), STEEL, axle)
		rim.rotation.x = side * PI / 2.0
		var hub := lathe([Vector2(0, -0.075), Vector2(0.115, -0.075), Vector2(0.125, -0.06), Vector2(0.12, 0.06), Vector2(0.095, 0.085), Vector2(0.06, 0.09), Vector2(0, 0.09)], Vector3(0, 0, side * 0.72), CAST, axle)
		hub.rotation.x = side * PI / 2.0
		for i: int in 9:
			var turned := TAU * i / 9.0
			var way := Vector3(cos(turned), sin(turned), 0)
			var spoke := rounded(Vector3(0.25, 0.062, 0.05), 0.02, way * 0.222 + Vector3(0, 0, side * 0.72), CAST, axle)
			spoke.rotation.z = turned
