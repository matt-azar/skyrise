extends GreenhouseLiving
## A long planter of things to make tea from. The fourth is only called the
## house blend, though all of it grows on one stem.

const TOP := 0.5
const ORDER: Array[String] = ["mint", "black", "chamomile", "blend"]
const NAMES: Array[String] = ["Mint", "Black tea", "Chamomile", "House blend"]
const LATIN: Array[String] = ["Mentha spicata", "Camellia sinensis", "Matricaria", "Ask Ivy"]

static var _meshes: Array[ArrayMesh] = []


## Grows what all copies share. See FloorManager._read.
func prepare() -> void:
	if _meshes.is_empty():
		_meshes = [_mint(), _black(), _chamomile(), _blend()]


func _ready() -> void:
	prepare()
	for i: int in ORDER.size():
		var x := -0.6 + i * 0.4
		var bush := part(_meshes[i], Vector3(x, TOP, 0))
		bush.scale = Vector3(1.3, 1.15, 1.3)
		words(NAMES[i], 0.032, Vector3(x, 0.328, 0.2612), CREAM, "serif_bold")
		words(LATIN[i], 0.018, Vector3(x, 0.293, 0.2612), CREAM, "serif")
		handle("Pick chamomile" if i == 2 else "Pick " + (NAMES[i].to_lower() + " leaves" if i < 3 else "some house blend"), Vector3(0.38, 0.5, 0.5),
				Vector3(x, TOP + 0.24, 0.0), _pick.bind(ORDER[i], bush))


func _pick(player: Player, kind: String, bush: Node3D) -> void:
	sound("greenhouse_pick", bush.position + Vector3(0, 0.2, 0), -8.0, randf_range(0.95, 1.1))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(bush, "rotation:x", 0.05, 0.12)
	tween.tween_property(bush, "rotation:x", -0.03, 0.18)
	tween.tween_property(bush, "rotation:x", 0.0, 0.3)
	if GreenhouseTea.is_tea(Hands.carried(self)):
		Hands.of(player).discard()
	Hands.of(player).take(GreenhouseTea.leaves(kind))
	fact("greenhouse_tea_" + kind)


static func _mint() -> ArrayMesh:
	var kit := Flora.new(11)
	for i: int in 24:
		var at := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 0.135 * sqrt(i / 24.0)
		var top := at + Vector3(at.x * 0.45 + kit.vary(0, 0.03), kit.vary(0.27, 0.07), at.z * 0.45 + kit.vary(0, 0.03))
		kit.stem([at, at.lerp(top, 0.5) + Vector3(0.006, 0, 0), top], 0.0035, 0.002, Color("7a5560"), 4, 0.3, Color("6c9458"))
		for pair: int in 6:
			var part := (pair + 1) / 6.0
			for side: int in 2:
				kit.leaf(Flora.aim(at.lerp(top, part), pair * 90.0 + side * 180.0 + i * 31.0, 28.0 + part * 20.0), lerpf(0.062, 0.03, part), lerpf(0.042, 0.02, part), 42.0,
						kit.shade(Color("4f8f4c"), 0.14), Color("8fc06c"), [0.35, 1.0, 0.0], 14.0, 0.5 + part)
	return kit.mesh(Flora.material(0.3))


static func _black() -> ArrayMesh:
	var kit := Flora.new(12)
	for i: int in 16:
		var turn := i * 2.4
		var spread := 0.05 + 0.07 * sqrt(i / 16.0)
		var clump := Vector3(0.045, 0, 0.07) * (1.0 if i % 2 else -1.0)
		var at := clump + Vector3(sin(turn), 0, cos(turn)) * 0.02
		var top := clump + Vector3(sin(turn) * spread, kit.vary(0.36, 0.06) - spread * 0.7, cos(turn) * spread)
		kit.stem([at, at.lerp(top, 0.5) + Vector3(0, 0.03, 0), top], 0.006, 0.003, Color("6b5238"), 5)
		for j: int in 11:
			var part := 0.18 + 0.82 * (j + 1) / 11.0
			kit.leaf(Flora.aim(at.lerp(top, part) + Vector3(0, 0.02, 0), j * 137.0 + i * 50.0, 30.0 + part * 28.0), kit.vary(0.078, 0.012), 0.034, 32.0,
					kit.shade(Color("24502f"), 0.12) if j < 9 else Color("7fae4c"), Color(0, 0, 0, 0), [0.25, 1.0, 0.75, 0.0], 20.0, 0.5)
		if i % 4 == 1:
			kit.flower(Flora.aim(top + Vector3(0, 0.015, 0.02), turn * 57.0, -20.0), 6, 0.025, 0.026, 0.75, Color("f7f3e8"), Color("e9b93e"))
	return kit.mesh(Flora.material(0.65))


