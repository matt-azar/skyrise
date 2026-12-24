extends Prop
## A moon globe in a brass ring. Push it and it turns, slower and slower.

var _globe: Node3D
var _speed := 0.0


func _ready() -> void:
	remember()
	var tilt := pivot(Vector3(0, 1.02, 0))
	tilt.rotation.z = 0.12
	_globe = pivot(Vector3.ZERO, tilt)
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://art/textures/penthouse_moon/color.jpg") as Texture2D
	skin.normal_enabled = true
	skin.normal_texture = load("res://art/textures/penthouse_moon/normal.jpg") as Texture2D
	skin.normal_scale = 1.4
	skin.roughness = 0.85
	var mesh := SphereMesh.new()
	mesh.radius = 0.33
	mesh.height = 0.66
	mesh.radial_segments = 48
	mesh.rings = 24
	mesh.material = skin
	part(mesh, Vector3.ZERO, _globe)
	# A pin with a small flag, on the near side of nowhere in particular.
	var pin := pivot(Vector3.ZERO, _globe)
	pin.rotation = Vector3(-0.5, 0.35, 0)
	cylinder(0.0022, 0.07, Vector3(0, 0, 0.36), "pent_brass", pin).rotation.x = PI / 2.0
	box(Vector3(0.036, 0.022, 0.0015), Vector3(0.019, 0, 0.384), "pent_rust", pin)
	cylinder(0.012, 0.76, Vector3.ZERO, "pent_brass", tilt)
	var ring: Array[Vector3] = []
	for i: int in 41:
		ring.append(Vector3(cos(TAU * i / 40.0) * 0.375, sin(TAU * i / 40.0) * 0.375, 0))
	tube(ring, 0.011, "pent_brass", tilt)
	handle("Turn the moon", Vector3(0.7, 0.7, 0.7), Vector3(0, 1.02, 0), func(player: Player) -> void:
		var side := to_local(player.global_position)
		_speed = clampf(_speed + (1.6 if side.x <= 0.0 else -1.6), -6.0, 6.0)
		sound("penthouse_dial", Vector3(0, 1.0, 0), -16.0, 0.7)
		set_process(true))
	Blocks.light_from_probes(self)
	set_process(false)


func capture() -> Variant:
	return _globe.rotation.y


func restore(state: Variant) -> void:
	_globe.rotation.y = float(state)


func _process(delta: float) -> void:
	_globe.rotation.y = fposmod(_globe.rotation.y + _speed * delta, TAU)
	_speed *= exp(-0.5 * delta)
	if absf(_speed) < 0.02:
		_speed = 0.0
		set_process(false)
