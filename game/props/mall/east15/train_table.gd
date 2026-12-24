extends Prop
## A railway with a throttle, one set of points and a whistle. Stop at the
## station whose lamp is lit, and do not hurry on the tight curve.
##
## The line runs right along the front, then either round the back through the
## hill or, by the points, tightly round and through the middle.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const TOP := 0.80 # Railhead.
const HALF := 1.0 # Half the length of a straight.
const OUTER := 0.62
const INNER := 0.31
const CARS := 4
const SPACING := 0.235
const NOTCHES := 6
const FASTEST := 1.05
## Name, on the inner line or either (-1), meters along, what gets on, where it stands.
const STATIONS: Array[Array] = [
	["Tumble Halt", -1, 1.0, "a wooden family of four", Vector3(0.0, 0, 0.42)],
	["Hill End", 0, 2.0 + PI * OUTER + 1.62, "somebody's sheep", Vector3(-0.66, 0, -0.43)],
	["Middling", 1, 2.0 + PI * INNER + 1.0, "a parcel marked Later", Vector3(0.0, 0, -0.19)],
]
const CLOSE := 0.1 # How near the mark counts as stopped at the station.

var notch := 0
var speed := 0.0
var inner := false # Where the points are set.
var delivered := 0
var wanted := 0

var _s := 1.0
var _on_inner := false # The line the front of the train is on.
var _before := false # The line it came from.
var _cars: Array[Node3D] = []
var _off := 0.0 # Seconds left lying beside the track.
var _waited := 0.0
var _lap := 0.0 # Meters still to run by itself.
var _station: PropStation
var _cab := false
var _rumble: AudioStreamPlayer3D
var _board: Label3D
var _lights: Array[MeshInstance3D] = []
var _blade: Node3D
var _lever: Node3D


func _ready() -> void:
	Kit.gather(self)
	remember()
	add_to_group(&"mall_toys_train")
	_build_country()
	_build_cars()
	_rumble = loop("loop_mall_toys_train", Vector3(0, 0.9, 0), -12.0)
	_board = words("", 0.05, Vector3(0, 0.60, 0.872), Color("ffd9a0"), "bold")
	_blade = pivot(Vector3(HALF + 0.05, TOP + 0.015, OUTER + 0.11))
	box(Vector3(0.012, 0.09, 0.012), Vector3(0, 0.045, 0), "#1d1f24 r0.4", _blade)
	box(Vector3(0.05, 0.035, 0.006), Vector3(0.0, 0.09, 0), "#f0b040 r0.4 g0.6", _blade)
	_lever = Kit.lever(self, Vector3(1.35, 0.68, 0.9), 0.17)
	_station = station("Run the railway", "", Vector3(3.3, 0.6, 0.3), Vector3(0, 0.85, 0.75), Vector3(0, 2.05, 1.45), Vector3(0, 0.7, 0.05))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_describe)
	_station.finished.connect(func() -> void: _cab = false)
	for i: int in 3:
		var glow := StandardMaterial3D.new()
		glow.emission_enabled = true
		var lamp_ball := ball(0.022, (STATIONS[i][4] as Vector3) + Vector3(0.2, TOP + 0.2, 0), "#ffffff")
		lamp_ball.mesh = lamp_ball.mesh.duplicate() as Mesh
		(lamp_ball.mesh as ArrayMesh).surface_set_material(0, glow)
		_lights.append(lamp_ball)
	_show_wanted()
	_place()


func capture() -> Variant:
	return {"delivered": delivered, "inner": inner}


func restore(state: Variant) -> void:
	delivered = int(state.delivered)
	inner = bool(state.inner)
	wanted = delivered % 3
	_show_wanted()


## Runs a lap by itself, with the whistle. Other toys ask for this.
func salute() -> void:
	sound("mall_toys_whistle", Vector3(0, 1, 0), -4.0)
	if not _station.in_use():
		_lap = _length(false) * 2.0
		notch = 3


static func _length(on_inner: bool) -> float:
	return 4.0 * HALF + TAU * (INNER if on_inner else OUTER)