static func _chamomile() -> ArrayMesh:
	var kit := Flora.new(13)
	for i: int in 26:
		var at := Vector3(kit.vary(0, 0.13), 0, kit.vary(0, 0.14))
		var top := at + Vector3(at.x * 0.4 + kit.vary(0, 0.03), kit.vary(0.3, 0.08), at.z * 0.4 + kit.vary(0, 0.03))
		kit.stem([at, at.lerp(top, 0.5) + Vector3(-0.008, 0, 0), top], 0.0022, 0.0014, Color("7fa05a"), 3, 0.8)
		for j: int in 7:
			kit.leaf(Flora.aim(at.lerp(top, 0.1 + j * 0.1), j * 137.0, 35.0), 0.055, 0.0035, 30.0, Color("7fa45c"), Color("a3c078"), [1.0, 0.0], 0.0, 0.7)
			kit.leaf(Flora.aim(at.lerp(top, 0.13 + j * 0.1), j * 137.0 + 50.0, 45.0), 0.04, 0.003, 30.0, Color("8bb068"), Color("a3c078"), [1.0, 0.0], 0.0, 0.7)
		var face := Flora.aim(top, i * 77.0, kit.vary(0.0, 22.0))
		for petal: int in 11:
			var turned := face * Transform3D(Basis(Vector3.UP, petal * TAU / 11.0) * Basis(Vector3.RIGHT, 0.1), Vector3.ZERO)
			kit.leaf(turned, 0.019, 0.0085, 32.0, Color("f6f2e6"), Color("fffdf6"), [0.6, 1.0, 0.5], 6.0, 0.8)
		kit.blob(top + Vector3(0, 0.003, 0), Vector3(0.0075, 0.0075, 0.0075), Color("e9b832"), 3, 7, 0.8)
	return kit.mesh(Flora.material(0.25))


static func _blend() -> ArrayMesh:
	var kit := Flora.new(14)
	for i: int in 13:
		var turn := i * 2.4
		var spread := 0.15 * sqrt((i + 0.5) / 13.0)
		var top := Vector3(sin(turn) * spread, 0.42 - spread * 1.3, cos(turn) * spread)
		var path: Array[Vector3] = [Vector3(top.x * 0.3, 0, top.z * 0.3), Vector3(top.x * 0.5, top.y * 0.55, top.z * 0.5), top, top + Vector3(top.x * 0.3, -0.03, top.z * 0.3)]
		kit.stem(path, 0.0045, 0.002, Color("3c2f48"), 5, 0.5)
		for j: int in 9:
			var part := (j + 1) / 9.0
			var at := path[0].lerp(path[1], part * 2.0) if part < 0.5 else path[1].lerp(path[2], part * 2.0 - 1.0)
			kit.leaf(Flora.aim(at, j * 137.0 + i * 20.0, 25.0), kit.vary(0.07, 0.012), 0.055, 55.0, kit.shade(Color("6f6a92"), 0.1), Color("b9b2cf"), [0.6, 1.0, 0.45, 0.0], 18.0, 0.7)
		for j: int in 4:
			kit.blob(path[3] + Vector3(kit.vary(0, 0.012), -0.008 * j, kit.vary(0, 0.012)), Vector3.ONE * 0.007, Color("1d1626") if j % 2 else Color("c9b0e6"), 4, 6)
	return kit.mesh(Flora.material(0.4, 0.05))
