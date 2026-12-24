class_name ShopPlush
extends Held
## A soft toy to carry about and squeeze.

const KINDS: Dictionary[String, String] = {"octopus": "Plush octopus", "angler": "Plush anglerfish", "ray": "Plush ray", "whale": "Plush whale"}

const SIZE := 1.35 # They are drawn small and made big.

static var _made: Dictionary[String, ArrayMesh] = {}

var _toy: MeshInstance3D


func _init(kind := "octopus") -> void:
	super(StringName("plush:" + kind), KINDS[kind], Vector3(0.3, 0.22, 0.28))
	data = {"price": 12}
	pose = Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.2, -0.34, -0.55))
	verb = "Squeeze"
	on_use = _squeeze
	_toy = MeshInstance3D.new()
	_toy.mesh = shape(kind)
	_toy.scale = Vector3.ONE * SIZE
	add_child(_toy)


func _squeeze(player: Player) -> void:
	Sounds.play(player.camera, "aquarium_squeak", Vector3(0.1, -0.2, -0.4), -8.0, {&"plush:octopus": 1.0, &"plush:angler": 0.78, &"plush:ray": 1.15, &"plush:whale": 0.5}[id])
	var squash := create_tween()
	squash.tween_property(_toy, "scale", Vector3(1.18, 0.62, 1.12) * SIZE, 0.09)
	squash.tween_property(_toy, "scale", Vector3.ONE * SIZE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


static func shape(kind: String) -> ArrayMesh:
	if not _made.has(kind):
		var mesh := ShopMesh.rough(0.64)
		match kind:
			"octopus":
				_octopus(mesh)
			"angler":
				_angler(mesh)
			"ray":
				_ray(mesh)
			"whale":
				_whale(mesh)
		_made[kind] = mesh.commit(ShopMesh.finish(0.95))
	return _made[kind]


static func _eye(mesh: ShopMesh, at: Vector3, size: float) -> void:
	mesh.ball(Vector3(size, size, size * 0.5), at, Color("f4efe2"), Vector3.ZERO, 10)
	mesh.ball(Vector3(size, size, size * 0.5) * 0.55, at + Vector3(0, 0, size * 0.17), Color("16181a"), Vector3.ZERO, 8)


static func _octopus(mesh: ShopMesh) -> void:
	var skin := Color("d0694a")
	mesh.ball(Vector3(0.13, 0.135, 0.13), Vector3(0, 0.1, -0.01), skin, Vector3(-0.15, 0, 0), 18)
	for i: int in 8:
		var way := Vector3(sin(TAU * (i + 0.5) / 8.0), 0, cos(TAU * (i + 0.5) / 8.0))
		var path: Array[Vector3] = [way * 0.02 + Vector3(0, 0.05, 0), way * 0.06 + Vector3(0, 0.026, 0), way * 0.095 + Vector3(0, 0.014, 0), way * 0.112 + Vector3(0, 0.026, 0), way * 0.1 + Vector3(0, 0.037, 0)]
		mesh.limb(path, [Vector2.ONE * 0.028, Vector2.ONE * 0.022, Vector2.ONE * 0.0145, Vector2.ONE * 0.011, Vector2.ONE * 0.004] as Array[Vector2], skin, 7, Vector3.ZERO, Color("efa988"))
	for side: float in [-1.0, 1.0]:
		_eye(mesh, Vector3(side * 0.028, 0.09, 0.052), 0.03)
	mesh.rod([Vector3(-0.012, 0.068, 0.056), Vector3(0, 0.063, 0.058), Vector3(0.012, 0.068, 0.056)], 0.0018, Color("5a2418"), 4)


static func _angler(mesh: ShopMesh) -> void:
	var skin := Color("4c4458")
	mesh.ball(Vector3(0.14, 0.135, 0.17), Vector3(0, 0.07, -0.01), skin, Vector3.ZERO, 18)
	mesh.ball(Vector3(0.105, 0.062, 0.05), Vector3(0, 0.055, 0.056), Color("1c1520"), Vector3.ZERO, 14)
	for i: int in 5:
		var x := -0.036 + i * 0.018
		for up: float in [-1.0, 1.0]:
			mesh.turned([Vector2(0.006, 0), Vector2(0.0, 0.017)], Vector3(x, 0.055 - up * 0.024, 0.076 - absf(x) * 0.35), Color("f4efe2"), 5, Vector3(0.0, 0, 0.0 if up > 0 else PI))
	for side: float in [-1.0, 1.0]:
		_eye(mesh, Vector3(side * 0.036, 0.106, 0.05), 0.024)
		mesh.ball(Vector3(0.05, 0.012, 0.04), Vector3(side * 0.082, 0.05, -0.02), Color("6d6380"), Vector3(0, 0, side * -0.5), 8)
	mesh.limb([Vector3(0, 0.07, -0.08), Vector3(0, 0.075, -0.105), Vector3(0, 0.08, -0.13)], [Vector2(0.012, 0.02), Vector2(0.007, 0.035), Vector2(0.004, 0.05)] as Array[Vector2], Color("6d6380"), 8, Vector3.RIGHT)
	mesh.rod([Vector3(0, 0.13, 0.01), Vector3(0, 0.165, 0.035), Vector3(0, 0.17, 0.075), Vector3(0, 0.15, 0.1)], 0.0045, skin, 6)
	mesh.ball(Vector3.ONE * 0.026, Vector3(0, 0.143, 0.104), Color("c9ffe4"), Vector3.ZERO, 10)


static func _ray(mesh: ShopMesh) -> void:
	var skin := Color("5d8794")
	var path: Array[Vector3] = [Vector3(-0.145, 0.05, -0.03), Vector3(-0.11, 0.042, -0.02), Vector3(-0.06, 0.03, 0.0), Vector3(0, 0.032, 0.005), Vector3(0.06, 0.03, 0.0), Vector3(0.11, 0.042, -0.02), Vector3(0.145, 0.05, -0.03)]
	mesh.limb(path, [Vector2(0.006, 0.004), Vector2(0.032, 0.01), Vector2(0.066, 0.021), Vector2(0.088, 0.031), Vector2(0.066, 0.021), Vector2(0.032, 0.01), Vector2(0.006, 0.004)] as Array[Vector2], skin, 14, Vector3(0, 0, 1))
	mesh.ball(Vector3(0.1, 0.02, 0.12), Vector3(0, 0.012, 0.012), Color("e8e4d4"), Vector3.ZERO, 12)
	mesh.limb([Vector3(0, 0.034, -0.07), Vector3(0.01, 0.04, -0.12), Vector3(0.03, 0.05, -0.16)], [Vector2.ONE * 0.011, Vector2.ONE * 0.007, Vector2.ONE * 0.003] as Array[Vector2], skin, 6)
	for side: float in [-1.0, 1.0]:
		mesh.ball(Vector3(0.03, 0.026, 0.03), Vector3(side * 0.028, 0.055, 0.058), skin, Vector3.ZERO, 8)
		_eye(mesh, Vector3(side * 0.028, 0.058, 0.072), 0.018)
	for i: int in 6:
		mesh.ball(Vector3(0.012, 0.004, 0.012), Vector3((i % 3 - 1) * 0.035, 0.0605 - absf(i % 3 - 1) * 0.006, -0.01 - (i / 3) * 0.032), Color("d9e6e2"), Vector3.ZERO, 6)


static func _whale(mesh: ShopMesh) -> void:
	var skin := Color("3f6c80")
	var path: Array[Vector3] = [Vector3(0, 0.062, 0.115), Vector3(0, 0.064, 0.1), Vector3(0, 0.068, 0.06), Vector3(0, 0.068, 0.0), Vector3(0, 0.062, -0.06), Vector3(0, 0.066, -0.105), Vector3(0, 0.085, -0.14)]
	mesh.limb(path, [Vector2(0.008, 0.008), Vector2(0.04, 0.034), Vector2(0.062, 0.056), Vector2(0.064, 0.06), Vector2(0.045, 0.04), Vector2(0.022, 0.018), Vector2(0.01, 0.007)] as Array[Vector2], skin, 16, Vector3.RIGHT)
	mesh.ball(Vector3(0.096, 0.062, 0.15), Vector3(0, 0.036, 0.032), Color("dfe4d6"), Vector3.ZERO, 14)
	for side: float in [-1.0, 1.0]:
		mesh.limb([Vector3(0, 0.088, -0.135), Vector3(side * 0.04, 0.098, -0.15), Vector3(side * 0.075, 0.1, -0.172)], [Vector2(0.02, 0.008), Vector2(0.021, 0.008), Vector2(0.006, 0.003)] as Array[Vector2], skin, 8, Vector3(0, 0, 1))
		mesh.limb([Vector3(side * 0.05, 0.045, 0.035), Vector3(side * 0.085, 0.025, 0.02), Vector3(side * 0.105, 0.012, 0.0)], [Vector2(0.018, 0.008), Vector2(0.018, 0.007), Vector2(0.007, 0.004)] as Array[Vector2], Color("345a6a"), 8, Vector3(0, 0, 1))
		mesh.ball(Vector3(0.008, 0.013, 0.013), Vector3(side * 0.0585, 0.07, 0.062), Color("101416"), Vector3.ZERO, 8)
