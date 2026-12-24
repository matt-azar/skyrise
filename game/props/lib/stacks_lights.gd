class_name LibStacksLights
extends Prop
## The bulbs over every aisle of one storey, and the clockwork timers that burn
## them. Wind one and its aisle lights up. When it has run down the bulbs go out
## one at a time, always one the player isn't looking at or the farthest away.
##
## The bulbs are paint. Two real lamps go to whichever lit aisle the player is in.

const BURNS := 45.0
const PAUSE := 1.7 ## Seconds between one bulb and the next going out, at least.
const HANG := 2.95
const FAR := 3.6 ## A bulb this far off may go out while it is watched.
const TIMER := Vector3(0.0, 1.17, -0.66) ## From the aisle's middle, on the end of the row north of it.

## Each is [x and z of the middle, bays, which end the timer is on: 1 east, -1 west].
@export var aisles: Array = []
@export var ceiling := 4.08

var _runs: Array[Dictionary] = [] # {"at", "bulbs": [index], "left": seconds, "timer": Interactable}
var _bulbs: MultiMesh
var _knobs: MultiMesh
var _places: Array[Vector3] = []
var _lit: PackedFloat32Array = []
var _lamps: Array[OmniLight3D] = []
var _tick: AudioStreamPlayer3D
var _ticking := -1


func _ready() -> void:
	var timers: Array[Transform3D] = []
	for aisle: Array in aisles:
		var middle := Vector3(aisle[0], 0, aisle[1])
		var bays := int(aisle[2])
		var end := float(aisle[3])
		var run := {"at": middle, "wide": bays * LibCase.BAY, "left": 0.0, "next": 0.0, "bulbs": []}
		for i: int in bays:
			(run.bulbs as Array).append(_places.size())
			_places.append(middle + Vector3((i - (bays - 1) / 2.0) * LibCase.BAY, HANG, 0))
		var at := middle + Vector3(end * (bays * LibCase.BAY / 2.0 + 0.035), 0, 0) + TIMER
		timers.append(Transform3D(Basis(Vector3.UP, end * PI / 2.0), at))
		run["timer_at"] = at
		run["facing"] = Basis(Vector3.UP, end * PI / 2.0)
		run["timer"] = handle("Wind the lights", Vector3(0.16, 0.2, 0.16), at + Vector3(end * 0.02, 0, 0), _wind.bind(_runs.size()))
		_runs.append(run)
	_lit.resize(_places.size())
	var cords: Array[Transform3D] = []
	for at: Vector3 in _places:
		cords.append(Transform3D(Basis.IDENTITY, at))
	_many(_fitting(), cords, 16.0)
	_bulbs = _many(_glass(), cords, 0.0, true).multimesh
	_many(_timer(), timers, 12.0)
	_knobs = _many(_knob(), timers, 12.0).multimesh
	for i: int in _places.size():
		_bulbs.set_instance_color(i, Color.BLACK)
	for i: int in 2:
		var light := lamp(Vector3(0, -20, 0), Color("ffcf94"), 0.0, 5.0)
		light.visible = false
		_lamps.append(light)
	_tick = loop("loop_lib_stacks_tick", Vector3.ZERO, -13.0, 9.0)
	set_process(false)


func _many(mesh: Mesh, places: Array[Transform3D], reach: float, colored := false) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = colored
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.0:
		node.visibility_range_end = reach + 8.0
	add_child(node)
	return node


func _fitting() -> Mesh:
	var up := ceiling - HANG
	return Ironwork.join([
		[Ironwork.rod(Vector3(0, 0.1, 0), Vector3(0, up, 0), 0.004, "#1b1a19 r0.6", 4), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.018, 0), Vector2(0.021, 0.01), Vector2(0.021, 0.05), Vector2(0.012, 0.07), Vector2(0.006, 0.1), Vector2(0, 0.1)], "lib_brass_loose", 8), Vector3(0, 0.045, 0)],
	])


func _glass() -> Mesh:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/lib/stacks_bulb.gdshader") as Shader
	return Shapes.lathe(PackedVector2Array([Vector2(0, -0.045), Vector2(0.02, -0.04), Vector2(0.036, -0.018), Vector2(0.038, 0.002), Vector2(0.028, 0.028), Vector2(0.016, 0.05)]), look, 12)


func _timer() -> Mesh:
	var brass := "lib_brass_loose"
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	return Ironwork.join([
		[Ironwork.box(Vector3(0.1, 0.16, 0.012), 0.004, "lib_iron_loose"), Vector3(0, 0, 0.004)],
		[Ironwork.spun([Vector2(0.046, 0), Vector2(0.046, 0.03), Vector2(0.04, 0.037), Vector2(0, 0.037)], brass, 20), Transform3D(flat, Vector3(0, 0.01, 0.006))],
		[Ironwork.spun([Vector2(0.035, 0), Vector2(0.035, 0.002), Vector2(0, 0.002)], "#e4d9bd r0.6", 20), Transform3D(flat, Vector3(0, 0.01, 0.0415))],
		[Ironwork.rod(Vector3(0, 0.08, 0.004), Vector3(0, 0.5, 0.004), 0.006, brass, 6), Vector3.ZERO],
	])


