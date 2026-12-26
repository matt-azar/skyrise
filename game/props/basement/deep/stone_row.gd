class_name DeepStoneRow
extends Prop
## A mason's row of sound stones, each with its own note, and the one that is missing.
## It lies a few meters back on rollers. Pushed, it runs over them and leaves them
## behind, so they have to be carried round to the front again. Once it stands with
## the others it rings as they do.
##
## The stone moves along +X, from 0. All places on the lane are along X.

const ID := &"deep_roller"
const LONG := 1.5
const HIGH := 0.9
const WIDE := 0.9
const PLANK := 0.05
const RADIUS := 0.075
const BASE := PLANK + RADIUS * 2.0 # The stone's underside.
const PLINTH := 5.95 ## Where the footing starts, as high as the rollers.
const LANE := -1.3
const ROW := 7.6
const SEAT := ROW - 0.02 - LONG / 2.0
const STARTS: Array[float] = [-0.55, 0.0, 0.5]
const ROLLERS := 5
const SLACK := 0.12 ## How far the middle may run past the last roller.
const PUSH := 0.62
const SHOVE := 0.3
const FASTEST := 0.62
## How long each stone of the row is, how high, and its note against the sound's own.
const STONES: Array[Vector3] = [Vector3(1.3, 0.83, 0.891), Vector3(1.15, 0.77, 1.0), Vector3(1.0, 0.71, 1.122), Vector3(0.86, 0.65, 1.335), Vector3(0.74, 0.59, 1.498)]
const OWN_NOTE := 0.749
## The way round the rings that a note takes, from the row.
const ECHOES: Array[Vector3] = [Vector3(-9, 1.5, 4), Vector3(-9, 1.5, 17), Vector3(6, 1.5, 19), Vector3(18, 1.5, 8)]

var at := 0.0
var speed := 0.0
var seated := false

var _stone: AnimatableBody3D
var _tilt: Node3D
var _rollers: Array[Node3D] = []
var _spots: Array[float] = [] # Along the lane, or NAN where one lies by the wall or is carried.
var _handles: Array[Interactable] = []
var _ends: Array[Interactable] = []
var _knock: Interactable
var _noise: AudioStreamPlayer3D
var _down := 0 # 1 while its front edge is on the ground, -1 for the back.
var _hinge := 0.0 # The roller it tips over.
var _dust: Array[CPUParticles3D] = []
var _groaned := 0.0


func _ready() -> void:
	_build_lane()
	_build_row()
	_build_stone()
	for i: int in ROLLERS:
		_build_roller(i)
	_noise = loop("loop_deep_rollers", Vector3.ZERO, -80.0, 26.0, _stone)
	Blocks.light_from_probes(self)
	remember()
	_show()


# Building -----------------------------------------------------------------------------------


func _build_lane() -> void:
	for z: float in [-0.32, 0.32]:
		var from := LANE
		for long: float in [2.5, 2.35, 2.38]:
			box(Vector3(long - 0.012, PLANK, 0.24), Vector3(from + long / 2.0, PLANK / 2.0, z + (long - 2.4) * 0.2), "deep_wood_own")
			from += long
	for x: float in [-0.9, 1.6, 4.0, 5.6]: # Pegs hold them.
		for z: float in [-0.5, 0.5]:
			cylinder(0.022, 0.16, Vector3(x, 0.06, z), "deep_wood_own")
	var end := ROW + 0.05
	for one: Vector3 in STONES:
		end += one.x + 0.05
	Blocks.add_box(self, "Plinth", Vector3(end - PLINTH, BASE, 1.12), Vector3((PLINTH + end) / 2.0, BASE / 2.0, 0), "deep_ashlar")


