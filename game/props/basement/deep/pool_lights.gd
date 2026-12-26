class_name DeepPoolLights
extends Prop
## Floating lights for the lost pool. Each is set on the water from the bank and goes
## where the ripples send it: from a skipped stone, a wader or the boat. Where one
## touches a lamp stone, its flame climbs the wick and lights the bowl on top.
##
## Places are Vector2(x, z) on the plan, so the prop stands at its origin.

const ID := &"deep_light"
const COUNT := 6
const RADIUS := 0.13
const STONE := 0.2 ## Half as wide as a lamp stone.
const TOP := 0.34 ## How high they stand.
const WAVE := 0.85 ## Meters a second, as in water.gdshader.
const REACH := 2.3

@export var pool := [-40.0, 19.0, -24.0, 29.0]
## The lamp stones.
@export var stones: Array = []
## Stands in the water as x, z, x, z: the ramp out of it.
@export var ramp := [-29.3, 27.1, -26.7, 29.0]
## Where the box of lights stands, and which way it faces.
@export var box_at := [-29.6, 32.45]

var lit: Array[bool] = []

var _waters: DeepWaters
var _afloat: Array[Afloat] = []
var _waves: Array[Wave] = []
var _fires: Array[Node3D] = []
var _outs: Array[Interactable] = []
var _kept: Array[Node3D] = []
var _glow: OmniLight3D # Over the box.
var _rect: Rect2
var _tick := 0


func _ready() -> void:
	_waters = DeepWaters.of(self)
	_rect = Rect2(pool[0], pool[1], float(pool[2]) - float(pool[0]), float(pool[3]) - float(pool[1]))
	for i: int in stones.size():
		lit.append(false)
		_build_stone(i)
	_build_box()
	_waters.rippled.connect(_on_ripple)
	_waters.fell_in.connect(_on_fell_in)
	Blocks.light_from_probes(self)
	remember()
	_show()


# Building ------------------------------------------------------------------------------------


## A cork float with a cup of oil and a wick.
static func look(parent: Node3D, burning := true) -> void:
	var made: Array = [
		[[Vector2(0.0, 0.0), Vector2(0.105, 0.0), Vector2(RADIUS, 0.012), Vector2(RADIUS, 0.03), Vector2(0.118, 0.04), Vector2(0.05, 0.04)], "#8a6844 r0.95"],
		[[Vector2(0.045, 0.036), Vector2(0.052, 0.04), Vector2(0.056, 0.082), Vector2(0.05, 0.082), Vector2(0.045, 0.06), Vector2(0.0, 0.06)], "#8a7547 r0.36 m0.75"],
		[[Vector2(0.0, 0.058), Vector2(0.006, 0.058), Vector2(0.005, 0.085), Vector2(0.0, 0.087)], "#2b2420 r1"]]
	if burning:
		made.append([[Vector2(0.0, 0.078), Vector2(0.013, 0.094), Vector2(0.01, 0.118), Vector2(0.0, 0.155)], "#ffb75c r1 g5"])
	for piece: Array in made:
		var node := MeshInstance3D.new()
		node.mesh = Shapes.lathe(PackedVector2Array(piece[0] as Array), Blocks.material(piece[1]), 16)
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)


static func glow(parent: Node3D, reach := 3.2, strength := 0.75) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position.y = 0.24
	light.light_color = DeepWaters.FLAME
	light.light_energy = strength
	light.omni_range = reach
	light.light_specular = 0.2
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22.0
	light.distance_fade_length = 6.0
	parent.add_child(light)
	return light


