extends GreenhouseLiving
## A tray of Venus flytraps. The small ones snap at fingers and eat flies. The
## large one has never been seen open, and is not always in the same place.

const TOP := 0.86
## Seconds a trap stays shut after a finger, and how much growing after a fly.
const SULK := 14.0
const MEAL := 1.5
const OPEN := 0.62 # How far each lobe leans back, in radians.
const FLIES := &"greenhouse_fly"
## The knock after which it rings, once.
const CALL := 3

static var _small: ArrayMesh
static var _large: ArrayMesh

var knocks := 0
var _traps: Array[Trap] = []
var _lobes: MultiMeshInstance3D
var _giant: Node3D
var _busy := false
var _full: Dictionary = {} # Trap number to when it has finished eating.


class Trap:
	var pose: Transform3D
	var size := 1.0
	var wide := 1.0 # 0 is shut.
	var goal := 1.0
	var wait := 0.0
	var handle: Interactable


func _ready() -> void:
	remember()
	if _small == null:
		_small = _lobe(0.042, 0.034, 8, 5, 11)
		_large = _lobe(0.25, 0.2, 14, 9, 15)
	var bed := GreenhouseFlesh.new(4)
	_moss(bed)
	var places: Array[Vector3] = [Vector3(-0.34, 0, 0.14), Vector3(-0.18, 0, 0.2), Vector3(0.0, 0, 0.15), Vector3(-0.27, 0, -0.02),
			Vector3(-0.09, 0, 0.03), Vector3(0.14, 0, 0.2), Vector3(0.12, 0, 0.02), Vector3(-0.39, 0, -0.16), Vector3(0.3, 0, -0.16)]
	for i: int in places.size():
		_plant(bed, places[i], i)
	part(bed.mesh(), Vector3(0, TOP, 0))
	var none: Array[Transform3D] = []
	none.resize(_traps.size() * 2)
	none.fill(Transform3D.IDENTITY)
	_lobes = many(_small, none)
	_lobes.position.y = TOP
	_lobes.custom_aabb = AABB(Vector3(-0.5, 0, -0.3), Vector3(1.0, 0.4, 0.6))
	for i: int in _traps.size():
		_place(i)
	_raise_giant()
	_dish()
	every(0.25, _refresh)
	set_process(false)


func capture() -> Variant:
	return {"knocks": knocks, "full": _full}


func restore(state: Variant) -> void:
	knocks = int((state as Dictionary).get("knocks", 0))
	_full = {}
	for key: String in (state as Dictionary).get("full", {}):
		_full[key] = float(state.full[key])
		var trap := _traps[int(key)]
		if _digesting(int(key)):
			trap.wide = 0.0
			trap.goal = 0.0
			_place(int(key))


## Shuts one trap. With a fly it stays shut for much longer.
func snap(number: int, fly := false) -> void:
	var trap := _traps[number]
	if trap.goal < 0.5:
		return
	trap.goal = 0.0
	trap.wait = SULK + randf_range(0.0, 5.0)
	if fly:
		_full[str(number)] = Garden.of(self).clock() + MEAL
	sound("greenhouse_trap", trap.handle.position, -6.0, randf_range(0.95, 1.25))
	set_process(true)


func is_shut(number: int) -> bool:
	return _traps[number].wide < 0.05


func _digesting(number: int) -> bool:
	return _full.has(str(number)) and Garden.of(self).clock() < float(_full[str(number)])


func _process(delta: float) -> void:
	_busy = false
	for i: int in _traps.size():
		var trap := _traps[i]
		if trap.goal < 0.5:
			if trap.wide > 0.0:
				trap.wide = move_toward(trap.wide, 0.0, delta * 9.0)
				_place(i)
				_busy = true
			elif not _digesting(i):
				trap.wait -= delta
				_busy = true
				if trap.wait <= 0.0:
					trap.goal = 1.0
					_full.erase(str(i))
		elif trap.wide < 1.0:
			trap.wide = move_toward(trap.wide, 1.0, delta * 0.13)
			_place(i)
			_busy = true
	if not _busy:
		set_process(false)


## Words follow what the player holds. A trap that has finished eating wakes.
func _refresh() -> void:
	if away() > 4.0:
		return
	var fly := Hands.has(self, FLIES)
	for i: int in _traps.size():
		var trap := _traps[i]
		trap.handle.enabled = trap.goal > 0.5
		trap.handle.prompt = "Feed the fly to it" if fly else "Touch"
		if trap.goal < 0.5 and not is_processing() and not _digesting(i):
			set_process(true)


func _use(number: int, player: Player) -> void:
	var fly := Hands.has(self, FLIES)
	if fly:
		Hands.of(player).discard()
	snap(number, fly)
	fact("greenhouse_flytrap")
	_refresh()


