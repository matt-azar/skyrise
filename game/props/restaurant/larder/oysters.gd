class_name RestLarderOysters
extends Prop
## Gaspard's bench, where oysters are opened by hand. The knife's point is walked round
## the shell to the hinge, pressed in, rocked until the shell gives, slid along to cut the
## muscle, and then the lid is lifted. Six make a course. Nothing can go wrong for good: a
## slip leaves some grit and a hurry spills some of the water.

enum Phase { WAITING, FIND, ROCK, CUT, LIFT, OPEN, LEMON, SAUCE, DONE }

const SIX := 6
const BOARD := Vector3(-0.02, 0.969, 0.09) ## The rim of the oyster on the board.
const PLATTER := Vector3(0.35, 0.945, 0.03)
const CRATE := Vector3(-0.42, 0.99, 0.04)
const DISH := Vector3(-0.2, 0.92, -0.17)
const NEAR := 0.15 ## Radians either side of the weak spot that will do.
const HINTS: Dictionary[int, String] = {
	Phase.WAITING: "Click for the next oyster.     [Q]  Step back",
	Phase.FIND: "Move the point along the hinge until it catches. Then hold the button.",
	Phase.ROCK: "It is in. Rock the knife from side to side.",
	Phase.CUT: "Slide the knife left, gently, to cut the muscle.",
	Phase.LIFT: "Lift the lid. Push away from you, slowly.",
	Phase.OPEN: "Click to set it on the ice.",
	Phase.LEMON: "Six. Click for the lemon.",
	Phase.SAUCE: "Click for the sauce.",
	Phase.DONE: "Click to take the plate.",
}

var phase := Phase.WAITING
var done: Array = [] ## Of [kind, how much was spilled, slips].
var opened := 0
var pearls := 0
var kind := 0

var _lemon := false
var _sauce := false
var _station: PropStation
var _push := Vector2.ZERO
var _gripped := false
var _point := Vector2(0.07, 0.02) ## The knife's point over the board, from the shell's middle.
var _around := 0.0
var _depth := 0.0
var _rock := 0.0
var _worn := 0.0
var _along := 0.0
var _lifted := 0.0
var _spilled := 0.0
var _slips := 0
var _slip_left := 0.0
var _caught := false
var _busy := false
var _shell: Node3D
var _lid: Node3D
var _meat: Node3D
var _liquor: MeshInstance3D
var _pearl: MeshInstance3D
var _knife: Node3D
var _platter: Node3D
var _pearls: Node3D
var _grit: CPUParticles3D
var _scrape: AudioStreamPlayer3D
var _tray: Dictionary = {}
var _lamp: OmniLight3D


func _ready() -> void:
	remember()
	_knife = pivot(Vector3.ZERO)
	_build_knife()
	_platter = pivot(PLATTER)
	_pearls = pivot(DISH)
	lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.044, 0.016), Vector2(0.042, 0.017), Vector2(0.024, 0.004), Vector2(0, 0.003)], Vector3.ZERO, "#1f6468 r0.2", _pearls)
	await FloorManager.breathe(self)
	_grit = CPUParticles3D.new()
	_grit.mesh = Blocks.box_mesh(Vector3(0.0022, 0.0014, 0.003), "#9a927e r0.9")
	_grit.amount = 14
	_grit.lifetime = 0.5
	_grit.one_shot = true
	_grit.explosiveness = 0.9
	_grit.emitting = false
	_grit.direction = Vector3(0.6, 1, 0.3)
	_grit.spread = 50.0
	_grit.initial_velocity_min = 0.25
	_grit.initial_velocity_max = 0.7
	_grit.gravity = Vector3(0, -5, 0)
	add_child(_grit)
	_scrape = loop("loop_restaurant_larder_scrape", BOARD, -20.0, 6.0)
	_lamp = lamp(Vector3(0.05, 1.75, 0.25), Color("fff0d8"), 0.9, 1.5)
	_lamp.hide()
	_station = station("Open oysters", HINTS[Phase.WAITING], Vector3(0.5, 0.2, 0.36), BOARD + Vector3(0, 0.03, 0), Vector3(0.0, 1.42, 0.5), Vector3(0.0, 0.93, 0.02))
	_station.field_of_view = 52.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	handle("Look at the pearls", Vector3(0.1, 0.05, 0.1), DISH + Vector3(0, 0.02, 0), func(_player: Player) -> void:
		sound("restaurant_larder_pearl", DISH, -14.0)
		Captions.say(self, "An empty dish for pearls. There is always one in the end." if pearls == 0 else "One pearl. Gaspard's list says two." if pearls == 1 else "%d pearls. Gaspard's list says %d." % [pearls, pearls + 1]))
	_rest_knife()
	_show_platter()
	_show_pearls()
	set_process(false)
	Blocks.light_from_probes(self)


