class_name GymIron
## Iron to lift: plates, dumbbells, kettlebells and leather balls, as meshes and as
## things to carry. Weights are in pounds.

## Pounds: radius, thickness, paint.
const PLATES: Dictionary[float, Array] = {
	45.0: [0.225, 0.042, "#1c2b4a r0.5"], 25.0: [0.18, 0.036, "#e4572e r0.5"], 10.0: [0.13, 0.028, "#f2b632 r0.5"],
	5.0: [0.105, 0.022, "#7fb9e0 r0.5"], 2.5: [0.085, 0.018, "#f1ece0 r0.5"],
}
const BAR := 45.0
const POUND := 0.4536 # Kilograms.

static var _meshes: Dictionary[String, Mesh] = {}


static func name_of(pounds: float) -> String:
	return str(int(pounds)) if pounds == floorf(pounds) else str(pounds)


## A plate with its axle along X, the lettering on both faces.
static func plate(pounds: float) -> Mesh:
	var key := "plate %s" % pounds
	if not _meshes.has(key):
		var shape := PLATES[pounds]
		var radius: float = shape[0]
		var thick: float = shape[1]
		var made := BowlingAssembly.new()
		var half := thick / 2.0
		made.lathe([Vector2(0.026, -half * 0.8), Vector2(0.055, -half * 0.8), Vector2(0.06, -half * 0.45), Vector2(radius * 0.8, -half * 0.45),
				Vector2(radius * 0.84, -half), Vector2(radius - 0.004, -half), Vector2(radius, -half + 0.004), Vector2(radius, half - 0.004), Vector2(radius - 0.004, half),
				Vector2(radius * 0.84, half), Vector2(radius * 0.8, half * 0.45), Vector2(0.06, half * 0.45), Vector2(0.055, half * 0.8), Vector2(0.026, half * 0.8)] as Array[Vector2],
				Vector3.ZERO, shape[2], Vector3(0, 0, -90), 36)
		made.cylinder(0.034, thick * 0.84, Vector3.ZERO, "#cfd2d6 r0.26 m0.5", Vector3(0, 0, 90), 16)
		var ink := "#f1ece0 r0.6" if pounds != 2.5 and pounds != 10.0 else "#1c2b4a r0.6"
		for side: float in [-1.0, 1.0]:
			var turn := Vector3(0, 90.0 * side, 0)
			var tall := radius * 0.24
			made.text(name_of(pounds), tall, Vector3(side * (half * 0.45 + 0.001), radius * 0.52, 0), ink, "bold", turn)
			made.text("LAPWING" if pounds > 5.0 else "LB", tall * 0.62, Vector3(side * (half * 0.45 + 0.001), -radius * 0.55, 0), ink, "round", turn)
		_meshes[key] = made.build()
	return _meshes[key]


static func held_plate(pounds: float) -> Held:
	var radius: float = PLATES[pounds][0]
	var held := Held.new(StringName("gym_plate:" + name_of(pounds)), name_of(pounds) + " lb plate", Vector3(radius * 2.0, PLATES[pounds][1], radius * 2.0))
	held.made_of = &"metal"
	var node := _node(plate(pounds), held)
	node.rotation.z = PI / 2.0
	node.position.y = float(PLATES[pounds][1]) / 2.0
	held.data["pounds"] = pounds
	held.mass = pounds * POUND
	held.pose = Transform3D(Basis.from_euler(Vector3(1.2, 0.15, 0)), Vector3(0.1, -0.24 - radius * 0.35, -0.48))
	return held


## A chrome handle along X between two hexagons, or a cannonball with a handle.
static func bell(kind: String, pounds: float) -> Mesh:
	var key := "%s %s" % [kind, pounds]
	if _meshes.has(key):
		return _meshes[key]
	var made := BowlingAssembly.new()
	var size := pow(pounds, 1.0 / 3.0)
	if kind == "dumbbell":
		var radius := 0.0185 * size + 0.012
		var long := 0.016 * size + 0.022
		made.cylinder(0.0145, 0.15, Vector3(0, radius, 0), "#cfd2d6 r0.26 m0.5", Vector3(0, 0, 90), 14)
		for side: float in [-1.0, 1.0]:
			var x := side * (0.062 + long / 2.0)
			made.cylinder(radius, long, Vector3(x, radius, 0), "#1c2b4a r0.5", Vector3(0, 30, 90), 6)
			made.cylinder(radius * 0.86, long + 0.006, Vector3(x, radius, 0), "#1c2b4a r0.45", Vector3(0, 30, 90), 6)
			made.cylinder(radius * 0.62, long + 0.008, Vector3(x, radius, 0), "#f2b632 r0.5", Vector3(0, 0, 90), 20)
			made.text(name_of(pounds), radius * 0.62, Vector3(x + side * (long / 2.0 + 0.0046), radius, 0), "#1c2b4a r0.6", "bold", Vector3(0, 90.0 * side, 0))
	elif kind == "kettlebell":
		var radius := 0.028 * size + 0.012
		made.ball(Vector3(radius * 2.0, radius * 1.9, radius * 2.0), Vector3(0, radius * 0.92, 0), "#1c2b4a r0.45", Vector3.ZERO, 24)
		var high := radius * 1.6
		made.tube([Vector3(-radius * 0.62, high, 0), Vector3(-radius * 0.72, high + 0.06, 0), Vector3(-0.045, high + 0.105, 0), Vector3(0, high + 0.11, 0), Vector3(0.045, high + 0.105, 0), Vector3(radius * 0.72, high + 0.06, 0), Vector3(radius * 0.62, high, 0)] as Array[Vector3], 0.015, "#1c2b4a r0.4", 10)
		made.cylinder(radius * 0.52, 0.006, Vector3(0, radius * 0.95, radius * 0.985), "#f2b632 r0.5", Vector3(90, 0, 0), 24)
		made.text(name_of(pounds), radius * 0.6, Vector3(0, radius * 0.95, radius * 0.985 + 0.0036), "#1c2b4a r0.6", "bold")
	else:
		var radius := 0.105 + pounds * 0.0022
		made.ball(Vector3.ONE * radius * 2.0, Vector3(0, radius, 0), "#9a5a30 r0.55", Vector3.ZERO, 28)
		for i: int in 3: # Seams.
			made.lathe([Vector2(radius * 1.004, -0.004), Vector2(radius * 1.004, 0.004)] as Array[Vector2], Vector3(0, radius, 0), "#5a3018 r0.8", Vector3(90, i * 60.0, 0), 40)
		made.cylinder(radius * 0.42, 0.004, Vector3(0, radius * 2.0 - 0.0085, 0), "#f1ece0 r0.6", Vector3.ZERO, 24)
		made.text(name_of(pounds), radius * 0.5, Vector3(0, radius * 2.0 - 0.0055, 0), "#1c2b4a r0.6", "bold", Vector3(-90, 0, 0))
	_meshes[key] = made.build()
	return _meshes[key]


static func _node(mesh: Mesh, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