func _tap(_player: Player) -> void:
	knocks += 1
	sound("greenhouse_hollow", _giant.position + Vector3(0, 0.4, 0), 2.0, randf_range(0.96, 1.02))
	if knocks == CALL:
		after(2.2, func() -> void:
			sound("greenhouse_phone", _giant.position + Vector3(0, 0.4, 0), -9.0)
			Captions.say(self, "[A phone rings, muffled]", 3.5))


func _place(number: int) -> void:
	var trap := _traps[number]
	var lean := lerpf(PI / 2.0 - 0.02, OPEN, trap.wide)
	for side: int in 2:
		var turned := Basis(Vector3.UP, PI * side) * Basis(Vector3.BACK, lean)
		_lobes.multimesh.set_instance_transform(number * 2 + side, trap.pose * Transform3D(turned, Vector3.ZERO).scaled(Vector3.ONE * trap.size))


## A rosette of winged stalks, one of which carries the trap.
func _plant(kit: GreenhouseFlesh, at: Vector3, number: int) -> void:
	var random := kit.random
	var heading := random.randf_range(-40.0, 40.0) + 180.0 # The first stalk leans to the front.
	var wing: Array[float] = [0.25, 0.55, 0.9, 1.0, 0.3]
	var tip := Transform3D.IDENTITY
	for i: int in 6:
		var length := random.randf_range(0.055, 0.08) if i > 0 else 0.075
		var end := kit.leaf(Flora.aim(at + Vector3(0, 0.012, 0), heading + i * 61.0, 52.0 if i == 0 else random.randf_range(12.0, 35.0)), length, 0.026,
				30.0, Color("5f8f3a"), Color("8cb552"), wing, 14.0, 0.0)
		if i == 0:
			tip = end
		elif i % 2 == 0: # Older traps, shut for good.
			kit.blob(end.origin, Vector3(0.009, 0.012, 0.014), Color("7c8a44"), 4, 6)
	if number % 3 == 0: # In flower.
		var top := at + Vector3(random.randf_range(-0.02, 0.02), 0.24, -0.02)
		kit.stem([at, at.lerp(top, 0.5) + Vector3(0.008, 0, 0), top], 0.0022, 0.0015, Color("86a856"))
		for i: int in 3:
			kit.flower(Flora.aim(top + Vector3(sin(i * 2.1) * 0.018, -0.01 * i, cos(i * 2.1) * 0.018), i * 120.0, 0.0), 5, 0.014, 0.012, 0.8, Color("f4f1e6"))
	var trap := Trap.new()
	trap.size = random.randf_range(0.95, 1.35)
	var along := -tip.basis.z
	along.y = 0.0
	trap.pose = Transform3D(Basis.looking_at(-along.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, 0.5), tip.origin)
	trap.handle = handle("Touch", Vector3(0.1, 0.09, 0.1) , tip.origin + Vector3(0, TOP + 0.02, 0), _use.bind(number))
	_traps.append(trap)


## Half a trap. It lies flat along +X from its hinge on the z axis, red side
## up, with teeth around the edge.
static func _lobe(length: float, reach: float, columns: int, rows: int, teeth: int) -> ArrayMesh:
	var kit := GreenhouseFlesh.new(9)
	var grid: Array[PackedVector3Array] = []
	var paints: Array[Color] = []
	var backs: Array[Color] = []
	for i: int in rows + 1:
		var part := float(i) / rows
		var row := PackedVector3Array()
		for j: int in columns + 1:
			row.append(_lobe_point(length, reach, 1.0 - 2.0 * j / columns, part))
		grid.append(row)
		paints.append(Color(Color("b02a30").lerp(Color("d86a4c"), part * part), 0.0))
		backs.append(Color("6f9a3e").lerp(Color("a9b855"), part))
	kit.sheet(grid, paints, backs)
	for i: int in teeth:
		var u := 1.84 * i / (teeth - 1) - 0.92
		var at := _lobe_point(length, reach, u, 1.0)
		var out := Vector3(1.0, 0, u * 1.1).normalized()
		kit.stem([at - out * reach * 0.03, at + out * reach * 0.2 + Vector3(0, reach * 0.06, 0), at + out * reach * 0.36 + Vector3(0, reach * 0.2, 0)],
				reach * 0.032, reach * 0.006, Color("a9b855"), 4, 0.0, Color("d8c878"))
	return kit.mesh()


static func _lobe_point(length: float, reach: float, u: float, v: float) -> Vector3:
	var edge := reach * pow(1.0 - pow(absf(u), 2.6), 0.55)
	return Vector3(edge * v, -reach * 0.34 * sin(PI * pow(v, 0.8)) * (1.0 - u * u * 0.8), length * u)