## The point is at the origin and the handle runs out along +X.
func _build_knife() -> void:
	var blade := prism_blade()
	part(blade, Vector3.ZERO, _knife)
	for one: Array in [[[Vector2(0, 0), Vector2(0.009, 0), Vector2(0.015, 0.002), Vector2(0.015, 0.005), Vector2(0, 0.006)], 0.058, "#b08a45 r0.34 m0.85"], [[Vector2(0, 0), Vector2(0.007, 0), Vector2(0.011, 0.02), Vector2(0.0125, 0.05), Vector2(0.009, 0.075), Vector2(0.0115, 0.088), Vector2(0, 0.094)], 0.064, "rest_wood_loose"]]:
		var outline: Array[Vector2] = []
		outline.assign(one[0])
		lathe(outline, Vector3(one[1], 0, 0), one[2], _knife).rotation.z = -PI / 2.0


static func prism_blade() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0.005), Vector2(0.03, 0.0068), Vector2(0.06, 0.0055), Vector2(0.06, -0.0055), Vector2(0.03, -0.0068), Vector2(0.008, -0.005)])
	var mold := RestLarderMold.new()
	mold.add(Shapes.prism(outline, 0.0016, null), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), Color("b9bdbe"))
	return mold.mesh(RestLarderMold.paint(0.25, 0.85))


# --- Input


func _start() -> void:
	set_process(true)
	_lamp.show()
	_armed_off()
	_say_hint()


func _stop() -> void:
	set_process(false)
	_armed_off()
	_lamp.hide()
	_scrape.stop()


func _armed_off() -> void:
	_gripped = false
	_push = Vector2.ZERO


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_push += (event as InputEventMouseMotion).relative * 0.0016
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			press()
		else:
			_gripped = false
	elif event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		press()
	elif event.is_action_released(&"fire"):
		_gripped = false


## The hand moved this far: 1 is about the width of the board.
func push(way: Vector2) -> void:
	_push += way


## The button went down. What it does depends on how far the oyster is.
func press() -> void:
	if _busy:
		return
	match phase:
		Phase.WAITING:
			_take_next()
		Phase.FIND:
			_gripped = true
		Phase.OPEN:
			_set_down()
		Phase.LEMON:
			_lemon = true
			sound("restaurant_larder_squeeze", PLATTER, -10.0)
			_go(Phase.SAUCE)
			_show_platter()
		Phase.SAUCE:
			_sauce = true
			sound("hotel_china", PLATTER, -14.0)
			_go(Phase.DONE)
			_show_platter()
		Phase.DONE:
			_take_plate()


func release() -> void:
	_gripped = false


func _go(to: Phase) -> void:
	phase = to
	_say_hint()


func _say_hint() -> void:
	if _station != null and _station.in_use():
		_station.say_hint(HINTS[phase])


# --- One oyster


func _take_next() -> void:
	opened += 1
	kind = opened
	_depth = 0.0
	_rock = 0.0
	_worn = 0.0
	_along = 0.0
	_lifted = 0.0
	_spilled = 0.0
	_slips = 0
	_caught = false
	_build_shell()
	_busy = true
	_shell.position = CRATE
	sound("restaurant_larder_shell", CRATE, -8.0, randf_range(0.9, 1.1))
	var tween := create_tween()
	tween.tween_property(_shell, "position", BOARD + Vector3(0, 0.09, 0), 0.25).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_shell, "position", BOARD, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		sound("restaurant_larder_shell", BOARD, -12.0, 0.8)
		_busy = false
		_point = Vector2(0.075, 0.03)
		_go(Phase.FIND))


