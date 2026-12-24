class_name PenthouseTable
## Cutlery and other small shapes that lie on a table, all pointing to -Z.


static func fork(metal: String) -> ArrayMesh:
	var parts: Array = [
		[PenthouseLarder.slab(Vector3(0.011, 0.003, 0.09), 0.0014, metal), Vector3(0, 0.0015, 0.05)],
		[PenthouseLarder.slab(Vector3(0.006, 0.003, 0.05), 0.0014, metal), Vector3(0, 0.0015, -0.015)],
		[PenthouseLarder.slab(Vector3(0.022, 0.003, 0.026), 0.0014, metal), Vector3(0, 0.0025, -0.048)]]
	for i: int in 4:
		parts.append([PenthouseLarder.slab(Vector3(0.0032, 0.0025, 0.042), 0.001, metal), Vector3(-0.0094 + i * 0.00627, 0.0028, -0.078)])
	return PenthouseLarder.gather(parts)


static func knife(metal: String) -> ArrayMesh:
	return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.013, 0.005, 0.092), 0.002, metal), Vector3(0, 0.0025, 0.05)],
		[PenthouseLarder.slab(Vector3(0.018, 0.0016, 0.115), 0.0006, metal), Vector3(0.001, 0.0018, -0.05)]])


static func spoon(metal: String) -> ArrayMesh:
	return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.011, 0.003, 0.09), 0.0014, metal), Vector3(0, 0.0015, 0.05)],
		[PenthouseLarder.slab(Vector3(0.006, 0.003, 0.06), 0.0014, metal), Vector3(0, 0.0015, -0.02)],
		[PenthouseLarder.orb(Vector3(0.034, 0.007, 0.05), metal, 14), Vector3(0, 0.0035, -0.066)]])


## The outline of a stepped fan, wide at the top, for papers and backs.
static func fan(radius: float, spread := 160.0, steps := 14) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	for i: int in steps + 1:
		var angle := deg_to_rad(90.0 + spread / 2.0 - spread * i / steps)
		points.append(Vector2(cos(angle), sin(angle)) * radius * (1.0 if i % 2 else 0.95))
	return points
