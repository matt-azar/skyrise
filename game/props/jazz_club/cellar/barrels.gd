class_name LullCellarBarrels
extends Prop
## Three barrels on a pair of rails. A shove sends one rolling, and it hands its push on to
## the next one it meets, as billiard balls do.

const HALF := 2.05 ## How far a barrel's middle may go from the middle of the rails.
const RADIUS := 0.31
const LONG := 0.82
const HIGH := 0.13 + RADIUS
const SHOVE := 1.9
const DRAG := 0.42
const FILLED: Array[String] = ["Full, by the sound.", "Half full. It thinks for a moment and rolls back on itself.", "Empty. It rings like a bell with a cold."]

var places: Array[float] = [-1.55, -0.2, 1.3]

var _speeds: Array[float] = [0.0, 0.0, 0.0]
var _bodies: Array[AnimatableBody3D] = []
var _turning: Array[Node3D] = []
var _rumble: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for i: int in places.size():
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		add_child(body)
		Blocks.add_shape(body, "Shape", Vector3(RADIUS * 1.75, RADIUS * 2.0, LONG), Vector3.ZERO)
		var barrel := pivot(Vector3.ZERO, body)
		part(barrel_mesh(i), Vector3.ZERO, barrel)
		_bodies.append(body)
		_turning.append(barrel)
		handle("Roll the barrel", Vector3(RADIUS * 1.9, RADIUS * 2.0, LONG + 0.06), Vector3.ZERO, _push.bind(i), body)
	_rumble = loop("loop_jazz_cellar_roll", Vector3(0, 0.3, 0), -8.0, 12.0)
	set_physics_process(false)
	_place()


func _push(player: Player, which: int) -> void:
	var from := to_local(player.global_position).x
	var way := 1.0 if places[which] >= from else -1.0
	# In the last place it can only come back.
	if (way > 0.0 and _room(which, 1) < 0.03 and which == 2) or (way < 0.0 and _room(which, -1) < 0.03 and which == 0):
		way = -way
	shove(which, way)
	if randi() % 3 == 0:
		Captions.say(self, FILLED[which])


func shove(which: int, way: float) -> void:
	_speeds[which] = way * SHOVE
	sound("jazz_cellar_barrel", Vector3(places[which], 0.4, 0), -10.0, randf_range(0.85, 0.95))
	set_physics_process(true)
	_rumble.play()


func _room(which: int, way: int) -> float:
	var next := which + way
	if next < 0 or next >= places.size():
		return HALF - absf(places[which])
	return absf(places[next] - places[which]) - RADIUS * 2.0


func _physics_process(delta: float) -> void:
	var fastest := 0.0
	for i: int in places.size():
		_speeds[i] = move_toward(_speeds[i], 0.0, DRAG * delta)
		var step := _speeds[i] * delta
		places[i] += step
		_turning[i].rotation.z -= step / RADIUS
		if absf(places[i]) > HALF: # The stop at the end of the rails.
			places[i] = signf(places[i]) * HALF
			if absf(_speeds[i]) > 0.15:
				_knock(i, absf(_speeds[i]))
			_speeds[i] *= -0.3
	for i: int in places.size() - 1:
		var overlap := RADIUS * 2.0 - (places[i + 1] - places[i])
		if overlap > 0.0:
			places[i] -= overlap / 2.0
			places[i + 1] += overlap / 2.0
			if _speeds[i] > _speeds[i + 1]:
				_knock(i, _speeds[i] - _speeds[i + 1])
				var passed := _speeds[i] * 0.88
				_speeds[i] = _speeds[i + 1] * 0.88
				_speeds[i + 1] = passed
	for i: int in places.size():
		places[i] = clampf(places[i], -HALF + i * RADIUS * 2.0, HALF - (2 - i) * RADIUS * 2.0)
		fastest = maxf(fastest, absf(_speeds[i]))
	_rumble.volume_db = linear_to_db(clampf(fastest / SHOVE, 0.02, 1.0)) - 6.0
	_place()
	if fastest < 0.01:
		_rumble.stop()
		set_physics_process(false)


func _knock(which: int, hard: float) -> void:
	sound("jazz_cellar_barrel", Vector3(places[which], 0.4, 0), linear_to_db(clampf(hard / SHOVE, 0.1, 1.0)) - 4.0, randf_range(0.95, 1.1))


func _place() -> void:
	for i: int in places.size():
		_bodies[i].position = Vector3(places[i], HIGH, 0)


## A barrel lying on its side along z, with its middle at the origin.
static func barrel_mesh(which: int) -> Mesh:
	var weld := BowlingAssembly.new()
	var wood: String = ["#7a5636 r0.7", "#6b4a2e r0.7", "#84603c r0.7"][which % 3]
	var seam := "#3e2a1a r0.9"
	var out := func(z: float) -> float: return RADIUS - 0.055 * pow(absf(z) / (LONG / 2.0), 2.0)
	for i: int in 20: # Staves.
		var a := TAU * i / 20.0
		for piece: int in 4:
			var z0 := -LONG / 2.0 + piece * LONG / 4.0
			var r0: float = out.call(z0)
			var r1: float = out.call(z0 + LONG / 4.0)
			var mid := (r0 + r1) / 2.0 - 0.012
			var lean := rad_to_deg(atan2(r1 - r0, LONG / 4.0))
			var basis := Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, deg_to_rad(-lean))
			weld.box(Vector3(mid * TAU / 20.0 - 0.004, 0.024, LONG / 4.0 + 0.001), Vector3(-sin(a) * mid, cos(a) * mid, z0 + LONG / 8.0), wood, basis.get_euler() * 180.0 / PI)
	var core: Array[Vector2] = []
	for i: int in 7:
		var z := -LONG / 2.0 + 0.03 + i * (LONG - 0.06) / 6.0
		core.append(Vector2((out.call(z) as float) - 0.018, z))
	core.push_front(Vector2(0, -LONG / 2.0 + 0.03))
	core.append(Vector2(0, LONG / 2.0 - 0.03))
	weld.lathe(core, Vector3.ZERO, seam, Vector3(90, 0, 0), 20)
	for z: float in [-0.36, -0.19, 0.19, 0.36]:
		var r: float = out.call(z)
		weld.lathe([Vector2(r - 0.01, -0.019), Vector2(r + 0.0035, -0.019), Vector2(r + 0.0035, 0.019), Vector2(r - 0.01, 0.019)], Vector3(0, 0, z), "#4a4846 r0.5 m0.6", Vector3(90, 0, 0), 28)
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			weld.box(Vector3(0.094, sqrt(maxf(0.235 * 0.235 - pow((i - 2) * 0.095, 2.0), 0.001)) * 2.0, 0.012), Vector3((i - 2) * 0.096, 0, side * (LONG / 2.0 - 0.028)), wood)
		weld.text(["PICKLES", "THREAD", "VINEGAR"][which % 3], 0.075, Vector3(0, 0, side * (LONG / 2.0 - 0.0212)), "#241a14 r0.9", "sign", Vector3(0, 0 if side > 0.0 else 180, 0))
	weld.cylinder(0.03, 0.02, Vector3(0, RADIUS - 0.002, 0), "#b08a5c r0.9", Vector3.ZERO, 12)
	return weld.build()


func capture() -> Variant:
	return places


func restore(state: Variant) -> void:
	for i: int in places.size():
		places[i] = float((state as Array)[i])
		_speeds[i] = 0.0
	_place()