func _build_stone(i: int) -> void:
	var spot := Vector3(stones[i][0], 0, stones[i][1])
	var foot := pivot(spot)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.95), Vector2(0.34, -0.95), Vector2(0.34, -0.8), Vector2(0.24, -0.72), Vector2(STONE - 0.02, -0.6), Vector2(STONE - 0.03, 0.2), Vector2(STONE, 0.24), Vector2(STONE, TOP), Vector2(0.0, TOP)]), Blocks.material("deep_ashlar"), 8), Vector3.ZERO, foot).rotation.y = PI / 8.0
	lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.06, 0.03), Vector2(0.15, 0.09), Vector2(0.175, 0.14), Vector2(0.16, 0.14), Vector2(0.1, 0.095), Vector2(0.0, 0.085)], Vector3(0, TOP, 0), "greenhouse_copper", foot)
	# Wicks hang from the bowl to the water, one on each side.
	for turn: int in 4:
		var way := Vector3(1, 0, 0).rotated(Vector3.UP, turn * PI / 2.0 + PI / 4.0)
		tube([way * 0.1 + Vector3.UP * (TOP + 0.12), way * 0.18 + Vector3.UP * (TOP + 0.145), way * 0.225 + Vector3.UP * (TOP + 0.05), way * 0.215 + Vector3.UP * 0.1, way * 0.205 + Vector3.UP * -0.3], 0.011, "#6d5a40 r1", foot)
	Blocks.add_shape(self, "Stone%d" % i, Vector3(STONE * 1.7, 1.3, STONE * 1.7), spot + Vector3(0, -0.3, 0))
	var fire := pivot(Vector3(0, TOP + 0.1, 0), foot)
	for turn: int in 5:
		var out := Vector3(1, 0, 0).rotated(Vector3.UP, turn * TAU / 5.0) * (0.075 if turn else 0.0)
		var tall := 1.35 if turn == 0 else 0.8 + 0.1 * (turn % 3)
		part(Shapes.sphere(Vector3(0.075, 0.17 * tall, 0.075), Blocks.material("#ffad52 r1 g4"), 10), out + Vector3.UP * 0.055 * tall, fire).visibility_range_end = 0.0
	var light := glow(fire, 7.5, 1.9)
	light.position.y = 0.4
	_fires.append(fire)
	var out_handle := handle("Put out the lamp", Vector3(0.44, 0.5, 0.44), spot + Vector3(0, TOP + 0.12, 0), func(_player: Player) -> void:
		sound("deep_puff", spot + Vector3.UP * TOP, -8.0)
		lit[i] = false
		_show())
	out_handle.name = "Lamp%d" % i
	_outs.append(out_handle)


func _build_box() -> void:
	var at := pivot(Vector3(box_at[0], 0, box_at[1]))
	at.name = "Box"
	at.rotation.y = PI
	# A bench with a tray of sand, where they burn until they are wanted.
	box(Vector3(1.3, 0.05, 0.5), Vector3(0, 0.6, 0), "deep_wood_own", at)
	for x: float in [-0.56, 0.56]:
		box(Vector3(0.07, 0.575, 0.42), Vector3(x, 0.2875, 0), "deep_wood_own", at)
	box(Vector3(1.05, 0.07, 0.04), Vector3(0, 0.3, 0), "deep_wood_own", at)
	for z: float in [-0.235, 0.235]:
		box(Vector3(1.3, 0.1, 0.03), Vector3(0, 0.66, z), "deep_wood_own", at)
	for x: float in [-0.635, 0.635]:
		box(Vector3(0.03, 0.1, 0.44), Vector3(x, 0.66, 0), "deep_wood_own", at)
	box(Vector3(1.24, 0.02, 0.44), Vector3(0, 0.632, 0), "#7d6f55 r1", at)
	for i: int in COUNT:
		var one := pivot(Vector3(-0.4 + 0.4 * (i % 3), 0.643, -0.105 + 0.21 * (i / 3)), at)
		look(one)
		_kept.append(one)
	var light := glow(at, 4.0, 0.9)
	light.position = Vector3(0, 1.0, 0.1)
	_glow = light
	Blocks.add_shape(self, "Bench", Vector3(1.3, 0.72, 0.5), at.position + Vector3(0, 0.36, 0))
	var made := handle("Take a light", Vector3(1.3, 0.45, 0.6), at.position + Vector3(0, 0.82, 0), _on_take)
	made.name = "Take"


# Setting them afloat ---------------------------------------------------------------------------


func _on_take(player: Player) -> void:
	if Hands.has(self, ID): # Put back.
		Hands.of(player).discard()
		sound("deep_tap", Vector3(box_at[0], 0.7, box_at[1]), -12.0)
		_show()
		return
	if _afloat.size() >= COUNT:
		Captions.say(self, "They are all on the water.")
		return
	Hands.of(player).take(_held())
	sound("deep_tap", Vector3(box_at[0], 0.7, box_at[1]), -12.0)
	_show()


func _held() -> Held:
	var item := Held.new(ID, "Floating light", Vector3(0.26, 0.12, 0.26))
	item.verb = "Set it on the water"
	item.made_of = &"wood"
	item.precious = true
	item.pose = Transform3D(Basis.IDENTITY, Vector3(0.12, -0.34, -0.55))
	look(item)
	glow(item, 4.5, 1.0)
	item.on_use = _set_down
	return item