func _knob() -> Mesh:
	return Ironwork.join([
		[Ironwork.box(Vector3(0.011, 0.056, 0.012), 0.004, "lib_brass_loose"), Vector3(0, 0.01, 0.052)],
		[Ironwork.box(Vector3(0.004, 0.012, 0.003), 0.0, "#7a2a22 r0.4"), Vector3(0, 0.03, 0.059)],
	])


## True while any bulb in an aisle burns.
func is_lit(aisle: int) -> bool:
	return burning(aisle) > 0


func burning(aisle: int) -> int:
	return (_runs[aisle].bulbs as Array).filter(func(i: int) -> bool: return _lit[i] > 0.5).size()


func timer_of(aisle: int) -> Interactable:
	return _runs[aisle].timer


## The aisle a point is in or beside, or -1.
func aisle_at(at: Vector3) -> int:
	var here := to_local(at)
	for i: int in _runs.size():
		var middle: Vector3 = _runs[i].at
		if absf(here.z - middle.z) < 0.8 and absf(here.x - middle.x) < float(_runs[i].wide) / 2.0 + 0.8 and here.y > -1.0 and here.y < ceiling:
			return i
	return -1


func _wind(_player: Player, which: int) -> void:
	var run := _runs[which]
	sound("lib_stacks_wind", run.timer_at, -8.0, randf_range(0.95, 1.05))
	run.left = BURNS
	run.next = 0.0
	set_process(true)
	var late := 0.15
	var order: Array = (run.bulbs as Array).duplicate()
	order.sort_custom(func(a: int, b: int) -> bool: return _places[a].distance_to(run.timer_at) < _places[b].distance_to(run.timer_at))
	for i: int in order:
		if _lit[i] > 0.5:
			continue
		get_tree().create_timer(late, false).timeout.connect(_set_bulb.bind(i, true))
		late += 0.28


func _set_bulb(i: int, on: bool) -> void:
	if not is_inside_tree() or (_lit[i] > 0.5) == on:
		return
	_lit[i] = 1.0 if on else 0.0
	_bulbs.set_instance_color(i, Color(_lit[i], 0, 0))
	sound("lib_stacks_bulb_on" if on else "lib_stacks_bulb_off", _places[i], -14.0, randf_range(0.94, 1.08))


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var here := to_local(player.global_position)
	var busy := false
	var loudest := -1
	var nearest := -1
	for i: int in _runs.size():
		var run := _runs[i]
		if run.left > 0.0:
			busy = true
			run.left = maxf(float(run.left) - delta, 0.0)
			if loudest < 0 or here.distance_to(run.timer_at) < here.distance_to(_runs[loudest].timer_at):
				loudest = i
			if run.left == 0.0:
				sound("lib_stacks_ding", run.timer_at, -12.0)
			_knobs.set_instance_transform(i, Transform3D((run.facing as Basis) * Basis(Vector3.BACK, -TAU * 0.8 * float(run.left) / BURNS), (run.timer_at as Vector3) + (run.facing as Basis) * (Vector3(0, 0.01, 0) - Basis(Vector3.BACK, -TAU * 0.8 * float(run.left) / BURNS) * Vector3(0, 0.01, 0))))
		elif is_lit(i):
			busy = true
			run.next = float(run.next) - delta
			if run.next <= 0.0 and _put_one_out(run, player):
				run.next = PAUSE + randf() * 1.6
		if is_lit(i) and (nearest < 0 or _off(run, here) < _off(_runs[nearest], here)):
			nearest = i
	if loudest != _ticking:
		_ticking = loudest
		if loudest < 0:
			_tick.stop()
		else:
			_tick.position = _runs[loudest].timer_at
			_tick.play()
	_place_lamps(nearest, delta)
	if not busy and _lamps[0].light_energy < 0.01 and _lamps[1].light_energy < 0.01:
		set_process(false)


func _off(run: Dictionary, here: Vector3) -> float:
	return absf(here.z - (run.at as Vector3).z) * 2.0 + absf(here.x - (run.at as Vector3).x) + absf(here.y)


## Puts out the farthest bulb that nobody would see go. False if there is none yet.
func _put_one_out(run: Dictionary, player: Player) -> bool:
	var library := Lanthorn.of(self)
	var found := -1
	var most := 0.0
	for i: int in run.bulbs as Array:
		if _lit[i] < 0.5:
			continue
		var at := to_global(_places[i])
		var away := at.distance_to(player.global_position + Vector3.UP * 1.6)
		var unseen := library == null or not library.is_watched(at)
		if (unseen or away > FAR) and away > most:
			found = i
			most = away
	if found < 0:
		return false
	_set_bulb(found, false)
	return true


## One lamp for each half of the aisle, as bright as the bulbs there.
func _place_lamps(which: int, delta: float) -> void:
	for half: int in 2:
		var light := _lamps[half]
		var goal := 0.0
		if which >= 0:
			var run := _runs[which]
			var at: Vector3 = (run.at as Vector3) + Vector3((half - 0.5) * float(run.wide) * 0.55, HANG - 0.25, 0)
			if not at.is_equal_approx(light.position):
				light.position = at
				light.light_energy = 0.0
			for i: int in run.bulbs as Array:
				goal += _lit[i] * clampf(1.3 - absf(_places[i].x - at.x) / 1.4, 0.0, 1.0)
			goal = minf(goal, 1.3) * 1.15
		light.light_energy = move_toward(light.light_energy, goal, delta * 5.0)
		light.visible = light.light_energy > 0.01