func _build_row() -> void:
	var x := ROW
	for i: int in STONES.size():
		var one := STONES[i]
		var size := Vector3(one.x, one.y, WIDE - i * 0.04)
		var middle := Vector3(x + one.x / 2.0, BASE, 0)
		_block(self, size, middle, "deep_dressed")
		Blocks.add_shape(self, "Row%d" % i, size, middle + Vector3.UP * size.y / 2.0)
		var made := handle("Knock on the stone", size + Vector3(0.0, 0.1, 0.1), middle + Vector3.UP * size.y / 2.0, _strike.bind(i))
		made.name = "Knock%d" % i
		_dust.append(_powder(size, middle + Vector3.UP * size.y, self))
		x += one.x + 0.05
	# The mason left the mallet on the last one.
	var mallet := pivot(Vector3(x - 0.42, BASE + STONES[-1].y + 0.005, 0.1))
	mallet.rotation.y = 0.6
	var head := part(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.074, 0.02), Vector2(0.086, 0.13), Vector2(0.08, 0.15), Vector2(0.0, 0.155)]), Blocks.material("deep_wood_own")), Vector3(-0.075, 0.08, 0), mallet)
	head.rotation.z = -PI / 2.0
	var grip := part(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.017, 0.0), Vector2(0.02, 0.05), Vector2(0.014, 0.16), Vector2(0.017, 0.22), Vector2(0.0, 0.225)]), Blocks.material("deep_wood_own")), Vector3(0.07, 0.078, 0), mallet)
	grip.rotation.z = -PI / 2.0 - 0.27


## A dressed block: a smooth margin along its edges and a rougher face within.
func _block(parent: Node3D, size: Vector3, base: Vector3, material: String) -> void:
	var middle := base + Vector3.UP * size.y / 2.0
	rounded(size, 0.022, middle, material, parent)
	var inner := size - Vector3.ONE * 0.13
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(inner.x, inner.y, 0.03), 0.013, middle + Vector3(0, 0, side * (size.z / 2.0 + 0.002)), material, parent)
	# The slot on top that it was lifted by.
	box(Vector3(0.12, 0.006, 0.032), base + Vector3(0, size.y + 0.0005, 0), "#17150f r1", parent)


func _build_stone() -> void:
	_stone = AnimatableBody3D.new()
	_stone.name = "Stone"
	_stone.sync_to_physics = false
	add_child(_stone)
	Blocks.add_shape(_stone, "Shape", Vector3(LONG, HIGH, WIDE), Vector3(0, BASE + HIGH / 2.0, 0))
	_tilt = pivot(Vector3.ZERO, _stone)
	_block(_tilt, Vector3(LONG, HIGH, WIDE), Vector3(0, BASE, 0), "deep_dressed_loose")
	_dust.append(_powder(Vector3(LONG, HIGH, WIDE), Vector3(0, BASE + HIGH, 0), _stone))
	for side: float in [-1.0, 1.0]:
		var made := handle("Push the stone", Vector3(0.12, HIGH + 0.1, WIDE), Vector3(side * (LONG / 2.0 + 0.03), BASE + HIGH / 2.0, 0), _shove.bind(-side), _stone)
		made.name = "PushBack" if side > 0.0 else "Push"
		_ends.append(made)
	_knock = handle("Knock on the stone", Vector3(LONG - 0.04, HIGH + 0.1, WIDE + 0.12), Vector3(0, BASE + HIGH / 2.0, 0), _strike.bind(STONES.size()), _stone)
	_knock.name = "Knock"


func _powder(size: Vector3, top: Vector3, parent: Node3D) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var grain := QuadMesh.new()
	grain.size = Vector2(0.011, 0.011)
	var look := StandardMaterial3D.new()
	look.albedo_color = Color("a89f8c")
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	grain.material = look
	made.mesh = grain
	made.emitting = false
	made.one_shot = true
	made.amount = 34
	made.lifetime = 0.55
	made.explosiveness = 0.95
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.emission_box_extents = Vector3(size.x * 0.46, 0.0, size.z * 0.44)
	made.direction = Vector3.UP
	made.spread = 30.0
	made.initial_velocity_min = 0.25
	made.initial_velocity_max = 0.95
	made.gravity = Vector3.DOWN * 5.0
	made.scale_amount_min = 0.4
	made.position = top + Vector3.UP * 0.01
	made.visibility_range_end = 14.0
	parent.add_child(made)
	return made


func _build_roller(i: int) -> void:
	var roller := pivot(Vector3.ZERO)
	_log(roller)
	_rollers.append(roller)
	_spots.append(STARTS[i] if i < STARTS.size() else NAN)
	var made := handle("Take the roller", Vector3(0.3, 0.3, 1.1), Vector3.ZERO, _take.bind(i))
	made.name = "Roller%d" % i
	_handles.append(made)