func _set_down(player: Player) -> void:
	var eye := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var spot := eye + way * ((DeepWaters.MAIN - eye.y) / minf(way.y, -0.05))
	var far := Vector2(spot.x - eye.x, spot.z - eye.z)
	var at := Vector2(eye.x, eye.z) + far.limit_length(REACH)
	if not _is_open(at):
		Captions.say(self, "Stand at the edge of the pool and look at the water.")
		return
	Hands.of(player).discard()
	_set_afloat(at, far.normalized() * 0.32)
	sound("deep_tap", Vector3(at.x, DeepWaters.MAIN, at.y), -10.0, 0.7)
	_waters.ripple(at, 0.45)
	_show()


func _is_open(at: Vector2) -> bool:
	return _rect.grow(-RADIUS).has_point(at) and at.distance_to(_kept_clear(at, RADIUS)) < 0.02


func _on_fell_in(body: RigidBody3D) -> void:
	var item := body.get(&"item") as Held
	var spot := to_local(body.global_position)
	var at := Vector2(spot.x, spot.z)
	if item == null or item.id != ID or not _rect.has_point(at):
		return
	_set_afloat(at, Vector2(body.linear_velocity.x, body.linear_velocity.z).limit_length(0.7))
	body.queue_free()
	_show()


func _set_afloat(at: Vector2, velocity := Vector2.ZERO) -> void:
	var one := Afloat.new()
	one.at = at
	one.velocity = velocity
	one.node = pivot(Vector3(at.x, DeepWaters.MAIN, at.y))
	one.node.rotation.y = randf() * TAU
	look(one.node)
	glow(one.node)
	Blocks.light_from_probes(one.node)
	var made := handle("Take the light", Vector3(0.34, 0.3, 0.34), Vector3(0, 0.08, 0), _take_again.bind(one), one.node)
	made.name = "TakeAgain"
	_afloat.append(one)


func _take_again(player: Player, one: Afloat) -> void:
	Hands.of(player).take(_held())
	_waters.ripple(one.at, 0.4)
	_remove(one)


func _remove(one: Afloat) -> void:
	_afloat.erase(one)
	one.node.queue_free()
	for i: int in COUNT:
		_waters.move_lamp("lost_pool", "light%d" % i, Vector3.ZERO, 0.0)
	_show()


# On the water ------------------------------------------------------------------------------------


func _on_ripple(at: Vector2, strength: float) -> void:
	if not _afloat.is_empty() and _rect.grow(2.0).has_point(at):
		var wave := Wave.new()
		wave.from = at
		wave.strength = strength
		_waves.append(wave)


func _physics_process(delta: float) -> void:
	if Engine.get_physics_frames() % 30 == 0: # One may have been put down somewhere.
		_show_kept()
	if _afloat.is_empty():
		_waves.clear()
		return
	for wave: Wave in _waves:
		wave.age += delta
	for one: Afloat in _afloat:
		for wave: Wave in _waves:
			var off := one.at - wave.from
			var far := off.length()
			if far > wave.age * WAVE or wave.passed.has(one): # Its ring goes by once.
				continue
			wave.passed.append(one)
			if far > 0.12:
				one.velocity += off / far * wave.strength * 0.3 / (1.0 + far * 0.55)
				one.dip = -0.05 * minf(wave.strength, 1.6)
		one.velocity += (_current(one.at) - one.velocity) * (1.0 - exp(-0.28 * delta))
		for i: int in stones.size(): # The wicks draw in what comes near.
			var to := Vector2(stones[i][0], stones[i][1]) - one.at
			if not lit[i] and to.length() < 0.75:
				one.velocity += to.normalized() * 0.2 * delta
		var wanted := one.at + one.velocity.limit_length(0.9) * delta
		var clear := _kept_clear(wanted, RADIUS)
		if not clear.is_equal_approx(wanted):
			var normal := (clear - wanted).normalized()
			one.velocity -= normal * minf(one.velocity.dot(normal), 0.0) * 1.4
			_touch(wanted)
		one.at = clear
		for other: Afloat in _afloat: # They nudge each other.
			var apart := one.at - other.at
			if other != one and apart.length() < RADIUS * 2.0 and apart.length() > 0.001:
				var push := apart.normalized() * (RADIUS * 2.0 - apart.length()) * 0.5
				one.at += push
				other.at -= push
				one.velocity += push * 2.0
	_waves = _waves.filter(func(wave: Wave) -> bool: return wave.age < 5.0)


func _process(delta: float) -> void:
	if _afloat.is_empty():
		return
	_tick += 1
	var now := Time.get_ticks_msec() / 1000.0
	for i: int in _afloat.size():
		var one := _afloat[i]
		one.dip = lerpf(one.dip, 0.0, 1.0 - exp(-2.2 * delta))
		var bob := one.dip * cos(now * 9.0) + sin(now * 1.3 + i * 2.0) * 0.006
		one.node.position = Vector3(one.at.x, DeepWaters.MAIN - 0.018 + bob, one.at.y)
		one.node.rotation = Vector3(one.dip * 3.0 * sin(now * 7.0), one.node.rotation.y + delta * (0.06 + one.velocity.length() * 0.5), one.dip * 2.0 * cos(now * 6.0))
		if _tick % 3 == 0:
			_waters.move_lamp("lost_pool", "light%d" % i, one.node.global_position + Vector3.UP * 0.12, 0.28)