## Where the track is, that many meters from the left end of the front straight.
static func track(s: float, on_inner: bool) -> Transform3D:
	var bend := INNER if on_inner else OUTER
	var middle := OUTER - bend
	var at := Vector3.ZERO
	var angle := 0.0 # 0 runs toward +X.
	if s < 2.0 * HALF:
		at = Vector3(-HALF + s, 0, OUTER)
	elif s < 2.0 * HALF + PI * bend:
		angle = (s - 2.0 * HALF) / bend
		at = Vector3(HALF + sin(angle) * bend, 0, middle + cos(angle) * bend)
	elif s < 4.0 * HALF + PI * bend:
		angle = PI
		at = Vector3(HALF - (s - 2.0 * HALF - PI * bend), 0, middle - bend)
	else:
		angle = PI + (s - 4.0 * HALF - PI * bend) / bend
		at = Vector3(-HALF + sin(angle) * bend, 0, middle + cos(angle) * bend)
	return Transform3D(Basis(Vector3.UP, angle), at + Vector3.UP * TOP)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		notch = clampi(notch + (1 if event.is_action_pressed(&"forward") else -1), 0, NOTCHES)
		_lap = 0.0
		sound("click", Vector3(0, 0.8, 0.8), -10.0, 0.8 + notch * 0.08)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		inner = not inner
		sound("switch", Vector3(HALF, 0.8, 0.6), -8.0, 1.2)
	elif event.is_action_pressed(&"fire"):
		sound("mall_toys_whistle", _cars[0].position, -4.0)
	elif Captions.picked(event) == 0:
		_cab = not _cab
	else:
		return
	_describe()


func _describe() -> void:
	_station.say_hint("[W] [S]  Throttle %d      [A] [D]  Points: %s      [Space]  Whistle      [1]  %s" % [
			notch, "middle" if inner else "hill", "From above" if _cab else "Ride in front"])


func _process(delta: float) -> void:
	if _off > 0.0:
		_off -= delta
		if _off <= 0.0:
			_s = 0.35
			speed = 0.0
			_place()
		return
	if notch == 0 and speed <= 0.0 and not _station.in_use():
		return
	var goal := notch * FASTEST / NOTCHES
	speed = move_toward(speed, goal, delta * (0.22 if goal > speed else 0.42))
	if speed > 0.0:
		_run(speed * delta)
	if _rumble.playing != (speed > 0.02):
		_rumble.playing = speed > 0.02
	_rumble.pitch_scale = clampf(speed * 1.7, 0.25, 2.0)
	if speed <= 0.0 and _off <= 0.0:
		_check_station(delta)
	if _station.in_use():
		if _cab:
			var ahead := _cars[0].transform * Transform3D(Basis.from_euler(Vector3(-0.12, -PI / 2.0, 0)), Vector3(-0.05, 0.165, 0))
			_station.aim(global_transform * ahead)
		else:
			_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(0, -1.35, -1.4)), Vector3(0, 2.05, 1.45)))


func _run(by: float) -> void:
	var points := 2.0 * HALF
	if _s < points and _s + by >= points:
		_before = _on_inner
		_on_inner = inner
	_s += by
	var bend := 2.0 * HALF + PI * (INNER if _on_inner else OUTER)
	var curving := _s > points + 0.15 and _s < bend
	if curving and speed > (0.62 if _on_inner else 0.98):
		_derail()
		return
	if _s >= _length(_on_inner):
		_s -= _length(_on_inner)
		_before = _on_inner
	if _lap > 0.0:
		_lap -= by
		if _lap < 0.6:
			notch = 1 if _lap > 0.0 else 0
	_place()


func _place() -> void:
	for i: int in _cars.size():
		var s := _s - i * SPACING
		var line := _on_inner
		if s < 0.0:
			line = _before
			s += _length(line)
		# Rest on two bogies, so long cars cut the corner as they should.
		_cars[i].transform = track(s, line)


