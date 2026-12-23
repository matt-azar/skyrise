class_name Anglerfish
extends DeepAnimal
## A light that hangs in the dark and comes nearer to anybody who stands still.
## The rest of the fish only shows when the light swings back to it.

const SIZE := 1.5
const COLOR := Color(0.42, 1.0, 0.82)

var lure := Vector3.ZERO
## 0 to 1. The light can go out.
var lit := 1.0

var _fish: Node3D
var _light: MeshInstance3D
var _flesh: ShaderMaterial
var _rod: ShaderMaterial
var _glow: ShaderMaterial
var _speed := Vector3.ZERO
var _swing := 0.0
var _gape := 0.35
var _face := Basis.IDENTITY


func _init(new_tank: Tank) -> void:
	super(new_tank)
	name = "Anglerfish"
	species = "anglerfish"


func positions() -> PackedVector3Array:
	return PackedVector3Array([lure]) if lit > 0.3 else PackedVector3Array()


func _build() -> void:
	_fish = Node3D.new()
	add_child(_fish)
	_flesh = skin(preload("res://game/props/aquarium/soft_deep.gdshader"),
			{"skin_color": Color(0.27, 0.19, 0.16), "edge_color": Color(0.03, 0.06, 0.09), "swim": 1.0})
	piece(preload("res://game/props/aquarium/soft_angler.obj"), _flesh, _fish)
	for side: float in [-1.0, 1.0]:
		var eye := piece(Shapes.sphere(Vector3.ONE * 0.026, null, 12), skin(preload("res://game/props/aquarium/soft_eye.gdshader"),
				{"is_round": 1.0, "iris_color": Color(0.35, 0.42, 0.4), "eye_shine": Color(0.01, 0.025, 0.03)}), _fish)
		eye.position = Vector3(side * 0.079, 0.131, 0.055)
		eye.basis = Basis.looking_at(Vector3(side * 0.7, 0.15, 1.0))
	_rod = skin(preload("res://game/props/aquarium/soft_rod.gdshader"))
	var bar := CylinderMesh.new()
	bar.top_radius = 1.0
	bar.bottom_radius = 1.0
	bar.height = 1.0
	bar.radial_segments = 6
	bar.rings = 12
	bar.cap_top = false
	bar.cap_bottom = false
	var shifted := ArrayMesh.new()
	var arrays := bar.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i].y += 0.5
	arrays[Mesh.ARRAY_VERTEX] = points
	shifted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	piece(shifted, _rod).custom_aabb = tank.water
	_light = spark(COLOR, 0.5)
	_glow = _light.material_override
	at = front(1.75) + Vector3(0.3, -0.15, 0)
	_face = Basis(Vector3.UP, PI)
	_live(0.001)


func _live(delta: float) -> void:
	var eye := viewer()
	var hungry := tank.nearest_morsel(at, ["squid"])
	var wander := Vector3(sin(clock * 0.17) * 0.42, sin(clock * 0.23 + 1.0) * 0.22, sin(clock * 0.11) * 0.25)
	var goal := front(1.65) + wander + Vector3(0, -0.1, 0)
	var toward := smoothstep(4.0, 16.0, still_for)
	if toward > 0.0:
		var near := front(0.85) + Vector3(clampf(eye.x - front(0.0).x, -0.35, 0.35), clampf(eye.y - 1.6, -0.3, 0.2) - 0.25, 0)
		goal = goal.lerp(near + wander * 0.12, toward)
	if fright > 0.0:
		goal = front(2.05) + Vector3(0.55 * signf(sin(clock)), 0.35, 0)
	elif hungry != null:
		goal = hungry.at + Vector3(0, -0.03, 0.18)
	_speed = _speed.lerp((goal - at).limit_length(0.5) * (0.3 if hungry == null else 1.0), 1.0 - exp(-0.9 * delta))
	at = tank.keep_in(at + _speed * delta, 0.38)
	var way := (eye - at) * Vector3(1, 0.4, 1)
	if hungry != null and at.distance_to(hungry.at) > 0.05:
		way = hungry.at - at
	var facing := Basis.looking_at(way.normalized(), Vector3.UP, true)
	facing = facing * Basis(Vector3.UP, 0.35 * sin(clock * 0.19)) * Basis(Vector3.RIGHT, 0.06 * sin(clock * 0.4))
	_face = _face.slerp(facing, 1.0 - exp(-0.8 * delta)).orthonormalized()
	_fish.transform = Transform3D(_face.scaled(Vector3.ONE * SIZE), at)
	# The light goes back to the mouth now and then, and shows what is there.
	var back := pow(maxf(sin(clock * 0.38), 0.0), 3.0) * lerpf(0.75, 1.0, toward)
	if hungry != null:
		back = 0.4
	_swing = lerpf(_swing, back, 1.0 - exp(-1.6 * delta))
	var ahead := Vector3(0.05 * sin(clock * 0.9), 0.2 + 0.03 * sin(clock * 1.3), 0.37).lerp(Vector3(0.035 * sin(clock * 0.7), 0.062, 0.225), _swing)
	lure = at + _face * ahead * SIZE
	var wants_light := 0.0 if fright > 1.5 or (hungry != null and at.distance_to(hungry.at) < 0.55) else 1.0
	lit = move_toward(lit, wants_light, delta * (3.5 if wants_light == 0.0 else 0.4))
	if hungry != null and at.distance_to(hungry.at) < 0.42:
		_gape = 0.0
		if at.distance_to(hungry.at) < 0.3:
			for i: int in Morsel.BITES:
				hungry.eat()
			_gape = 0.62
			tank.sound("aquarium_suckers", at, -20.0, 0.5)
	_gape = lerpf(_gape, 0.3 + 0.05 * sin(clock * 0.8), 1.0 - exp(-2.0 * delta))
	var flicker := lit * (0.88 + 0.12 * sin(clock * 2.1) * sin(clock * 3.7))
	_light.position = lure
	_glow.set_shader_parameter(&"power", flicker)
	_flesh.set_shader_parameter(&"jaw", _gape)
	var root := at + _face * Vector3(0, 0.172, 0.052) * SIZE
	_rod.set_shader_parameter(&"from", root)
	_rod.set_shader_parameter(&"over", root + _face * Vector3(0, 0.13, 0.12) * SIZE)
	_rod.set_shader_parameter(&"to", lure)
	tank.set_lamp(tank.to_global(lure), 0.47, COLOR * (5.0 * flicker))
