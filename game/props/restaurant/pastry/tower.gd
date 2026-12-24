class_name RestPastryTower
extends RestPastryWork
## The croquembouche: a tower of cream puffs round a cone, stuck with caramel, and a veil
## of sugar threads at the end. Where a puff lands follows the hand, so a careless tower
## leans. It never falls while anybody watches, or at all. Once nobody looks, it leans the
## other way.

const RINGS: Array[int] = [8, 7, 6, 5, 4, 3, 2, 1]
const TOTAL := 36
const PUFF := 0.03
const BASE := Vector3(0, 0.918, 0)
const POT := Vector3(-0.38, 0.985, 0.1)
const BOWL := Vector3(0.36, 0.9, 0.16)
const VEIL_TURNS := 50.0 # Radians.
const THREADS := 14
const SECOND := 0.55 # In the caramel is about right.
const WAIT := 12.0

## For each puff that has been set: [how long it was dipped, how far to one side it landed].
var puffs: Array = []
var veil := 0.0
## Which way it leans, from -1 to 1.
var lean := 0.0
var eaten := 0

var _tower: Node3D
var _set: Array[Node3D] = []
var _cone: MeshInstance3D
var _in_hand: Node3D
var _coat: MeshInstance3D
var _dipping := -1.0
var _flying := false
var _threads: Array[MeshInstance3D] = []
var _fork: Node3D
var _turned_now := 0.0
var _angle := 0.0
var _eat: Interactable
var _spinning: AudioStreamPlayer3D
var _visit := 0


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.18, 0.006), Vector2(0.178, 0.016), Vector2(0, 0.018)], Vector3(0, 0.9, 0), "#b8924a r0.3 m0.85")
	_tower = pivot(BASE)
	_cone = lathe([Vector2(0, 0), Vector2(0.098, 0), Vector2(0.004, 0.4), Vector2(0, 0.402)], Vector3.ZERO, "#cfd3d2 r0.3 m0.7", _tower)
	# A bowl of puffs, always as full as before.
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.115, 0.04), Vector2(0.135, 0.085), Vector2(0.128, 0.085), Vector2(0.108, 0.044), Vector2(0.055, 0.008), Vector2(0, 0.008)], BOWL, "#efeadd r0.22")
	for i: int in 13:
		_puff(self, 0.0).position = BOWL + Vector3(cos(i * 2.4) * 0.024 * sqrt(i), 0.075 - 0.0035 * i, sin(i * 2.4) * 0.024 * sqrt(i))
	await FloorManager.breathe(self)
	_in_hand = _puff(self, 0.0)
	_in_hand.position = BOWL + Vector3(0, 0.09, 0)
	_coat = _in_hand.get_child(1) as MeshInstance3D
	_fork = pivot(BASE + Vector3(0.26, 0.02, 0.12))
	for i: int in 4:
		cylinder(0.0012, 0.05, Vector3(-0.009 + 0.006 * i, 0.025, 0), "#c9c8c2 r0.2 m0.9", _fork)
	rounded(Vector3(0.024, 0.02, 0.003), 0.001, Vector3(0, 0.058, 0), "#c9c8c2 r0.2 m0.9", _fork)
	cylinder(0.004, 0.12, Vector3(0, 0.125, 0), "#c9c8c2 r0.2 m0.9", _fork)
	_spinning = loop("loop_restaurant_pastry_threads", BASE + Vector3.UP * 0.3, -14.0, 7.0)
	_eat = handle("Take a puff from the back", Vector3(0.24, 0.2, 0.2), BASE + Vector3(0.0, 0.1, -0.14), _use_back)
	open_work("Build a tower of cream puffs", Vector3(0.8, 0.42, 0.24), Vector3(0, 1.12, 0.16), Vector3(0, 1.52, 1.0), Vector3(0, 1.09, 0))
	plane = 1.05
	Blocks.light_from_probes(self)
	_draw_all()
	restore({"veil": 1.0, "lean": 0.5, "puffs": range(36).map(func(i: int) -> Array: return [0.6, 0.3 * sin(i)])}) # SAMPLE


func capture() -> Variant:
	return {"puffs": puffs, "veil": veil, "lean": lean, "eaten": eaten}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	puffs = (was.get("puffs", []) as Array).duplicate(true).slice(0, TOTAL)
	veil = float(was.get("veil", 0.0))
	lean = float(was.get("lean", 0.0))
	eaten = int(was.get("eaten", 0))
	_draw_all()


