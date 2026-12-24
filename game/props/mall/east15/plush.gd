extends RefCounted
## The plush animals of Tumblewick's. Each stands 0.3 m tall, facing +Z.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const KINDS: Array[String] = ["bear", "rabbit", "penguin", "yeti", "octopus", "pig"]
const SQUEEZED: Dictionary[String, Array] = {
	"bear": ["It sighs, like a chair.", "Its name tag says Gerald. The name is crossed out."],
	"rabbit": ["Its ears go up and come down again.", "It squeaks in a minor key."],
	"penguin": ["It is overdressed, and knows it.", "Cold in the middle, somehow."],
	"yeti": ["It smells of cedar and altitude.", "It would like it known that it exists."],
	"octopus": ["Eight hugs, one after another.", "Three of its arms are holding on."],
	"pig": ["It doesn't squeak. It clears its throat.", "Somebody has kissed its nose flat."],
}

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var kit := Kit.new()
		match kind:
			"bear": _bear(kit)
			"rabbit": _rabbit(kit)
			"penguin": _penguin(kit)
			"yeti": _yeti(kit)
			"octopus": _octopus(kit)
			_: _pig(kit)
		_meshes[kind] = kit.mesh(0.95)
	return _meshes[kind]


static func held(kind: String) -> Held:
	var item := Held.new(StringName("plush:" + kind), "Plush " + kind, Vector3(0.18, 0.28, 0.16))
	item.pose = Transform3D(Basis(Vector3.UP, -0.35), Vector3(0.2, -0.42, -0.55))
	item.mass = 0.15
	var model := MeshInstance3D.new()
	model.mesh = mesh(kind)
	item.add_child(model)
	item.verb = "Squeeze"
	item.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "mall_toys_squeak", Vector3(0, -0.2, -0.4), -12.0, 0.75 + 0.12 * KINDS.find(kind))
		var tween := item.create_tween()
		tween.tween_property(model, "scale", Vector3(1.15, 0.75, 1.15), 0.09)
		tween.tween_property(model, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
		Captions.say(player, SQUEEZED[kind].pick_random())
	return item


static func _eyes(kit: Kit, y: float, z: float, apart: float, size := 0.017) -> void:
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3.ONE * size, Kit.at(side * apart, y, z), "#141218", 8)


static func _body(kit: Kit, fur: String, belly: String, limbs := true) -> void:
	kit.ball(Vector3(0.17, 0.19, 0.15), Kit.at(0, 0.095, 0), fur)
	kit.ball(Vector3(0.115, 0.13, 0.06), Kit.at(0, 0.09, 0.05), belly)
	if limbs:
		for side: float in [-1.0, 1.0]:
			kit.ball(Vector3(0.07, 0.065, 0.12), Kit.turned(side * 0.06, 0.034, 0.075, Vector3(0, side * 16, 0)), fur, 10)
			kit.ball(Vector3(0.05, 0.05, 0.012), Kit.turned(side * 0.075, 0.036, 0.133, Vector3(0, side * 16, 0)), belly, 10)
			kit.ball(Vector3(0.05, 0.11, 0.055), Kit.turned(side * 0.088, 0.125, 0.02, Vector3(-25, 0, side * 34)), fur, 10)


static func _bear(kit: Kit) -> void:
	_body(kit, "#a8683c", "#ecc898")
	kit.ball(Vector3(0.155, 0.14, 0.14), Kit.at(0, 0.225, 0.01), "#a8683c")
	kit.ball(Vector3(0.07, 0.055, 0.05), Kit.at(0, 0.205, 0.075), "#ecc898", 10)
	kit.ball(Vector3(0.026, 0.018, 0.016), Kit.at(0, 0.217, 0.1), "#1c1418", 8)
	_eyes(kit, 0.24, 0.071, 0.034)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.055, 0.055, 0.03), Kit.at(side * 0.062, 0.285, 0), "#a8683c", 10)
		kit.ball(Vector3(0.034, 0.034, 0.012), Kit.at(side * 0.062, 0.285, 0.014), "#ecc898", 8)
	for side: float in [-1.0, 1.0]: # A bow tie.
		kit.prism([Vector2(0, 0), Vector2(side * 0.045, 0.022), Vector2(side * 0.045, -0.022)], 0.016, Kit.at(0, 0.158, 0.075), "#d8443c")
	kit.ball(Vector3.ONE * 0.017, Kit.at(0, 0.158, 0.078), "#f0b040", 8)


static func _rabbit(kit: Kit) -> void:
	_body(kit, "#f0dce0", "#fff8f2")
	kit.ball(Vector3(0.135, 0.13, 0.125), Kit.at(0, 0.222, 0.01), "#f0dce0")
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.042, 0.15, 0.024), Kit.turned(side * 0.038, 0.33, -0.01, Vector3(-8, 0, -side * 12)), "#f0dce0", 10)
		kit.ball(Vector3(0.022, 0.11, 0.01), Kit.turned(side * 0.038, 0.33, 0.004, Vector3(-8, 0, -side * 12)), "#e88cac", 8)
		kit.ball(Vector3(0.045, 0.035, 0.03), Kit.at(side * 0.017, 0.2, 0.066), "#fff8f2", 8)
	kit.ball(Vector3(0.018, 0.013, 0.012), Kit.at(0, 0.218, 0.079), "#e0608c", 8)
	_eyes(kit, 0.24, 0.061, 0.035)


