class_name PenthouseFlowers
extends PenthouseKitchenProp
## White calla lilies in a tall glass. They are always fresh.


func _ready() -> void:
	var parts: Array = []
	var glass := "#cfe0dc r0.05 a0.22"
	parts.append([PenthouseLarder.turned([Vector2(0.045, 0), Vector2(0.05, 0.01), Vector2(0.036, 0.06), Vector2(0.034, 0.12), Vector2(0.044, 0.2), Vector2(0.056, 0.24)], glass), Vector3.ZERO])
	parts.append([PenthouseLarder.disc(0.034, 0.13, "#b8ccc8 r0.05 a0.3"), Vector3(0, 0.075, 0)])
	parts.append([PenthouseLarder.disc(0.052, 0.012, "pent_brass"), Vector3(0, 0.006, 0)])
	show_mesh(PenthouseLarder.gather(parts))
	var stems: Array = []
	for i: int in 7:
		var lean := 0.0 if i == 0 else 0.24 + 0.07 * (i % 3)
		stems.append([lily(0.44 - 0.035 * (i % 4)), Transform3D(Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, lean), Vector3(0, 0.02, 0))])
	for i: int in 5:
		var turn := Basis(Vector3.UP, i * 1.256 + 0.5) * Basis(Vector3.RIGHT, 0.5)
		stems.append([Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0.12), Vector2(0.026, 0.22), Vector2(0.02, 0.3), Vector2(0, 0.37), Vector2(-0.02, 0.3), Vector2(-0.026, 0.22), Vector2(-0.012, 0.12)]), 0.0015, Blocks.material("#2c5a34 r0.5")), Transform3D(turn, Vector3(0, 0.04, 0))])
	show_mesh(PenthouseLarder.gather(stems))
	handle("Smell the lilies", Vector3(0.34, 0.5, 0.34), Vector3(0, 0.3, 0), func(_player: Player) -> void:
		Captions.say(self, ["Cut this morning.", "Cool, green, and a little like rain.", "Seven stems. One for each night."].pick_random()))


## One calla lily on a stem of this length, its stem starting at the origin.
static func lily(stem: float) -> Mesh:
	return PenthouseLarder.cached("lily %.3f" % stem, func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var white := (Blocks.material("#f2ecdc r0.45") as StandardMaterial3D).duplicate() as StandardMaterial3D
		white.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.set_material(white)
		# A cone whose mouth flares wide on one side and tapers to a point.
		var rings := 7
		var around := 16
		for i: int in rings:
			for j: int in around:
				var corners: Array[Vector3] = []
				for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					corners.append(_petal(float(i + step.y) / rings, TAU * (j + step.x) / around))
				for corner: int in [0, 1, 2, 0, 2, 3]:
					tool.add_vertex(corners[corner])
		tool.generate_normals()
		var head := Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, stem, 0))
		return PenthouseLarder.gather([[tool.commit(), head],
			[PenthouseLarder.bent([Vector3(0, 0.02, 0), Vector3(0, 0.07, 0.002)], 0.004, "#e0a828 r0.7", 7), head],
			[PenthouseLarder.bent([Vector3(0, 0, 0), Vector3(0.004, stem * 0.5, -0.004), Vector3(0, stem, 0), Vector3(0, stem + 0.012, 0.005)], 0.0042, "#3c7040 r0.5", 6), Vector3.ZERO]])) as Mesh


static func _petal(along: float, angle: float) -> Vector3:
	var radius := 0.006 + 0.034 * pow(along, 2.2)
	var front := cos(angle) * 0.5 + 0.5 # 1 on the long side.
	var tall := 0.085 * along * (0.62 + 0.38 * front)
	var flare := 1.0 + pow(along, 5.0) * front * 0.55
	return Vector3(sin(angle) * radius, tall, cos(angle) * radius * flare)