## A length of ash turned round, with an iron band at each end. It lies along Z.
static func _log(parent: Node3D) -> void:
	var wood := MeshInstance3D.new()
	wood.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.56), Vector2(RADIUS - 0.008, -0.56), Vector2(RADIUS, -0.55), Vector2(RADIUS, 0.55), Vector2(RADIUS - 0.008, 0.56), Vector2(0.0, 0.56)]), Blocks.material("deep_wood_own"), 16)
	wood.rotation.x = PI / 2.0
	parent.add_child(wood)
	for z: float in [-0.5, 0.5]:
		var band := MeshInstance3D.new()
		band.mesh = Shapes.lathe(PackedVector2Array([Vector2(RADIUS - 0.004, -0.025), Vector2(RADIUS + 0.002, -0.022), Vector2(RADIUS + 0.002, 0.022), Vector2(RADIUS - 0.004, 0.025)]), Blocks.material("#4a352b r0.8 m0.4"), 16)
		band.rotation.x = PI / 2.0
		band.position.z = z
		parent.add_child(band)
	for end: float in [-1.0, 1.0]: # Rings of the wood, so its turning shows.
		var pith := MeshInstance3D.new()
		pith.mesh = Blocks.box_mesh(Vector3(0.1, 0.006, 0.002), "#2c2118 r1")
		pith.position.z = end * 0.5605
		parent.add_child(pith)


# Rollers ------------------------------------------------------------------------------------


func _take(player: Player, i: int) -> void:
	if not _is_free(i):
		return
	_spots[i] = NAN
	_rollers[i].visible = false
	_handles[i].enabled = false
	var item := Held.new(ID, "Roller", Vector3(0.15, 0.15, 1.1))
	item.verb = "Lay it down"
	item.mass = 5.0
	item.made_of = &"wood"
	item.precious = true
	item.pose = Transform3D(Basis(Vector3.UP, 1.35), Vector3(0.05, -0.48, -0.75))
	var look := Node3D.new()
	look.position.y = RADIUS
	item.add_child(look)
	_log(look)
	item.on_use = _lay
	Hands.of(player).take(item)
	sound("deep_mallet", _rollers[i].position, -20.0, 0.8)
	_show()


func _is_free(i: int) -> bool:
	return is_nan(_spots[i]) or absf(_spots[i] - at) > LONG / 2.0 - 0.02


## Lays the carried roller across the planks where the player looks.
func _lay(player: Player) -> void:
	var eye := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var spot := eye + way * ((BASE / 2.0 - eye.y) / minf(way.y, -0.05))
	if absf(spot.z) > 1.0 or Vector2(spot.x - eye.x, spot.z - eye.z).length() > 3.0 or spot.x < LANE - 0.3 or spot.x > PLINTH + 0.3:
		Captions.say(self, "Look at the planks in front of the stone to lay it down.")
		return
	var x := _room_near(clampf(spot.x, LANE + RADIUS, PLINTH - RADIUS))
	if is_nan(x):
		Captions.say(self, "There is no room for it there.")
		return
	for i: int in ROLLERS:
		if not _rollers[i].visible:
			Hands.of(player).discard()
			_rollers[i].visible = true
			_spots[i] = x
			_rollers[i].rotation.z = 0.0
			sound("deep_mallet", Vector3(x, PLANK, 0), -8.0, 0.7)
			_show()
			return


## The nearest place to [param x] that is clear of the stone and of other rollers.
func _room_near(x: float) -> float:
	var best := NAN
	for step: int in 61:
		var spot := x + (step / 2 + step % 2) * 0.02 * (1.0 if step % 2 else -1.0)
		if spot < LANE + RADIUS or spot > PLINTH - RADIUS or absf(spot - at) < LONG / 2.0 + RADIUS + 0.01:
			continue
		if _spots.any(func(other: float) -> bool: return not is_nan(other) and absf(other - spot) < RADIUS * 2.0 + 0.005):
			continue
		best = spot
		break
	return best


## One that was put down somewhere else is by the wall again once nobody has it.
func _find_lost() -> void:
	if Hands.has(self, ID):
		return
	for node: Node in get_tree().get_nodes_in_group(&"loose_things"):
		var item := node.get(&"item") as Held
		if item != null and item.id == ID:
			return
	for roller: Node3D in _rollers:
		if not roller.visible:
			roller.visible = true
			_show.call_deferred()