func _derail() -> void:
	_off = 2.6
	_lap = 0.0
	notch = 0
	speed = 0.0
	_rumble.stop()
	sound("mall_toys_crash", _cars[0].position, -2.0)
	for i: int in _cars.size():
		var car := _cars[i]
		var tween := create_tween().set_parallel()
		tween.tween_property(car, "position", car.position + car.basis.z * (0.1 + 0.03 * i) + car.basis.x * (0.12 - 0.05 * i), 0.4).set_ease(Tween.EASE_OUT)
		tween.tween_property(car, "rotation:x", (1.35 if i % 2 else 1.6), 0.35)
	Captions.say(self, ["Too fast. The passengers are wooden and take it well.",
			"Off the rails. Somewhere, a very small inquiry opens.", "That curve is in the timetable under 'Slowly'."].pick_random())
	if _station.in_use():
		_describe()


func _check_station(delta: float) -> void:
	var goal := STATIONS[wanted]
	if absf(_s - 0.06 - float(goal[2])) > CLOSE or (goal[1] != -1 and bool(goal[1]) != _on_inner):
		_waited = 0.0
		return
	_waited += delta
	if _waited < 0.7:
		return
	_waited = 0.0
	delivered += 1
	sound("mall_toys_bell", goal[4] + Vector3.UP, -8.0)
	Captions.say(self, "%s. On gets %s." % [goal[0], goal[3]])
	wanted = delivered % 3
	_show_wanted()
	if delivered == 6 and _station.in_use():
		var player := _station.player
		_station.leave()
		Hands.of(player).take(_whistle())
		sound("mall_toys_prize", Vector3(0, 1, 0), -4.0)
		Captions.say(self, "Six stops, all on time. The railway would like you to have this.", 5.0)
		Facts.put("mall_toys.stationmaster")


func _show_wanted() -> void:
	_board.text = "NEXT STOP:  %s        STOPS MADE:  %d" % [String(STATIONS[wanted][0]).to_upper(), delivered]
	for i: int in 3:
		var paint := (_lights[i].mesh as ArrayMesh).surface_get_material(0) as StandardMaterial3D
		paint.albedo_color = Color("40e070") if i == wanted else Color("502020")
		paint.emission = paint.albedo_color
		paint.emission_energy_multiplier = 3.0 if i == wanted else 0.1


func _whistle() -> Held:
	var item := Held.new(&"tin_whistle", "Stationmaster's whistle", Vector3(0.05, 0.04, 0.1))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.7, 0)), Vector3(0.14, -0.16, -0.34))
	var kit := Kit.new()
	kit.rod(0.02, 0.022, Kit.turned(0, 0.02, 0.02, Vector3(0, 0, 90)), "#e8c060")
	kit.box(Vector3(0.02, 0.014, 0.06), Kit.at(0, 0.033, -0.02), "#e8c060")
	kit.tube([Vector3(0, 0.02, 0.04), Vector3(0.01, 0.0, 0.07), Vector3(0.04, -0.04, 0.08)], 0.003, Transform3D.IDENTITY, "#d8443c")
	part(kit.mesh(0.25, 0.6), Vector3.ZERO, item)
	item.verb = "Blow"
	item.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "mall_toys_whistle", Vector3(0, 0, -0.3), -10.0, 1.9)
		await player.get_tree().create_timer(1.3, false).timeout
		if is_instance_valid(player) and player.is_inside_tree():
			player.get_tree().call_group(&"mall_toys_train", &"salute")
	return item


