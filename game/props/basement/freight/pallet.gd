class_name FreightPallet
extends Prop
## A loaded pallet that the forklift can move and stack. It rests on the floor, a
## rack, the scale or another pallet, wherever it was let down.

const GROUP := &"freight_pallets"
const SIDE := 1.1
const DECK := 0.14
const WOOD := "#a98a5e"
const LOADS: Dictionary[String, Dictionary] = {
	"crates": {"tall": 1.0, "pounds": 840, "flat": true},
	"crate": {"tall": 0.94, "pounds": 1130, "flat": true},
	"drums": {"tall": 0.9, "pounds": 1560, "flat": true},
	"sacks": {"tall": 0.72, "pounds": 1200, "flat": true},
	"cartons": {"tall": 1.12, "pounds": 390, "flat": true},
	"tarp": {"tall": 1.16, "pounds": 717, "flat": false},
	"reels": {"tall": 0.66, "pounds": 980, "flat": true},
	"none": {"tall": 0.0, "pounds": 42, "flat": true},
}

@export var cargo := "crates"
## Stenciled on the side.
@export var number := 100

static var _meshes: Dictionary[String, ArrayMesh] = {}


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	if not _meshes.has(cargo):
		var made := FreightMesh.new()
		_build(made)
		made.look(0.0, 0.8)
		for side: int in 4:
			made.box(Vector3(0.2, 0.085, 0.004), Vector3(0.3, 0.085, 0.553).rotated(Vector3.UP, side * PI / 2.0), "#e2d9c0", Vector3(0, side * 90.0, 0))
		_meshes[cargo] = made.mesh()
	part(_meshes[cargo], Vector3.ZERO)
	Blocks.add_shape(self, "Deck", Vector3(SIDE, DECK, SIDE), Vector3(0, DECK / 2.0, 0))
	if tall() > DECK:
		Blocks.add_shape(self, "Load", Vector3(1.04, tall() - DECK, 1.04), Vector3(0, (tall() + DECK) / 2.0, 0))
	for side: int in 4:
		var plate := pivot(Vector3.ZERO)
		plate.rotation.y = side * PI / 2.0
		var label := words(str(number), 0.085, Vector3(0.3, 0.1275, 0.557), Color("25211c"), "sign", plate)
		label.visibility_range_end = 10.0


func tall() -> float:
	return DECK + float(LOADS[cargo].tall)


func pounds() -> int:
	return int(LOADS[cargo].pounds) + number % 37


func capture() -> Variant:
	return [position.x, position.y, position.z, rotation.y]


func restore(state: Variant) -> void:
	position = Vector3(state[0], state[1], state[2])
	rotation.y = state[3]


## Every pallet that stands on this one, and on those.
func riders() -> Array[FreightPallet]:
	var found: Array[FreightPallet] = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var other := node as FreightPallet
		if other == self or absf(other.global_position.y - global_position.y - tall()) > 0.03:
			continue
		var away := to_local(other.global_position)
		if absf(away.x) < SIDE * 0.6 and absf(away.z) < SIDE * 0.6:
			found.append(other)
			found.append_array(other.riders())
	return found