## The spring under the pool turns the water slowly.
func _current(at: Vector2) -> Vector2:
	var off := (at - _rect.get_center()) / _rect.size * 2.0
	return Vector2(-off.y, off.x) * 0.022


## The nearest place to [param at] that is free of banks, lamp stones, the ramp and the boat.
func _kept_clear(at: Vector2, radius: float) -> Vector2:
	var edge := _rect.grow(-radius - 0.02)
	var moved := at.clamp(edge.position, edge.end)
	var slope := Rect2(ramp[0], ramp[1], float(ramp[2]) - float(ramp[0]), float(ramp[3]) - float(ramp[1]) + 1.0).grow(radius)
	if slope.has_point(moved):
		var ways: Array[Vector2] = [Vector2(slope.position.x, moved.y), Vector2(slope.end.x, moved.y), Vector2(moved.x, slope.position.y)]
		ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(moved) < b.distance_squared_to(moved))
		moved = ways[0]
	for stone: Array in stones:
		moved = _beside(moved, Vector2(stone[0], stone[1]), STONE + radius)
	var hull := _waters.boat_place()
	for along: float in [-1.2, -0.4, 0.4, 1.2]:
		moved = _beside(moved, Vector2(hull.x, hull.y) + Vector2(hull.z, hull.w) * along, 0.6 + radius)
	return moved


static func _beside(at: Vector2, from: Vector2, radius: float) -> Vector2:
	var off := at - from
	return from + off.normalized() * radius if off.length() < radius and not off.is_zero_approx() else at


## A light that bumps into a lamp stone lights it.
func _touch(at: Vector2) -> void:
	for i: int in stones.size():
		if not lit[i] and at.distance_to(Vector2(stones[i][0], stones[i][1])) < STONE + RADIUS + 0.04:
			_light(i, at)


func _light(i: int, from: Vector2) -> void:
	lit[i] = true
	var foot := Vector3(stones[i][0], 0, stones[i][1])
	var side := (from - Vector2(foot.x, foot.z)).normalized()
	var spark := ball(0.022, foot + Vector3(side.x * 0.215, DeepWaters.MAIN + 0.1, side.y * 0.215), "#ffb75c r1 g6")
	var climb := create_tween()
	climb.tween_property(spark, ^"position", foot + Vector3(side.x * 0.2, TOP + 0.12, side.y * 0.2), 0.9)
	climb.tween_callback(func() -> void:
		spark.queue_free()
		sound("deep_match", foot + Vector3.UP * TOP, -4.0, 0.7)
		_show()
		_fires[i].scale = Vector3.ONE * 0.2
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_fires[i], ^"scale", Vector3.ONE, 0.7))
	fact("deep_pool_lights")
	_waters.note("pool_lights", lit.count(true))


func _show_kept() -> void:
	var here := COUNT - _afloat.size() - (1 if Hands.has(self, ID) else 0)
	for i: int in COUNT:
		_kept[i].visible = i < here
	_glow.visible = here > 0


func _show() -> void:
	_show_kept()
	for i: int in stones.size():
		_fires[i].visible = lit[i]
		_outs[i].enabled = lit[i]
		_outs[i].collision_layer = Interactable.LAYER if lit[i] else 0
		_waters.move_lamp("lost_pool", "stone%d" % i, to_global(Vector3(stones[i][0], TOP + 0.25, stones[i][1])), 0.75 if lit[i] else 0.0)


func capture() -> Dictionary:
	return {"lit": lit.duplicate(), "afloat": _afloat.map(func(one: Afloat) -> Array: return [one.at.x, one.at.y])}


func restore(state: Dictionary) -> void:
	var were: Array = state.get("lit", [])
	for i: int in mini(were.size(), lit.size()):
		lit[i] = bool(were[i])
	for place: Array in state.get("afloat", []):
		if _afloat.size() < COUNT:
			_set_afloat(Vector2(place[0], place[1]))
	_show()


class Wave:
	var from := Vector2.ZERO
	var strength := 0.0
	var age := 0.0
	var passed: Array[Afloat] = []


class Afloat:
	var at := Vector2.ZERO
	var velocity := Vector2.ZERO
	var dip := 0.0
	var node: Node3D