# Moving it -----------------------------------------------------------------------------------


func _shove(_player: Player, way: float) -> void:
	if _stuck(way):
		return
	speed = clampf(speed + way * SHOVE, -FASTEST, FASTEST)


## True if the stone can't go that way. Says why.
func _stuck(way: float) -> bool:
	if _down == 0 or signf(way) != signf(_down):
		return false
	if _groaned <= 0.0:
		_groaned = 2.5
		sound("deep_creak", _stone.position + Vector3(0, 0.2, 0), -8.0, 0.7)
		Captions.say(self, "The front edge is on the ground. Push it back a little and lay a roller in front." if way > 0.0
				else "The back edge is on the ground. Push it from the other side.")
	return true


func _physics_process(delta: float) -> void:
	if Engine.get_physics_frames() % 60 == 0 and not seated:
		_find_lost()
	_groaned = maxf(_groaned - delta, 0.0)
	if seated:
		return
	var way := _pushing()
	if way != 0.0 and not _stuck(way):
		speed = move_toward(speed, way * FASTEST, PUSH * delta)
	if speed == 0.0:
		return
	var front := at + LONG / 2.0
	var grinding := clampf((front - PLINTH) / LONG, 0.0, 1.0)
	speed = move_toward(speed, 0.0, (0.14 + 0.24 * grinding) * delta)
	if _somebody_ahead(signf(speed)):
		speed = 0.0
	var step := speed * delta
	step = clampf(at + step, LANE + LONG / 2.0, SEAT) - at
	_roll(step)
	at += step
	if at >= SEAT - 0.0005:
		_sit()
		return
	if step == 0.0:
		speed = 0.0
	_balance()
	_show()


## The way the player leans on the stone: 1 along the lane, -1 back, or 0.
func _pushing() -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.station != null or player.frozen or player.seat != null:
		return 0.0
	var spot := to_local(player.global_position)
	var off := spot.x - at
	if absf(spot.z) > WIDE / 2.0 + 0.1 or absf(off) > LONG / 2.0 + 0.45 or absf(off) < LONG / 2.0 or absf(spot.y) > 0.5:
		return 0.0
	var input := Input.get_vector(&"left", &"right", &"forward", &"back")
	var walk := global_basis.inverse() * Vector3(input.x, 0, input.y).rotated(Vector3.UP, player.yaw)
	var side := -signf(off)
	return side if walk.x * side > 0.5 else 0.0


func _somebody_ahead(way: float) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return false
	var spot := to_local(player.global_position)
	return absf(spot.z) < WIDE / 2.0 + Player.RADIUS and (spot.x - at) * way > 0.0 and (spot.x - at) * way < LONG / 2.0 + Player.RADIUS + 0.06


## Rollers under the stone go half as far as it does.
func _roll(step: float) -> void:
	var order: Array[int] = []
	for i: int in ROLLERS:
		if not is_nan(_spots[i]) and absf(_spots[i] - at) < LONG / 2.0:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _spots[a] > _spots[b] if step > 0.0 else _spots[a] < _spots[b])
	for i: int in order:
		var wanted := _spots[i] + step / 2.0
		for j: int in ROLLERS:
			if j != i and not is_nan(_spots[j]) and (_spots[j] - _spots[i]) * step > 0.0 and absf(_spots[j] - wanted) < RADIUS * 2.0:
				wanted = _spots[i]
		wanted = clampf(wanted, LANE + RADIUS, PLINTH - RADIUS)
		_rollers[i].rotation.z -= (wanted - _spots[i]) / RADIUS
		_spots[i] = wanted


func _balance() -> void:
	var most := -INF
	var least := INF
	for spot: float in _spots:
		if not is_nan(spot) and absf(spot - at) < LONG / 2.0:
			most = maxf(most, spot)
			least = minf(least, spot)
	if at + LONG / 2.0 > PLINTH:
		most = maxf(most, at + LONG / 2.0)
		least = minf(least, maxf(PLINTH, at - LONG / 2.0))
	var before := _down
	_down = 1 if at > most + SLACK else (-1 if at < least - SLACK else 0)
	_hinge = most if _down > 0 else least
	if _down != 0 and is_inf(_hinge): # Nothing is left under it. Can't happen, but it must not break.
		_down = 0
	if _down != 0 and before == 0:
		speed = 0.0
		sound("deep_slab", _stone.position + Vector3(_down * 0.6, 0, 0), -5.0, 0.8)
		_puff(STONES.size())
	elif _down == 0 and before != 0:
		sound("deep_mallet", _stone.position, -10.0, 0.6)


