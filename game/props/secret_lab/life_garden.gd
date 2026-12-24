class_name LabLifeGarden
extends LabLife
## Six pots on a bench under lamps, four packets of seeds and a watering can. What
## grows here grows, and turns toward the visitor, only while nobody looks.

const POTS := 6
const TOP := 0.9
const STEP := 0.4
const STAGES := 5
const LOOK := 0.4 # Seconds between looks.
const PATIENCE := 3.0 # Seconds unwatched for the next stage.
const PACKETS := Vector3(-1.2, 1.42, -0.27)
const CAN := Vector3(1.38, TOP, 0.1)
const NAMES: Array[String] = ["sunflower", "sweet pea", "something from the ramp", "something from the seat"]
const GROWN: Array[String] = [
	"A sunflower. It has decided that you are the sun.", "Sweet pea. It climbs toward whoever is nearest.",
	"Seven petals, seven leaves, seven of everything.", "Three dark seeds in the middle, close together. It was facing the other way.",
]

## For each pot: [kind of seed or -1, stage, how wet from 0 to 1, which way it faces].
var pots: Array[Array] = []

var _plants: Array[Node3D] = []
var _soil: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _unseen: Array[float] = []
var _can: Node3D
var _noticed := false
var _stream: GPUParticles3D

static var _grown: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	remember()
	for i: int in POTS:
		var at := _pot_at(i)
		part(_pot_mesh(), at)
		_soil.append(cylinder(0.082, 0.006, at + Vector3(0, 0.128, 0), "#4a3426 r1.0"))
		_plants.append(pivot(at + Vector3(0, 0.13, 0)))
		_unseen.append(0.0)
		pots.append([-1, 0, 0.0, 0.0])
		_handles.append(handle("", Vector3(0.24, 0.32, 0.26), at + Vector3(0, 0.16, 0), func(player: Player) -> void: _use(player, i)))
	for i: int in 4:
		var packet := part(card(Vector2(0.125, 0.1), Rect2(i / 4.0, 0.75, 0.25, 0.25), paper("labels.webp"), true), PACKETS + Vector3(i * 0.16, 0.0, 0))
		packet.rotation.x = -0.2
		packet.visibility_range_end = 0.0
		handle("Take seeds: packet %d" % (i + 1), Vector3(0.14, 0.13, 0.1), PACKETS + Vector3(i * 0.16, 0, 0.02), func(player: Player) -> void: _take_seeds(player, i))
	_can = pivot(CAN)
	part(_can_mesh(), Vector3.ZERO, _can)
	handle("Take the watering can", Vector3(0.3, 0.26, 0.24), CAN + Vector3(0, 0.12, 0), _take_can)
	_stream = Ironwork.puffs(self, Vector3.ZERO, 26, 0.45, 0.012, Color(0.75, 0.87, 0.95, 0.8))
	pots[1] = [3, 2, 0.6, 1.2] # Somebody has begun.
	pots[4] = [0, 1, 0.0, 0.0]
	for i: int in POTS:
		_draw(i)
	every(LOOK, _look_away)


static func _pot_at(i: int) -> Vector3:
	return Vector3(-1.05 + i * STEP, TOP, 0.12)


static func _pot_mesh() -> ArrayMesh:
	const KEY := "lab life pot"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	return Ironwork.join([[Ironwork.spun([Vector2(0, 0.004), Vector2(0.062, 0), Vector2(0.066, 0.004), Vector2(0.085, 0.11), Vector2(0.094, 0.112), Vector2(0.096, 0.14), Vector2(0.09, 0.143), Vector2(0.086, 0.13)], "#a8644a r0.9", 22), Vector3.ZERO],
			[Ironwork.spun([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.104, 0.014), Vector2(0.1, 0.015), Vector2(0.088, 0.004), Vector2(0, 0.004)], "#a8644a r0.9", 22), Vector3.ZERO],
			[Ironwork.box(Vector3(0.05, 0.035, 0.002), 0.0, "#e6dfc9 r0.9"), Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.07, 0.081))]], KEY)


static func _can_mesh() -> ArrayMesh:
	const KEY := "lab life can"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var tin := "#31506b r0.4 m0.2"
	return Ironwork.join([[Ironwork.spun([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.006), Vector2(0.07, 0.14), Vector2(0.06, 0.15), Vector2(0.056, 0.15), Vector2(0.066, 0.135), Vector2(0, 0.12)], tin, 22), Vector3.ZERO],
			[Shapes.tube(PackedVector3Array([Vector3(-0.06, 0.03, 0), Vector3(-0.12, 0.09, 0), Vector3(-0.17, 0.17, 0)]), 0.011, Blocks.material(tin), 9), Vector3.ZERO],
			[Ironwork.spun([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.03, 0.03), Vector2(0, 0.034)], tin, 14), Transform3D(Basis(Vector3.BACK, 0.55), Vector3(-0.168, 0.165, 0))],
			[Shapes.tube(PackedVector3Array([Vector3(0.066, 0.03, 0), Vector3(0.125, 0.05, 0), Vector3(0.135, 0.11, 0), Vector3(0.1, 0.17, 0), Vector3(0.02, 0.19, 0), Vector3(-0.04, 0.15, 0)]), 0.007, Blocks.material(tin), 8), Vector3.ZERO]], KEY)


