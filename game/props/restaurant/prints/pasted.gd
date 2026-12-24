class_name RestPrintsPasted
extends RestPrintsPoster
## A poster pasted or pinned straight on a wall where the staff work. Its corners have let go a little.

## Degrees it hangs crooked.
@export var tilt := 0.0
## Thumbtacks at the top corners, for one that isn't pasted.
@export var tacks := false


func _build() -> ArrayMesh:
	var made := ArrayMesh.new()
	var tool := _tool(RestPrintsKit.paint(print, false))
	var from := RestPrintsKit.place_of(print)
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(print)
	var curls: Array[float] = []
	for i: int in 4:
		curls.append(chance.randf_range(0.004, 0.022))
	if tacks:
		curls[0] = 0.0
		curls[1] = 0.0
	var turn := Basis(Vector3.BACK, deg_to_rad(tilt))
	for row: int in 13:
		for column: int in 11:
			var at := Vector2(column / 10.0, row / 12.0)
			var lift := 0.002 + 0.0012 * sin(at.x * 9.0 + curls[2] * 400.0) * sin(at.y * 7.0 + curls[3] * 300.0)
			for corner: int in 4:
				var far := (at - Vector2(corner % 2, corner / 2)).length()
				lift += curls[corner] * pow(maxf(0.0, 1.0 - far * 4.0), 2.0) * 1.6
			tool.set_uv(from.position + from.size * at)
			tool.add_vertex(turn * Vector3((at.x - 0.5) * size.x, (0.5 - at.y) * size.y, lift))
	for row: int in 12:
		for column: int in 10:
			var i := row * 11 + column
			for step: int in [0, 1, 12, 0, 12, 11]:
				tool.add_index(i + step)
	tool.generate_normals()
	tool.commit(made)
	if tacks:
		var pins := _tool(Blocks.material("#b8923f r0.26 m0.9"))
		for side: float in [-1.0, 1.0]:
			RestPrintsKit.add(pins, Shapes.sphere(Vector3(0.013, 0.013, 0.007), null, 10), Transform3D(Basis.IDENTITY, turn * Vector3(side * (size.x / 2.0 - 0.014), size.y / 2.0 - 0.014, 0.004)))
		pins.commit(made)
	return made


func _finish_look() -> void:
	pass


func _above() -> float:
	return 0.05


func _below() -> float:
	return 0.05


func _first_look() -> Vector2:
	return Vector2.ZERO