func _sit() -> void:
	at = SEAT
	speed = 0.0
	seated = true
	_down = 0
	_noise.stop()
	sound("deep_slab", _stone.position + Vector3(0.5, 0.2, 0), -2.0, 0.7)
	fact("deep_stone_row")
	DeepWaters.of(self).note("stone_row")
	_show()
	_note.call_deferred(STONES.size())


# Notes ---------------------------------------------------------------------------------------


func _strike(_player: Player, i: int) -> void:
	_note(i)


func _note(i: int) -> void:
	var own := i == STONES.size()
	var from := _stone.position if own else _dust[i].position
	_puff(i)
	if own and not seated: # On wood it is only a block.
		sound("deep_knock", from + Vector3.UP * 0.6, -5.0, 0.62)
		return
	var pitch := OWN_NOTE if own else STONES[i].z
	sound("deep_stone_note", from + Vector3.UP * 0.4, 0.0, pitch)
	for step: int in ECHOES.size(): # It goes round the rings and comes back.
		var tween := create_tween()
		tween.tween_interval(0.42 * (step + 1))
		tween.tween_callback(sound.bind("deep_stone_note", ECHOES[step], -13.0 - step * 4.0, pitch))


func _puff(i: int) -> void:
	_dust[i].restart()


# Showing it ----------------------------------------------------------------------------------


func _show() -> void:
	_stone.position.x = at
	_tilt.rotation.z = 0.0
	_tilt.position = Vector3.ZERO
	if _down != 0: # It tips over the last roller.
		var angle := -_down * asin((BASE - PLANK) / (LONG / 2.0 + absf(_hinge - at)))
		var turn := Basis(Vector3.BACK, angle)
		var hinge := Vector3(_hinge - at, BASE, 0)
		_tilt.transform = Transform3D(turn, hinge - turn * hinge)
	var lying := 0
	for i: int in ROLLERS:
		var roller := _rollers[i]
		if is_nan(_spots[i]):
			if not roller.visible:
				continue
			roller.position = Vector3(1.3 + 0.05 * lying, RADIUS, 1.18 - 0.17 * lying)
			roller.rotation = Vector3(0, PI / 2.0 + 0.04 * lying, 0)
			_handles[i].position = roller.position
			_handles[i].rotation.y = PI / 2.0
			lying += 1
		else:
			roller.position = Vector3(_spots[i], PLANK + RADIUS, 0)
			roller.rotation.y = 0.0
			_handles[i].position = roller.position
			_handles[i].rotation.y = 0.0
		_handles[i].enabled = _is_free(i) and not seated
	for end: Interactable in _ends:
		end.enabled = not seated
		end.collision_layer = 0 if seated else Interactable.LAYER
	var loud := clampf(absf(speed) / FASTEST, 0.0, 1.0)
	if loud > 0.03 and not seated:
		if not _noise.playing:
			_noise.play(randf() * 5.0)
		_noise.volume_db = lerpf(-22.0, 1.0, sqrt(loud))
		_noise.pitch_scale = 0.75 + loud * 0.35
	else:
		_noise.stop()


func capture() -> Dictionary:
	return {"at": at, "seated": seated, "rollers": _spots.map(func(spot: float) -> float: return -99.0 if is_nan(spot) else spot)}


func restore(state: Dictionary) -> void:
	at = clampf(float(state.get("at", 0.0)), LANE + LONG / 2.0, SEAT)
	seated = bool(state.get("seated", false))
	speed = 0.0
	var spots: Array = state.get("rollers", [])
	for i: int in mini(spots.size(), ROLLERS):
		_spots[i] = NAN if float(spots[i]) < -90.0 else float(spots[i])
		_rollers[i].visible = true
	if not seated:
		_balance()
	_show()