func capture() -> Variant:
	return {"pots": pots, "noticed": _noticed}


func restore(state: Variant) -> void:
	var saved: Array = (state as Dictionary).get("pots", [])
	_noticed = bool((state as Dictionary).get("noticed", false))
	for i: int in mini(saved.size(), POTS):
		pots[i] = [int(saved[i][0]), mini(int(saved[i][1]) + (1 if int(saved[i][0]) >= 0 and float(saved[i][2]) > 0.0 else 0), STAGES - 1), float(saved[i][2]), float(saved[i][3])]
		_draw(i)


func _take_seeds(player: Player, kind: int) -> void:
	var held := Held.new("seeds:%d" % kind, "Seeds, packet %d" % (kind + 1), Vector3(0.12, 0.02, 0.1))
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.3, -0.2, 0)), Vector3(0.17, -0.18, -0.4))
	var face := MeshInstance3D.new()
	face.mesh = card(Vector2(0.125, 0.1), Rect2(kind / 4.0, 0.75, 0.25, 0.25), paper("labels.webp"), true)
	held.add_child(face)
	held.data["kind"] = kind
	Hands.of(player).take(held)
	noise("lab_life_packet", PACKETS, -10.0)


func _take_can(player: Player) -> void:
	if Hands.has(self, "lab_life_can"):
		Hands.of(player).discard()
		_can.show()
		return
	var held := Held.new(&"lab_life_can", "Watering can", Vector3(0.2, 0.2, 0.16))
	held.pose = Transform3D(Basis(Vector3.UP, -1.1), Vector3(0.22, -0.34, -0.5))
	var mesh := MeshInstance3D.new()
	mesh.mesh = _can_mesh()
	held.add_child(mesh)
	Hands.of(player).take(held)
	_can.hide()
	sound("lab_life_can", CAN, -12.0, 0.8)


func _use(player: Player, i: int) -> void:
	var held := Hands.carried(self)
	var pot := pots[i]
	if held != null and String(held.id).begins_with("seeds:"):
		if int(pot[0]) >= 0:
			say("There is something in there already. It would mind.")
			return
		pots[i] = [int(held.data["kind"]), 0, pot[2], 0.0]
		_unseen[i] = 0.0
		noise("lab_life_dig", _pot_at(i), -7.0)
		say("One seed of %s. Water it, and then don't stare." % NAMES[int(held.data["kind"])], 4.0)
	elif Hands.has(self, "lab_life_can"):
		pot[2] = 1.0
		noise("lab_life_pour_wet", _pot_at(i), -6.0, 1.2)
		_stream.position = _pot_at(i) + Vector3(0, 0.36, 0.05)
		_stream.emitting = true
		after(0.9, func() -> void: _stream.emitting = false)
	elif int(pot[0]) < 0:
		say("Earth, and nothing in it. The seeds are at the back of the bench.")
		return
	elif int(pot[1]) >= STAGES - 1:
		say(GROWN[int(pot[0])], 5.0)
	elif float(pot[2]) <= 0.0:
		say("Dry. It is waiting for water.")
	else:
		say("It is not going to do it while you watch.")
	_draw(i)


func _look_away() -> void:
	if away() > 13.0:
		return
	var player := visitor()
	for i: int in POTS:
		var pot := pots[i]
		if int(pot[0]) < 0:
			continue
		if is_seen(_pot_at(i) + Vector3(0, 0.2, 0)):
			_unseen[i] = 0.0
			if _noticed == false and int(pot[1]) >= 2 and away() < 2.4 and float(pot[3]) != 0.0 and float(pot[2]) > 0.0:
				_noticed = true
				say("It was facing the wall before.", 4.0)
			continue
		_unseen[i] += LOOK
		if _unseen[i] < 1.0:
			continue
		var local := to_local(player.global_position) - _pot_at(i)
		pot[3] = atan2(local.x, local.z)
		_plants[i].rotation.y = pot[3]
		if float(pot[2]) > 0.0 and int(pot[1]) < STAGES - 1 and _unseen[i] >= PATIENCE:
			_unseen[i] = 0.0
			pot[1] = int(pot[1]) + 1
			pot[2] = maxf(float(pot[2]) - 0.21, 0.05)
			_draw(i)