func _build_shell() -> void:
	if _shell != null:
		_shell.queue_free()
	_shell = pivot(BOARD)
	var cup := RestLarderMold.new()
	RestLarderOyster.cup(cup, kind, Transform3D.IDENTITY)
	part(cup.mesh(RestLarderMold.paint(0.45)), Vector3.ZERO, _shell)
	_meat = pivot(Vector3.ZERO, _shell)
	var meat := RestLarderMold.new()
	RestLarderOyster.meat(meat, kind, Transform3D.IDENTITY)
	part(meat.mesh(RestLarderMold.paint(0.1)), Vector3.ZERO, _meat)
	var water := RestLarderMold.new()
	var shape := kind
	water.grid(2, 27, Transform3D.IDENTITY, func(i: int, j: int) -> Vector3:
			var edge := RestLarderOyster.rim(shape, TAU * j / 26.0) * (0.88 if i == 0 else 0.0)
			return Vector3(edge.x, 0, edge.y), func(_i: int, _j: int) -> Color: return Color.WHITE)
	_liquor = part(water.mesh(Blocks.material("#c4cfc6 r0.02 a0.24")), Vector3(0, -0.0035, 0), _shell)
	_pearl = ball(0.0038, Vector3(-0.004, -0.0005, 0.011), "#f3ece2 r0.12 m0.15", _shell)
	_pearl.visible = RestLarderOyster.has_pearl(kind)
	_lid = pivot(Vector3(0.05, 0, 0), _shell) # Turns at the hinge.
	var lid := RestLarderMold.new()
	RestLarderOyster.lid(lid, kind, Transform3D(Basis.IDENTITY, Vector3(-0.05, 0, 0)))
	part(lid.mesh(RestLarderMold.paint(0.45)), Vector3.ZERO, _lid)
	Blocks.light_from_probes(_shell)


func _process(delta: float) -> void:
	var moved := _push
	_push = Vector2.ZERO
	if _station.in_use():
		moved += _station.stick() * delta * 0.9
	_slip_left = maxf(_slip_left - delta, 0.0)
	var speed := moved.length() / maxf(delta, 0.001)
	var dragging := phase in [Phase.FIND, Phase.CUT] and speed > 0.05 and not _busy
	if dragging and not _scrape.playing:
		_scrape.play()
	elif not dragging and _scrape.playing:
		_scrape.stop()
	if _busy:
		return
	match phase:
		Phase.FIND:
			_find(moved, delta)
		Phase.ROCK:
			_rocking(moved)
		Phase.CUT:
			_cut(moved, delta)
		Phase.LIFT:
			_lift(moved, delta)
	_pose_knife(delta)


## How far the point is from the weak spot, in radians.
func _miss() -> float:
	return absf(angle_difference(_around, RestLarderOyster.weak(kind)))


func _find(moved: Vector2, delta: float) -> void:
	if not _gripped or _depth <= 0.0:
		_point = (_point + moved * 0.14).limit_length(0.11)
	if _point.length() > 0.004:
		_around = _point.angle()
	var near := _miss() < NEAR
	if near and not _caught: # The point drops into the hinge a little: you hear it.
		sound("restaurant_larder_catch", BOARD, -9.0, 1.0)
	_caught = near
	_scrape.pitch_scale = 0.85 + 0.5 * clampf(1.0 - _miss() / 0.9, 0.0, 1.0)
	if not _gripped or _slip_left > 0.0:
		_depth = move_toward(_depth, 0.0, delta * 2.0)
		return
	if near:
		_depth += delta * 1.5 / RestLarderOyster.grip(kind)
		if _depth >= 1.0:
			_gripped = false
			sound("restaurant_larder_creak", BOARD, -10.0, 0.8)
			_go(Phase.ROCK)
	else:
		_depth += delta * 3.0
		if _depth > 0.5: # It skids off the shell.
			_depth = 0.0
			_slips += 1
			_slip_left = 0.35
			_gripped = false
			sound("restaurant_larder_slip", BOARD, -8.0, randf_range(0.9, 1.1))
			_chip()
			if _slips == 1:
				Captions.say(self, "It slides off. The shell only gives where the two halves meet, and only in one place.")