## It leans and turns a little differently each time the player comes.
func _raise_giant() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = Garden.of(self).visits * 77 + 5
	_giant = pivot(Vector3(random.randf_range(0.1, 0.22), TOP, random.randf_range(-0.12, -0.07)))
	_giant.rotation = Vector3(random.randf_range(-0.05, 0.08), random.randf_range(-0.7, 0.9), random.randf_range(-0.09, 0.09))
	var kit := GreenhouseFlesh.new(12)
	var wing: Array[float] = [0.35, 0.5, 0.85, 1.0, 0.8, 0.25]
	for i: int in 4:
		kit.leaf(Flora.aim(Vector3(0, 0.01, 0), 45.0 + i * 90.0, 40.0), 0.26, 0.09, 65.0, Color("55853a"), Color("86ad4e"), wing, 16.0, 0.0)
	kit.stem([Vector3(0, -0.01, 0), Vector3(0.012, 0.08, 0), Vector3(0, 0.17, 0), Vector3(0, 0.215, 0)], 0.034, 0.03, Color("55853a"), 10, 0.0, Color("8cae50"))
	kit.blob(Vector3(0, 0.215, 0), Vector3(0.036, 0.03, 0.13), Color("8cae50"), 6, 12)
	part(kit.mesh(), Vector3.ZERO, _giant)
	for side: int in 2:
		var lobe := part(_large, Vector3(0, 0.21, 0), _giant)
		lobe.basis = Basis(Vector3.UP, PI * side) * Basis(Vector3.BACK, PI / 2.0 - 0.012)
	handle("Tap", Vector3(0.24, 0.42, 0.44), Vector3(0, 0.4, 0), _tap, _giant)


## Peat, moss and pebbles.
func _moss(kit: GreenhouseFlesh) -> void:
	for i: int in 90:
		var at := Vector3(kit.random.randf_range(-0.44, 0.44), 0.0, kit.random.randf_range(-0.21, 0.21))
		var size := kit.random.randf_range(0.018, 0.055)
		kit.blob(at, Vector3(size, size * 0.36, size * kit.random.randf_range(0.7, 1.2)), kit.shade(Color("5a7434") if i % 4 else Color("8a7a4c"), 0.2), 4, 9)


func _dish() -> void:
	var kit := Flora.new(3)
	for i: int in 22:
		var turn := i * 2.4
		var far := 0.034 * sqrt(i / 22.0)
		kit.blob(Vector3(sin(turn) * far, 0.02 + kit.vary(0.0, 0.003), cos(turn) * far), Vector3(0.0035, 0.003, 0.006), Color("1c1a20"), 3, 5)
	part(kit.mesh(), Vector3(0.37, TOP + 0.03, 0.12))
	sign_words(Vector3(0.37, TOP + 0.0672, 0.1819), 17.0, [["DRIED FLIES", 0.013, 0.009], ["For staff use", 0.0165, -0.01]], Color("1f3d30"), "serif_bold", "hand")
	sign_words(Vector3(-0.2, TOP - 0.05, 0.283), 0.0, [["Venus flytraps", 0.027, 0.0]])
	sign_words(Vector3(0.21, TOP - 0.05, 0.283), 0.0, [["Kindly do not tease the large one.", 0.0165, 0.0]], CREAM, "serif")
	handle("Take a dried fly", Vector3(0.13, 0.09, 0.15), Vector3(0.37, TOP + 0.05, 0.14), func(player: Player) -> void:
		if Hands.has(self, FLIES):
			return
		var fly := Held.new(FLIES, "Dried fly", Vector3(0.03, 0.02, 0.03))
		var body := Flora.new(2)
		body.blob(Vector3(0, 0.008, 0), Vector3(0.007, 0.006, 0.011), Color("16151a"), 5, 8)
		body.blob(Vector3(0, 0.009, -0.013), Vector3(0.005, 0.005, 0.004), Color("5a1a18"), 4, 8)
		for side: float in [-1.0, 1.0]:
			body.leaf(Flora.aim(Vector3(side * 0.003, 0.013, -0.004), 180.0 + side * 24.0, 8.0), 0.022, 0.009, 0.0, Color("9aa2a4"))
			for leg: int in 3:
				body.stem([Vector3(side * 0.005, 0.006, leg * 0.005 - 0.006), Vector3(side * 0.014, 0.01, leg * 0.007 - 0.008), Vector3(side * 0.018, 0.0, leg * 0.009 - 0.009)], 0.0006, 0.0004, Color("16151a"), 3)
		part(body.mesh(), Vector3.ZERO, fly)
		fly.pose = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.4), Vector3(0.1, -0.12, -0.3))
		fly.mass = 0.05
		Hands.of(player).take(fly)
		_refresh())