func _draw(i: int) -> void:
	var pot := pots[i]
	for old: Node in _plants[i].get_children():
		old.queue_free()
	_plants[i].rotation.y = float(pot[3])
	_soil[i].set_surface_override_material(0, Blocks.material("#2c1e15 r0.7" if float(pot[2]) > 0.0 else "#5a4433 r1.0"))
	var held_seeds := int(pot[0]) < 0
	_handles[i].prompt = "Plant pot %d" % (i + 1) if held_seeds else NAMES[int(pot[0])].capitalize().replace("The", "the").replace("From", "from")
	if held_seeds or int(pot[1]) == 0:
		if not held_seeds:
			_handles[i].prompt = "Look at pot %d" % (i + 1)
			part(Shapes.sphere(Vector3(0.05, 0.016, 0.05), Blocks.material("#3a281c r1.0"), 10), Vector3.ZERO, _plants[i])
		return
	_handles[i].prompt = "Look at the " + NAMES[int(pot[0])].trim_prefix("something ").replace("from the", "plant from the")
	part(grown(int(pot[0]), int(pot[1])), Vector3.ZERO, _plants[i])


## A plant of one kind at one stage, facing +Z.
static func grown(kind: int, stage: int) -> ArrayMesh:
	var key := kind * 10 + stage
	if _grown.has(key):
		return _grown[key]
	var plant := Flora.new(31 + kind)
	var part_ := stage / float(STAGES - 1)
	var tall := lerpf(0.05, [0.42, 0.4, 0.3, 0.36][kind], part_)
	var green: Color = [Color("5f8a3a"), Color("6f9a56"), Color("4f7f6a"), Color("6d6a86")][kind]
	var top := Vector3(0, tall, 0.05 * part_)
	var stalk: Array[Vector3] = [Vector3.ZERO, Vector3(0.004, tall * 0.35, -0.012 * part_), Vector3(-0.003, tall * 0.7, 0.004), top]
	plant.stem(stalk, 0.005 + 0.004 * part_, 0.004, green, 7, 0.2)
	var leaves := [2, 3, 5, 7, 7][stage] as int
	for i: int in leaves:
		var up := (i + 1.0) / (leaves + 1.0)
		var size := lerpf(0.05, 0.13, part_) * (1.1 - up * 0.45)
		var from := Vector3(0, tall * up, 0)
		match kind:
			0:
				plant.leaf(Flora.aim(from, i * 137.0, 25.0), size, size * 0.72, 55.0, plant.shade(green), Color(0, 0, 0, 0), [0.2, 0.95, 1.0, 0.6, 0.0])
			1:
				for side: float in [-70.0, 70.0]:
					plant.leaf(Flora.aim(from, i * 90.0 + side, 20.0), size * 0.55, size * 0.36, 30.0, plant.shade(green))
			2:
				plant.frond(Flora.aim(from * 0.5, i * 360.0 / 7.0, 48.0), size * 1.5, 80.0, 7, 0.024, 0.008, plant.shade(green), 60.0, 10.0, 0.002)
			_:
				plant.leaf(Flora.aim(from * 0.7, i * 137.0, 58.0), size * 1.15, size * 0.22, -35.0, plant.shade(green), Color("9d93c4"), [0.6, 1.0, 0.8, 0.0], 30.0)
	if stage >= 3:
		var open := 0.35 if stage == 3 else 1.0
		var face := Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.22), top)
		match kind:
			0:
				plant.flower(face, 17, 0.07, 0.022, open, Color("e8b83a"), Color("4a3322"))
				plant.blob(top + Vector3(0, 0, 0.004), Vector3(0.034, 0.034, 0.01), Color("4a3322"), 5, 14)
			1:
				for i: int in 5:
					var at := stalk[1].lerp(top, i / 4.0) + Vector3(plant.vary(0, 0.03), 0, 0.02)
					plant.flower(Transform3D(face.basis, at), 5, 0.03, 0.026, open, Color("c98aa6"), Color("f2e2d0"))
			2:
				plant.flower(face, 7, 0.05, 0.026, open, Color("cfe0b4"), Color("7a8a5a"))
			_:
				plant.flower(face, 11, 0.062, 0.03, open, Color("b3a4dc"), Color("efe6d4"))
				plant.blob(top + Vector3(0, 0, 0.004), Vector3(0.026, 0.026, 0.008), Color("efe6d4"), 5, 14)
				for spot: Vector2 in [Vector2(-0.0125, -0.003), Vector2(0, 0.006), Vector2(0.0125, -0.003)]:
					plant.blob(top + Vector3(spot.x, spot.y, 0.012), Vector3(0.0056, 0.0062, 0.004), Color("17121c"), 4, 8)
	_grown[key] = plant.mesh(Flora.material(0.35, 0.0, 0.4))
	return _grown[key]