func _rocking(moved: Vector2) -> void:
	var before := _rock
	_rock = clampf(_rock + moved.x * 3.4, -1.0, 1.0)
	var step := absf(_rock - before)
	var creaks := floori(_worn * 5.0)
	_worn += step * 0.21 / RestLarderOyster.grip(kind)
	if floori(_worn * 5.0) > creaks:
		sound("restaurant_larder_creak", BOARD, -8.0, 0.9 + _worn * 0.4)
		_chip()
	_lid.rotation.z = -0.05 * clampf(_worn, 0.0, 1.0) * (0.6 + 0.4 * absf(_rock))
	if _worn >= 1.0:
		sound("restaurant_larder_pop", BOARD, -4.0, randf_range(0.94, 1.08))
		_lid.rotation.z = -0.1
		_go(Phase.CUT)


func _cut(moved: Vector2, delta: float) -> void:
	var on := maxf(-moved.x, 0.0) * 2.6
	if _along > 0.42 and _along < 0.68: # The muscle.
		on *= 0.4
	var before := _along
	_along = minf(_along + on, 1.0)
	_hurry((_along - before) / maxf(delta, 0.001), 2.6, delta)
	if before < 0.68 and _along >= 0.68:
		sound("restaurant_larder_cut", BOARD, -7.0)
	if _along >= 1.0:
		_go(Phase.LIFT)


func _lift(moved: Vector2, delta: float) -> void:
	var up := maxf(-moved.y, 0.0) * 2.4
	_lifted = minf(_lifted + up, 1.0)
	_hurry(up / maxf(delta, 0.001), 3.2, delta)
	_lid.rotation.z = -lerpf(0.1, 1.5, _lifted)
	if _lifted < 1.0:
		return
	_busy = true
	sound("restaurant_larder_shell", BOARD, -9.0, 1.2)
	var tween := create_tween()
	tween.tween_property(_lid, "position", Vector3(-0.17, 0.12, 0.05), 0.22)
	tween.parallel().tween_property(_lid, "rotation:z", -3.4, 0.4)
	tween.tween_property(_lid, "position", Vector3(-0.28, 0.03, 0.02), 0.2)
	tween.tween_callback(func() -> void:
		_lid.hide()
		_busy = false
		if _pearl.visible:
			sound("restaurant_larder_pearl", BOARD, -6.0)
			Captions.say(self, "A pearl. It goes in the dish. House rule.")
		elif _spilled > 0.6:
			Captions.say(self, "Most of the water is on the board. Slower with the next one.")
		elif _spilled + _slips * 0.2 < 0.05:
			Captions.say(self, ["Clean as a whistle.", "Not a drop lost.", "It never knew."][kind % 3])
		_go(Phase.OPEN))


## Moving faster than this spills the oyster's water.
func _hurry(speed: float, limit: float, delta: float) -> void:
	if speed <= limit:
		return
	var before := _spilled
	_spilled = minf(_spilled + minf(speed - limit, 6.0) * delta * 0.5, 1.0)
	_liquor.position.y = -0.0035 - 0.007 * _spilled
	if floori(before * 4.0) != floori(_spilled * 4.0):
		sound("restaurant_larder_drip", BOARD, -8.0)


func _set_down() -> void:
	_busy = true
	if _pearl.visible:
		pearls += 1
		_pearl.hide()
		_show_pearls()
		sound("restaurant_larder_pearl", DISH, -8.0)
	var food := preload("res://game/props/restaurant/larder/dish_oysters.gd")
	var place: Transform3D = _platter.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)) * food.spot(done.size())
	var from := _shell.transform
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_shell.transform = from.interpolate_with(place, t).translated(Vector3.UP * sin(t * PI) * 0.09), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		done.append([kind, snappedf(_spilled, 0.01), _slips])
		_shell.queue_free()
		_shell = null
		sound("restaurant_larder_ice", PLATTER, -10.0)
		_show_platter()
		_busy = false
		_go(Phase.LEMON if done.size() >= SIX else Phase.WAITING))


