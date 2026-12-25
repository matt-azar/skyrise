class_name LullFrontCrest
extends Prop
## The club's crest in copper: a needle crossed with a trumpet, and a thread that makes an L.
## While the club hides the trumpet is a pair of scissors. The origin is its middle, facing +Z.

@export var radius := 0.42

var _horn: Node3D
var _shears: Node3D


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	cylinder(radius, 0.02, Vector3(0, 0, 0.01), LullFront.NAVY, still).rotation.x = PI / 2.0
	for ring: float in [1.0, 0.9]:
		var path: Array[Vector3] = []
		for i: int in 49:
			path.append(Vector3(cos(TAU * i / 48.0), sin(TAU * i / 48.0), 0) * radius * ring + Vector3(0, 0, 0.022))
		tube(path, 0.011 if ring == 1.0 else 0.004, LullFront.COPPER, still)
	for i: int in 24:
		var way := Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0)
		ball(0.007, way * radius * 0.95 + Vector3(0, 0, 0.022), LullFront.COPPER, still)
	var needle := Vector3(-0.62, 0.62, 0) * radius
	tube([-needle * 0.98 + Vector3(0, 0, 0.034), needle * 0.75 + Vector3(0, 0, 0.034)], radius * 0.013, LullFront.NICKEL, still)
	tube([needle * 0.72 + Vector3(0, 0, 0.034), needle * 0.82 + Vector3(0.018, 0.0, 0.034), needle + Vector3(0, 0, 0.034), needle * 0.82 + Vector3(0.0, -0.018, 0.034), needle * 0.72 + Vector3(0, 0, 0.034)], radius * 0.011, LullFront.NICKEL, still)
	var thread: Array[Vector3] = []
	for point: Array in [[-0.52, 0.52], [-0.3, 0.7], [-0.02, 0.66], [0.02, 0.4], [-0.1, 0.05], [-0.2, -0.3], [-0.34, -0.48], [-0.42, -0.36], [-0.28, -0.3], [-0.05, -0.42], [0.2, -0.52], [0.42, -0.4]]:
		thread.append(Vector3(point[0] * radius, point[1] * radius, 0.046))
	var smooth: Array[Vector3] = []
	for i: int in thread.size() - 1:
		for step: int in 5:
			smooth.append(thread[i].cubic_interpolate(thread[i + 1], thread[maxi(i - 1, 0)], thread[mini(i + 2, thread.size() - 1)], step / 5.0))
	tube(smooth, radius * 0.022, LullFront.CORAL, still)
	LullFront.merge(still)
	_horn = pivot(Vector3(0, 0, 0.036))
	_horn.rotation.z = PI / 4.0
	var r := radius
	tube([Vector3(-0.7 * r, 0, 0), Vector3(0.45 * r, 0, 0)], 0.018 * r, LullFront.COPPER, _horn)
	var oval: Array[Vector3] = []
	for i: int in 25:
		oval.append(Vector3(cos(TAU * i / 24.0) * 0.3 * r - 0.05 * r, sin(TAU * i / 24.0) * 0.1 * r - 0.09 * r, 0.004))
	tube(oval, 0.016 * r, LullFront.COPPER, _horn)
	for i: int in 3:
		tube([Vector3((-0.13 + i * 0.09) * r, -0.17 * r, 0.006), Vector3((-0.13 + i * 0.09) * r, 0.1 * r, 0.006)], 0.022 * r, LullFront.COPPER, _horn)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.018 * r, 0), Vector2(0.04 * r, 0.14 * r), Vector2(0.09 * r, 0.24 * r), Vector2(0.17 * r, 0.29 * r), Vector2(0.0, 0.27 * r)]), Blocks.material(LullFront.COPPER), 20, Vector2(1, 0.35)), Vector3(0.4 * r, 0, 0), _horn).rotation.z = -PI / 2.0
	LullFront.merge(_horn)
	_shears = pivot(Vector3(0, 0, 0.036))
	_shears.rotation.z = PI / 4.0
	for side: float in [-1.0, 1.0]:
		part(Shapes.prism(PackedVector2Array([Vector2(-0.05 * r, side * 0.03 * r), Vector2(0.7 * r, side * 0.1 * r), Vector2(-0.02 * r, -side * 0.03 * r)]), 0.006, Blocks.material(LullFront.COPPER)), Vector3(0, 0, side * 0.003), _shears)
		var loop_of: Array[Vector3] = []
		for i: int in 17:
			loop_of.append(Vector3(-0.45 * r + cos(TAU * i / 16.0) * 0.17 * r, -side * 0.13 * r + sin(TAU * i / 16.0) * 0.09 * r, 0))
		tube(loop_of, 0.02 * r, LullFront.COPPER, _shears)
		tube([Vector3(0, 0, 0), Vector3(-0.29 * r, -side * 0.1 * r, 0)], 0.022 * r, LullFront.COPPER, _shears)
	LullFront.merge(_shears)
	_shears.hide()
	LullFront.on_raid(self, func(hiding: bool) -> void:
		_horn.visible = not hiding
		_shears.visible = hiding)