func _build_cars() -> void:
	for i: int in CARS:
		var car := pivot(Vector3.ZERO)
		var kit := Kit.new()
		for x: float in [-0.065, 0.065] if i > 0 else [-0.07, 0.0, 0.07]:
			for z: float in [-0.028, 0.028]:
				kit.rod(0.02, 0.01, Kit.turned(x, 0.02, z, Vector3(90, 0, 0)), "#1d1f24")
		if i == 0:
			kit.box(Vector3(0.2, 0.014, 0.06), Kit.at(0, 0.036, 0), "#1d1f24")
			kit.rod(0.034, 0.13, Kit.turned(0.03, 0.078, 0, Vector3(0, 0, 90)), "#1f8a86")
			kit.rod(0.035, 0.012, Kit.turned(0.095, 0.078, 0, Vector3(0, 0, 90)), "#f0b040")
			kit.rod(0.011, 0.05, Kit.at(0.07, 0.125, 0), "#1d1f24", 0.017)
			kit.ball(Vector3(0.03, 0.03, 0.03), Kit.at(0.025, 0.113, 0), "#f0b040")
			kit.box(Vector3(0.07, 0.085, 0.074), Kit.at(-0.062, 0.083, 0), "#d8443c")
			kit.box(Vector3(0.085, 0.01, 0.086), Kit.at(-0.062, 0.13, 0), "#1d1f24")
			kit.box(Vector3(0.03, 0.03, 0.076), Kit.at(-0.062, 0.1, 0), "#f4e3cc")
			kit.prism([Vector2(0, 0), Vector2(0.03, 0), Vector2(0, 0.03)], 0.06, Kit.at(0.1, 0.012, 0), "#f0b040")
		else:
			var tint: String = ["#f0b040", "#d86c9c", "#3a5fb0"][i - 1]
			kit.box(Vector3(0.19, 0.012, 0.064), Kit.at(0, 0.036, 0), "#1d1f24")
			if i == 1: # Coal, or licorice.
				kit.box(Vector3(0.17, 0.045, 0.06), Kit.at(0, 0.062, 0), tint)
				for n: int in 7:
					kit.ball(Vector3(0.035, 0.028, 0.035), Kit.at(-0.065 + n * 0.022, 0.086, 0.012 * (n % 3 - 1)), "#2a2228", 8)
			else:
				kit.soft(Vector3(0.18, 0.07, 0.064), 0.008, Kit.at(0, 0.077, 0), tint)
				kit.box(Vector3(0.184, 0.01, 0.07), Kit.at(0, 0.115, 0), "#f4e3cc")
				for n: int in 5:
					kit.box(Vector3(0.02, 0.024, 0.066), Kit.at(-0.066 + n * 0.033, 0.086, 0), "#fff0c0")
		part(kit.mesh(0.35), Vector3.ZERO, car).visibility_range_end = 0.0
		_cars.append(car)