func quality() -> float:
	var lost := 0.0
	for one: Array in done:
		lost += minf(float(one[1]) * 0.7 + float(one[2]) * 0.09, 1.0)
	return clampf(1.0 - lost / maxf(done.size(), 1.0), 0.1, 1.0)


func _take_plate() -> void:
	var player := _station.player
	var plate := RestDish.held("oysters", quality(), {"oysters": done.duplicate(true), "lemon": true, "sauce": true})
	done.clear()
	_lemon = false
	_sauce = false
	phase = Phase.WAITING
	_show_platter()
	sound("hotel_china", PLATTER, -8.0)
	_station.leave()
	if player != null:
		Hands.of(player).take(plate)


# --- What it looks like


func _pose_knife(delta: float) -> void:
	var edge := RestLarderOyster.rim(kind, _around)
	var out := Vector3(cos(_around), 0, sin(_around))
	var rim := Vector3(edge.x, 0.001, edge.y)
	var wanted := _knife.transform
	match phase:
		Phase.FIND, Phase.ROCK, Phase.CUT:
			var reach := _depth * 0.014
			if phase == Phase.FIND:
				if _miss() < NEAR:
					reach += 0.003 + 0.0006 * sin(Time.get_ticks_msec() * 0.03)
				if _slip_left > 0.0:
					rim += Vector3(0, 0.01, 0.012) * (_slip_left / 0.35)
			elif phase == Phase.CUT:
				reach = 0.014 + _along * 0.062
			else:
				reach = 0.016
			var facing := Basis(Vector3.UP, -_around)
			var tilt := Basis(Vector3.BACK, 0.24 if phase != Phase.CUT else 0.05)
			var roll := Basis(Vector3.RIGHT, _rock * 0.75 if phase == Phase.ROCK else 0.0)
			wanted = Transform3D(facing * tilt * roll, BOARD + rim - out * reach)
			if phase == Phase.CUT: # It sweeps across the shell as it goes in.
				wanted = wanted.rotated_local(Vector3.UP, sin(_along * PI) * 0.35)
		_:
			wanted = _knife_home()
	_knife.transform = _knife.transform.interpolate_with(wanted, 1.0 - exp(-22.0 * delta))


func _knife_home() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.07, 0.957, 0.235))


func _rest_knife() -> void:
	_knife.transform = _knife_home()


func _chip() -> void:
	_grit.position = BOARD + Vector3(cos(_around), 0, sin(_around)) * 0.05
	_grit.restart()


func _show_platter() -> void:
	_tray = {"course": "oysters", "quality": 1.0, "left": 1.0, "oysters": done, "lemon": _lemon, "sauce": _sauce}
	for old: Node in _platter.get_children():
		old.queue_free()
	RestDish.draw(_platter, _tray)


func _show_pearls() -> void:
	for old: Node in _pearls.get_children():
		if old.has_meta(&"pearl"):
			old.queue_free()
	for i: int in mini(pearls, 40):
		var a := i * 2.4
		var r := 0.0055 * sqrt(float(i))
		var made := ball(0.0038, Vector3(cos(a) * r, 0.0085 + r * 0.22, sin(a) * r), "#f3ece2 r0.12 m0.15", _pearls)
		made.set_meta(&"pearl", true)


func capture() -> Dictionary:
	return {"done": done.duplicate(true), "opened": opened, "pearls": pearls, "lemon": _lemon, "sauce": _sauce}


func restore(state: Dictionary) -> void:
	done = (state.get("done", []) as Array).duplicate(true)
	opened = int(state.get("opened", 0))
	pearls = int(state.get("pearls", 0))
	_lemon = bool(state.get("lemon", false))
	_sauce = bool(state.get("sauce", false))
	if _shell != null: # One that was half open is back in the crate.
		_shell.queue_free()
		_shell = null
	_busy = false
	phase = Phase.WAITING if done.size() < SIX else Phase.LEMON if not _lemon else Phase.SAUCE if not _sauce else Phase.DONE
	_rest_knife()
	_show_platter()
	_show_pearls()