func is_built() -> bool:
	return puffs.size() >= TOTAL


func is_veiled() -> bool:
	return veil >= 1.0


func _begun() -> void:
	_visit += 1
	_tell()


func _ended() -> void:
	_spinning.stop()
	_fork.visible = false
	_later()


func _tell() -> void:
	if not is_built():
		work.say_hint("Hold to dip a puff, let go to set it.   %d to go" % (TOTAL - puffs.size()))
	elif not is_veiled():
		work.say_hint("Spin the threads: circles round the tower, or hold Space")
	else:
		work.say_hint("Click to clear the plate and start another")


func _pressed() -> void:
	if is_veiled():
		_clear()
	elif not is_built() and not _flying:
		_dipping = 0.0
		sound("pier_food_dip", POT, -14.0, randf_range(0.95, 1.1))


func _released() -> void:
	if _dipping < 0.0:
		return
	var dipped := _dipping
	_dipping = -1.0
	var off := 0.0 if hand == Vector3.ZERO else clampf(hand.x / 0.2, -1.0, 1.0)
	set_puff(dipped, off)


func _moved(from: Vector3, to: Vector3) -> void:
	if is_built() and not is_veiled():
		_turned_now += turned(from, to, Vector3(BASE.x, plane, BASE.z), 0.6)


func _process(delta: float) -> void:
	if _dipping >= 0.0:
		_dipping += delta
		var down := smoothstep(0.0, 0.2, _dipping)
		_in_hand.position = (POT + Vector3(0, 0.12, 0)).lerp(POT + Vector3(0, 0.012, 0), down)
		_coat.visible = _dipping > 0.15
		_coat.scale = Vector3.ONE * clampf(0.7 + _dipping * 0.35, 0.7, 1.12)
	elif is_built() and not is_veiled():
		if is_down and by_key:
			_turned_now += 9.0 * delta
		var turn := minf(_turned_now, 0.9)
		_turned_now = 0.0
		RestPastryWork.play_while(_spinning, turn > 0.01)
		_fork.visible = true
		if turn > 0.0:
			_angle += turn
			spin(turn)
		_fork.position = BASE + Vector3(cos(_angle) * 0.2, 0.06 + 0.32 * veil, sin(_angle) * 0.2)


## Where a puff belongs, and which way is out.
func _place(i: int) -> Transform3D:
	var ring := 0
	var first := 0
	while ring < RINGS.size() - 1 and i >= first + RINGS[ring]:
		first += RINGS[ring]
		ring += 1
	var way := TAU * (i - first) / RINGS[ring] + ring * 0.45 + PI / 2.0
	var out := 0.0 if ring == RINGS.size() - 1 else 0.092 - 0.0123 * ring
	return Transform3D(Basis(Vector3.UP, -way), Vector3(cos(way) * out, 0.026 + 0.05 * ring, sin(way) * out))


func set_puff(dipped: float, off: float) -> void:
	if is_built():
		return
	var i := puffs.size()
	puffs.append([snappedf(clampf(dipped, 0.0, 2.0), 0.01), snappedf(off, 0.01)])
	lean = clampf(lean + off * 0.075 * (1.0 + 0.6 * i / TOTAL), -1.0, 1.0)
	var made := _add_puff(i)
	var goal := made.transform
	made.global_position = _in_hand.global_position + Vector3.UP * 0.06
	_flying = true
	_in_hand.position = BOWL + Vector3(0, 0.09, 0)
	_coat.hide()
	var flight := create_tween()
	flight.tween_property(made, "transform", goal, 0.28).set_trans(Tween.TRANS_SINE)
	flight.tween_callback(func() -> void:
		_flying = false
		sound("restaurant_pastry_set", BASE + goal.origin, -12.0, 0.9 + 0.3 * i / TOTAL))
	_lean_now(false)
	if dipped < 0.15:
		Captions.say(self, "Hardly any caramel. It is holding on by faith.")
	elif dipped > 1.4:
		Captions.say(self, "That one is mostly caramel. Nobody will object.")
	elif i + 1 == TOTAL:
		Captions.say(self, "The last one. It stands." if absf(lean) < 0.35 else "The last one. It leans, like all good towers.")
	elif i + 1 == 15 and absf(lean) > 0.3:
		Captions.say(self, "It has begun to lean. Aim for the middle.")
	_coat.visible = false
	_in_hand.visible = not is_built()
	if work.in_use():
		_tell()