func _build_country() -> void:
	var land := Kit.new()
	var bits := Kit.new()
	var ground := TOP - 0.02
	# Rails and ties.
	for line: bool in [false, true]:
		var from := 0.0 if not line else 2.0 * HALF
		var to := _length(line)
		var left: Array[Vector3] = []
		var right: Array[Vector3] = []
		var s := from
		while s <= to + 0.001:
			var at := track(minf(s, to), line)
			left.append(at * Vector3(0, -0.008, -0.026))
			right.append(at * Vector3(0, -0.008, 0.026))
			s += 0.06
		for rail: Array[Vector3] in [left, right]:
			bits.tube(rail, 0.004, Transform3D.IDENTITY, "#a8acb8", 4)
		s = from
		while s < to:
			var tie := track(s, line)
			tie.origin.y = ground + 0.003
			bits.box(Vector3(0.016, 0.006, 0.09), tie, "#6a4a34")
			s += 0.05
	# The hill the back line runs under, with a black mouth at each end.
	var hill := Vector3(0.28, ground, -0.6)
	land.ball(Vector3(0.95, 0.62, 0.46), Transform3D(Basis.IDENTITY, hill), "#5f9a52", 22)
	land.ball(Vector3(0.6, 0.86, 0.34), Kit.at(0.36, ground, -0.64), "#79ad62", 18)
	land.ball(Vector3(0.24, 0.2, 0.15), Kit.at(0.36, ground + 0.36, -0.64), "#f4f0e8", 14)
	for side: float in [-1.0, 1.0]:
		var mouth := Kit.turned(hill.x + side * 0.43, ground, -OUTER, Vector3(0, 90, 0))
		bits.prism([Vector2(-0.085, 0), Vector2(0.085, 0), Vector2(0.085, 0.12), Vector2(0.05, 0.17), Vector2(-0.05, 0.17), Vector2(-0.085, 0.12)], 0.12, mouth, "#8a7468")
		bits.prism([Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0.06, 0.11), Vector2(0.035, 0.145), Vector2(-0.035, 0.145), Vector2(-0.06, 0.11)], 0.126, mouth, "#141216")
	# A pond, fields and a road.
	land.ball(Vector3(0.42, 0.012, 0.2), Kit.at(1.2, ground + 0.001, 0.32), "#58b0d0", 20)
	land.ball(Vector3(0.7, 0.01, 0.26), Kit.at(-0.75, ground, 0.16), "#d8c060", 18)
	for n: int in 7:
		land.box(Vector3(0.5, 0.012, 0.012), Kit.at(-0.75, ground + 0.006, 0.08 + n * 0.028), "#b89c40")
	# Platforms, and a small town along the middle.
	for stop: Array in STATIONS:
		var at: Vector3 = stop[4]
		bits.box(Vector3(0.44, 0.026, 0.12), Kit.at(at.x, ground + 0.013, at.z), "#e2bda4")
		bits.box(Vector3(0.2, 0.09, 0.06), Kit.at(at.x - 0.02, ground + 0.07, at.z), "#f4e3cc")
		bits.prism([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.09, 0.05), Vector2(-0.09, 0.05)], 0.11, Kit.at(at.x - 0.02, ground + 0.115, at.z), "#d8443c")
		bits.rod(0.004, 0.2, Kit.at(at.x + 0.2, ground + 0.11, at.z), "#1d1f24")
		bits.words(stop[0], "bold", 0.022, 0.002, Kit.at(at.x - 0.02, ground + 0.075, at.z + 0.032), "#4a2246")
	var dice := RandomNumberGenerator.new()
	dice.seed = 15
	for n: int in 9:
		var x := -0.98 + n * 0.23 + (0.12 if n > 3 else 0.0)
		var place := Kit.turned(x, ground, 0.13 if n % 2 else 0.2, Vector3(0, dice.randf_range(-14, 14), 0))
		if n < 3:
			place.origin.z = 0.31
		var tint: String = ["#d86c9c", "#f0b040", "#8fd0e0", "#eaa888"][n % 4]
		var high := dice.randf_range(0.07, 0.13)
		bits.box(Vector3(0.1, high, 0.09), place * Kit.at(0, high / 2.0, 0), tint)
		bits.prism([Vector2(-0.062, 0), Vector2(0.062, 0), Vector2(0, 0.055)], 0.1, place * Kit.at(0, high, 0), "#6a3a62")
		bits.box(Vector3(0.022, 0.024, 0.002), place * Kit.at(-0.02, high * 0.55, 0.046), "#fff0b0")
		bits.box(Vector3(0.022, 0.024, 0.002), place * Kit.at(0.02, high * 0.55, 0.046), "#fff0b0")
	for n: int in 46:
		var at := Vector2(dice.randf_range(-1.6, 1.6), dice.randf_range(-0.78, 0.78))
		if _near_track(at) or (absf(at.y - 0.18) < 0.16 and at.x < 1.0) or at.distance_to(Vector2(1.2, 0.32)) < 0.22 or absf(at.x + 0.66) < 0.24 and at.y < -0.3 or Vector2((at.x - 0.28) / 0.55, (at.y + 0.6) / 0.3).length() < 1.0:
			continue
		var tall := dice.randf_range(0.09, 0.17)
		bits.rod(0.007, 0.03, Kit.at(at.x, ground + 0.015, at.y), "#6a4a34", -1.0, 6)
		bits.rod(tall * 0.3, tall, Kit.at(at.x, ground + 0.02 + tall / 2.0, at.y), "#3a7a4a" if n % 3 else "#d88a50", 0.0, 8)
	part(land.mesh(0.95), Vector3.ZERO)
	part(bits.mesh(0.6), Vector3.ZERO)


static func _near_track(at: Vector2) -> bool:
	for line: bool in [false, true]:
		var s := 0.0
		while s < _length(line):
			var on := track(s, line).origin
			if Vector2(on.x, on.z).distance_to(at) < 0.12:
				return true
			s += 0.08
	return false