func _build(m: FreightMesh) -> void:
	m.look(0.0, 0.85)
	for x: float in [-0.5, 0.0, 0.5]:
		m.box(Vector3(0.09, 0.1, SIDE), Vector3(x, 0.018, 0), "#8d7048")
	for z: float in [-0.5, 0.0, 0.5]:
		m.box(Vector3(SIDE, 0.018, 0.1), Vector3(0, 0, z), WOOD)
	for i: int in 7:
		m.box(Vector3(SIDE, 0.02, 0.12), Vector3(0, 0.118, -0.49 + i * 0.1633), WOOD if i % 3 else "#987a50")
	var top := DECK
	match cargo:
		"crates":
			for i: int in 4:
				_crate(m, Vector3(0.5, 0.48, 0.5), Vector3(-0.26 + 0.52 * (i % 2), top, -0.26 + 0.52 * (i / 2)), i)
				_crate(m, Vector3(0.5, 0.48, 0.5), Vector3(-0.26 + 0.52 * (i % 2), top + 0.5, -0.26 + 0.52 * (i / 2)), i + 1)
		"crate":
			_crate(m, Vector3(1.03, 0.93, 1.03), Vector3(0, top, 0), 1)
		"drums":
			for i: int in 4:
				var at := Vector3(-0.265 + 0.53 * (i % 2), top, -0.265 + 0.53 * (i / 2))
				var paint: String = ["#35566a", "#35566a", "#7c3a2c", "#35566a"][i]
				m.look(0.2, 0.45).cyl(0.255, 0.88, at, paint, Vector3.ZERO, 18)
				for y: float in [0.0, 0.28, 0.58, 0.865]:
					m.cyl(0.264, 0.022, at + Vector3(0, y, 0), paint, Vector3.ZERO, 18)
				m.look(0.7, 0.4).cyl(0.03, 0.02, at + Vector3(0.12, 0.88, 0.08), "#a9abad", Vector3.ZERO, 8)
		"sacks":
			for row: int in 4:
				for i: int in 2:
					var side := i * 0.51 - 0.255
					var long := row % 2 == 0
					m.look(0.0, 0.95).ball(Vector3(1.03, 0.23, 0.56) if long else Vector3(0.56, 0.23, 1.03),
							Vector3(0, top - 0.02 + row * 0.175, side) if long else Vector3(side, top - 0.02 + row * 0.175, 0), ["#b9a578", "#ae9a6c", "#c0ac80"][(row + i) % 3], Vector3.ZERO, 12)
		"cartons":
			for row: int in 3:
				for i: int in 6:
					var size := Vector3(0.5, 0.36, 0.33)
					var at := Vector3(-0.26 + 0.52 * (i % 2), top + row * 0.372, -0.35 + 0.35 * (i / 2))
					m.look(0.0, 0.9).box(size, at, ["#9a7a52", "#a38259", "#91724c"][(i + row) % 3])
					m.box(Vector3(size.x + 0.002, 0.004, 0.05), at + Vector3(0, size.y - 0.003, 0), "#b89a68")
					for side: float in [-1.0, 1.0]:
						m.box(Vector3(0.13, 0.08, 0.003), at + Vector3(0.09, 0.18, side * size.z / 2.0), "#e0d8c0").box(Vector3(0.003, 0.08, 0.12), at + Vector3(side * size.x / 2.0, 0.18, 0.05), "#e0d8c0")
		"tarp": # Whatever it is, it is not square.
			m.look(0.0, 0.8).prism([[-0.52, 0.0], [0.52, 0.0], [0.46, 0.55], [0.2, 0.72], [0.12, 1.12], [-0.12, 1.15], [-0.22, 0.8], [-0.47, 0.6]], 0.72, Vector3(0, top, 0), "#4f5a45")
			m.prism([[-0.52, 0.0], [0.52, 0.0], [0.42, 0.4], [-0.42, 0.45]], 1.02, Vector3(0, top, 0), "#48523f")
			for z: float in [-0.25, 0.22]:
				m.tube([Vector3(-0.53, top + 0.02, z), Vector3(-0.48, top + 0.62, z), Vector3(-0.23, top + 0.82, z), Vector3(-0.12, top + 1.16, z), Vector3(0.13, top + 1.13, z), Vector3(0.21, top + 0.73, z), Vector3(0.47, top + 0.56, z), Vector3(0.53, top + 0.02, z)], 0.008, "#c9b98a", 4)
		"reels":
			for i: int in 2:
				var at := Vector3(-0.27 + 0.54 * i, top + 0.33, 0)
				for z: float in [-0.42, 0.42]:
					m.look(0.0, 0.8).cyl(0.255, 0.05, at + Vector3(0, -0.025, z), "#a47a4a", Vector3(90, 0, 0), 18)
				m.look(0.4, 0.4).cyl(0.2, 0.8, at + Vector3(0, -0.4, 0), "#8a5a34", Vector3(90, 0, 0), 16)
			m.look(0.0, 0.8).box(Vector3(1.04, 0.09, 0.1), Vector3(0, top, 0.42), WOOD).box(Vector3(1.04, 0.09, 0.1), Vector3(0, top, -0.42), WOOD)


func _crate(m: FreightMesh, size: Vector3, at: Vector3, shade: int) -> void:
	FreightPallet.crate(m, size, at, shade)


## A wooden crate with battens, also used elsewhere.
static func crate(m: FreightMesh, size: Vector3, at: Vector3, shade := 0, lid := true) -> void:
	var board: String = ["#a07c4e", "#96744a", "#a98456"][shade % 3]
	var batten := "#84643c"
	var thick := minf(size.x, size.y) * 0.1
	m.look(0.0, 0.85).box(size - Vector3(0.03, 0.0 if lid else 0.03, 0.03), at, board)
	for side: float in [-1.0, 1.0]:
		for y: float in [0.0, size.y - thick]:
			m.box(Vector3(size.x, thick, 0.02), at + Vector3(0, y, side * (size.z / 2.0 - 0.008)), batten)
			m.box(Vector3(0.02, thick, size.z), at + Vector3(side * (size.x / 2.0 - 0.008), y, 0), batten)
		for end: float in [-1.0, 1.0]:
			m.box(Vector3(thick, size.y, 0.02), at + Vector3(end * (size.x - thick) / 2.0, 0, side * (size.z / 2.0 - 0.009)), batten)
			m.box(Vector3(0.02, size.y, thick), at + Vector3(side * (size.x / 2.0 - 0.009), 0, end * (size.z - thick) / 2.0), batten)