static func _penguin(kit: Kit) -> void:
	kit.ball(Vector3(0.18, 0.27, 0.16), Kit.at(0, 0.14, 0), "#2c3a5c")
	kit.ball(Vector3(0.135, 0.19, 0.06), Kit.at(0, 0.11, 0.055), "#fbf6ea")
	kit.ball(Vector3(0.105, 0.075, 0.05), Kit.at(0, 0.222, 0.048), "#fbf6ea")
	_eyes(kit, 0.232, 0.071, 0.026)
	kit.rod(0.017, 0.04, Kit.turned(0, 0.207, 0.086, Vector3(90, 0, 0)), "#f0a030", 0.002, 8)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.03, 0.13, 0.07), Kit.turned(side * 0.094, 0.135, 0, Vector3(0, 0, side * 22)), "#2c3a5c", 10)
		kit.ball(Vector3(0.07, 0.025, 0.09), Kit.at(side * 0.045, 0.013, 0.05), "#f0a030", 10)
	kit.tube([Vector3(-0.07, 0.17, 0.045), Vector3(-0.04, 0.163, 0.072), Vector3(0, 0.16, 0.083), Vector3(0.04, 0.163, 0.072), Vector3(0.07, 0.17, 0.045)], 0.011, Transform3D.IDENTITY, "#d8443c")
	kit.box(Vector3(0.026, 0.07, 0.01), Kit.turned(0.035, 0.128, 0.082, Vector3(-10, 0, 6)), "#d8443c")


static func _yeti(kit: Kit) -> void:
	_body(kit, "#d4eaf4", "#ffffff")
	kit.ball(Vector3(0.18, 0.16, 0.15), Kit.at(0, 0.22, 0), "#d4eaf4")
	kit.ball(Vector3(0.115, 0.085, 0.05), Kit.at(0, 0.212, 0.06), "#6ab0d4")
	_eyes(kit, 0.228, 0.08, 0.026)
	kit.box(Vector3(0.05, 0.013, 0.01), Kit.at(0, 0.196, 0.082), "#2a2030")
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.01, 0.012, 0.01), Kit.at(side * 0.014, 0.198, 0.084), "#ffffff")
		kit.rod(0.014, 0.05, Kit.turned(side * 0.065, 0.3, 0, Vector3(0, 0, -side * 24)), "#e8c890", 0.003, 8)
	for n: int in 7: # Tufts.
		kit.rod(0.02, 0.05, Kit.turned(-0.054 + n * 0.018, 0.297, 0.02, Vector3(20, 0, 24 - n * 8)), "#f4fbff", 0.0, 6)


static func _octopus(kit: Kit) -> void:
	kit.ball(Vector3(0.18, 0.2, 0.17), Kit.at(0, 0.18, 0), "#e07858")
	for n: int in 8:
		var way := Vector3(sin(TAU * (n + 0.5) / 8), 0, cos(TAU * (n + 0.5) / 8))
		kit.tube([way * 0.05 + Vector3(0, 0.1, 0), way * 0.09 + Vector3(0, 0.04, 0), way * 0.13 + Vector3(0, 0.018, 0), way * 0.15 + Vector3(0, 0.045, 0)], 0.02, Transform3D.IDENTITY, "#e07858", 7)
		kit.ball(Vector3.ONE * 0.04, Transform3D(Basis.IDENTITY, way * 0.15 + Vector3(0, 0.045, 0)), "#e07858", 8)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.045, 0.05, 0.02), Kit.at(side * 0.034, 0.19, 0.078), "#ffffff", 10)
		kit.ball(Vector3(0.02, 0.024, 0.012), Kit.at(side * 0.031, 0.187, 0.087), "#141218", 8)
	for n: int in 5:
		kit.ball(Vector3(0.026, 0.008, 0.026), Kit.at(sin(n * 2.4) * 0.045, 0.272 - 0.008 * (n % 2), cos(n * 2.4) * 0.04), "#f4b49c", 8)


static func _pig(kit: Kit) -> void:
	_body(kit, "#f0a0b0", "#f8c4cc")
	kit.ball(Vector3(0.16, 0.145, 0.14), Kit.at(0, 0.22, 0.01), "#f0a0b0")
	kit.rod(0.028, 0.03, Kit.turned(0, 0.208, 0.085, Vector3(90, 0, 0)), "#f8c4cc", 0.026, 12)
	for side: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.01, 0.014, 0.006), Kit.at(side * 0.01, 0.208, 0.101), "#a04c60", 6)
		kit.prism([Vector2(-0.028, 0), Vector2(0.028, 0), Vector2(side * 0.012, 0.05)], 0.014, Kit.turned(side * 0.05, 0.275, 0.02, Vector3(24, 0, 0)), "#e88098")
	_eyes(kit, 0.24, 0.071, 0.036)
