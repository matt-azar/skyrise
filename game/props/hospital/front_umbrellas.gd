extends Prop
## Umbrellas for whoever goes out into it. F opens one. It has not rained indoors yet.

const COLORS: Array[Array] = [["#17307f r0.7", "#ece9de r0.7"], ["#1d1a18 r0.7", "#1d1a18 r0.7"], ["#5a1a14 r0.7", "#6a241c r0.7"]]
const PANELS := 8

var _out: Array[int] = []
var _shapes: Array[Node3D] = []


func _ready() -> void:
	for i: int in COLORS.size():
		var turn := TAU * i / 3.0
		var one := pivot(Vector3(cos(turn) * 0.05, 0.03, sin(turn) * 0.05))
		one.rotation = Vector3(sin(turn) * 0.12, i * 1.3, -cos(turn) * 0.12)
		part(_shut_mesh(i), Vector3.ZERO, one).visibility_range_end = 14.0
		_shapes.append(one)
	handle("Take an umbrella", Vector3(0.34, 0.95, 0.34), Vector3(0, 0.48, 0), _use)


func _use(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and String(held.id).begins_with("hospital_front_umbrella:"):
		_out.erase(int(String(held.id).get_slice(":", 1)))
		Hands.of(player).discard()
	else:
		var left := range(COLORS.size()).filter(func(i: int) -> bool: return i not in _out)
		if left.is_empty():
			_out.clear() # They find their own way back.
			left = [0]
		_out.append(left[0])
		Hands.of(player).take(_umbrella(left[0]))
	sound("rustle", Vector3(0, 0.6, 0), -12.0, 0.8)
	for i: int in _shapes.size():
		_shapes[i].visible = i not in _out


func _umbrella(i: int) -> Held:
	var held := Held.new(StringName("hospital_front_umbrella:%d" % i), "Umbrella", Vector3(0.1, 0.1, 0.8))
	var shut_pose := Transform3D(Basis.from_euler(Vector3(-0.35, 0.0, -0.25)), Vector3(0.24, -0.55, -0.55))
	held.pose = shut_pose
	var shut := part(_shut_mesh(i), Vector3(0, 0.86, 0), held)
	shut.rotation.x = PI # Handle down
	var open := part(_open_mesh(i), Vector3.ZERO, held)
	open.hide()
	held.verb = "Open"
	held.on_use = func(by: Player) -> void:
		open.visible = not open.visible
		shut.visible = not open.visible
		held.verb = "Close" if open.visible else "Open"
		held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0, -0.1)), Vector3(0.2, -0.42, -0.42)) if open.visible else shut_pose
		held.transform = held.pose
		Sounds.play(by, "gym_reception_umbrella", Vector3(0, 1.6, 0), -5.0, 1.0 if open.visible else 1.25)
		Hands.of(by).describe()
	return held


## Point down, handle up.
func _shut_mesh(i: int) -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.004, 0.0), Vector2(0.005, 0.05), Vector2(0.016, 0.07), Vector2(0.03, 0.5), Vector2(0.024, 0.56), Vector2(0.006, 0.6), Vector2(0.006, 0.74), Vector2(0, 0.74)], Vector3.ZERO, COLORS[i][0], Vector3.ZERO, 14)
	made.lathe([Vector2(0.026, 0), Vector2(0.027, 0.02), Vector2(0.026, 0.04)], Vector3(0, 0.36, 0), COLORS[i][1], Vector3.ZERO, 14)
	made.tube([Vector3(0, 0.72, 0), Vector3(0, 0.83, 0), Vector3(0.012, 0.862, 0), Vector3(0.036, 0.87, 0), Vector3(0.056, 0.852, 0), Vector3(0.06, 0.82, 0)], 0.011, "#8a5a2c r0.5")
	return made.build()


## Handle down, canopy over the player's head.
func _open_mesh(i: int) -> Mesh:
	var made := BowlingAssembly.new()
	made.tube([Vector3(0.06, 0.05, 0), Vector3(0.056, 0.018, 0), Vector3(0.036, 0.0, 0), Vector3(0.012, 0.008, 0), Vector3(0, 0.04, 0), Vector3(0, 0.15, 0)], 0.011, "#8a5a2c r0.5")
	made.cylinder(0.005, 0.78, Vector3(0, 0.5, 0), HospitalFront.STEEL)
	for panel: int in PANELS:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring: int in 5:
			var corners: Array[Vector3] = []
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var out := (ring + step.y) / 5.0
				var angle := TAU * (panel + step.x) / PANELS
				corners.append(Vector3(sin(angle) * out * 0.52, 0.86 - 0.2 * out * out, cos(angle) * out * 0.52))
			for order: Array in [[0, 1, 2, 0, 2, 3], [0, 2, 1, 0, 3, 2]]:
				for corner: int in order:
					tool.add_vertex(corners[corner] - Vector3(0, 0.002 if order[1] == 2 else 0.0, 0))
		tool.generate_normals()
		made.add(tool.commit(), Vector3.ZERO, COLORS[i][panel % 2])
		var way := Vector3(sin(TAU * panel / PANELS), 0, cos(TAU * panel / PANELS))
		made.tube([Vector3(0, 0.62, 0), way * 0.27 + Vector3(0, 0.8, 0)], 0.002, HospitalFront.STEEL, 5)
	return made.build()