func spin(turn: float) -> void:
	veil = minf(veil + turn / VEIL_TURNS, 1.0)
	_show_veil()
	if is_veiled():
		_spinning.stop()
		_fork.visible = false
		sound("restaurant_pastry_glint", BASE + Vector3.UP * 0.3, -8.0)
		Captions.say(self, "A veil of sugar. For a wedding, if anybody comes.")
		_tell()


func _clear() -> void:
	puffs = []
	veil = 0.0
	lean = 0.0
	eaten = 0
	sound("restaurant_pastry_fold", BASE, -10.0, 1.2)
	_draw_all()
	_tell()


## From behind, where it does not show.
func _use_back(player: Player) -> void:
	Hands.of(player).take(RestPastryTreats.held("puff"))
	sound("pier_food_crack", BASE, -14.0)
	eaten += 1
	Captions.say(self, "From the bowl. The tower has none to spare." if puffs.size() < 8 else "Nobody will see the gap." if eaten == 1 else "There is no gap. There was one.")


## Once everybody has gone, a tower that leans is found leaning the other way.
func _later() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null or absf(lean) < 0.2 or not is_built():
		return
	var visit := _visit
	await get_tree().create_timer(WAIT, false).timeout
	restaurant.when_unseen(self, BASE + Vector3.UP * 0.2, func() -> void:
		if visit == _visit and not work.in_use():
			lean = -lean
			_lean_now(true))


func _lean_now(at_once: bool) -> void:
	var goal := -0.2 * lean
	if at_once:
		_tower.rotation.z = goal
	else:
		create_tween().tween_property(_tower, "rotation:z", goal, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _add_puff(i: int) -> Node3D:
	var facts: Array = puffs[i]
	var made := _puff(_tower, float(facts[0]))
	made.transform = _place(i)
	made.position += Vector3(float(facts[1]) * 0.006, 0, 0)
	made.rotate_object_local(Vector3.BACK, -0.5 if i < TOTAL - 1 else 0.0) # The caramel faces out.
	_set.append(made)
	return made


func _draw_all() -> void:
	for old: Node3D in _set:
		old.queue_free()
	_set.clear()
	for i: int in puffs.size():
		_add_puff(i)
	_in_hand.visible = not is_built()
	_coat.visible = false
	_fork.visible = false
	_lean_now(true)
	_show_veil()


func _puff(parent: Node3D, dipped: float) -> Node3D:
	var made := pivot(Vector3.ZERO, parent)
	part(Shapes.sphere(Vector3(PUFF * 2.0, PUFF * 1.75, PUFF * 2.0), Blocks.material("#d39a4e r0.6"), 14), Vector3.ZERO, made)
	var coat := part(Shapes.sphere(Vector3(PUFF * 1.8, PUFF * 1.1, PUFF * 1.8), Blocks.material("#a8541a r0.06"), 14), Vector3(0, PUFF * 0.42, 0), made)
	coat.visible = dipped > 0.1
	coat.scale = Vector3.ONE * clampf(0.7 + dipped * 0.35, 0.7, 1.12)
	return made


func _show_veil() -> void:
	var count := int(veil * THREADS)
	while _threads.size() < count:
		_threads.append(_thread(_threads.size()))
	for i: int in _threads.size():
		_threads[i].visible = i < count


func _thread(i: int) -> MeshInstance3D:
	var path := PackedVector3Array()
	var start := i * 1.7
	var tilt := Basis.from_euler(Vector3(0.16 * sin(i * 2.1), 0, 0.16 * cos(i * 1.3)))
	for k: int in 45:
		var t := k / 44.0
		var way := start + t * TAU * 1.6
		var high := lerpf(0.01 + 0.2 * (i % 3) / 2.0, 0.42 - 0.025 * (i % 4), t)
		var out := maxf(0.138 - 0.27 * high, 0.022) + 0.006 * sin(way * 3.0 + i)
		path.append(tilt * (Vector3(cos(way) * out, high - 0.2, sin(way) * out)) + Vector3.UP * 0.2)
	return part(Shapes.tube(path, 0.0007, Blocks.material("#f3b85a r0.05 g0.25"), 4), Vector3.ZERO, _tower)
