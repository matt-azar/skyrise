class_name B12Earth
## A lump of wet earth, as the player carries it and as it flies.

const EARTH := Color("#2e2117")

const BITS: Array[Vector4] = [Vector4(-0.052, 0.082, 0.030, 0.021), Vector4(0.030, 0.104, 0.022, 0.018), Vector4(0.064, 0.074, -0.018, 0.017), Vector4(-0.018, 0.106, -0.028, 0.015), Vector4(0.046, 0.058, 0.052, 0.014)] ## Crumbs that lie on it: where, and how large.

static var _lump: ArrayMesh
static var _near: ArrayMesh # Finer, because it is seen from close by.


## Shapes the lump that is carried, so that taking it doesn't hold up a frame.
static func prepare() -> void:
	if _near == null:
		_near = FinaleClod.make(96, 52)


## What the player carries.
static func held() -> Held:
	var earth := Held.new(&"earth", "Earth", Vector3(0.17, 0.11, 0.15))
	earth.verb = "Throw"
	earth.own_throw = true
	earth.made_of = &"soft"
	earth.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.5, 0.0)), Vector3(0.15, -0.27, -0.48))
	var mud := clod(1.0)
	prepare()
	mud.mesh = _near
	var wet := B12Weather.stone(Color("#564333"), -100.0, 0.0)
	wet.set_shader_parameter(&"rim", 0.0)
	wet.set_shader_parameter(&"gloss", 0.45)
	mud.material_override = wet
	mud.position = Vector3(0, 0.055, 0)
	mud.scale = Vector3(0.082, 0.056, 0.072)
	earth.add_child(mud)
	for bit: Vector4 in BITS:
		var small := clod(bit.w)
		small.material_override = wet
		small.position = Vector3(bit.x, bit.y, bit.z)
		small.rotation = Vector3(bit.x, bit.z, bit.y) * 40.0
		earth.add_child(small)
	return earth


## A lump of wet earth.
static func clod(size: float) -> MeshInstance3D:
	if _lump == null:
		_lump = FinaleClod.make(28, 16)
	var node := MeshInstance3D.new()
	node.mesh = _lump
	node.scale = Vector3.ONE * size
	node.material_override = B12Weather.stone(EARTH, -100.0, 0.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Mud flung about: many small lumps that fly up and fall.
static func splash(parent: Node3D, at: Vector3, count: int, speed: float, size := 0.05) -> void:
	var flung := CPUParticles3D.new()
	flung.mesh = _lump if _lump != null else (clod(1.0).mesh as ArrayMesh)
	flung.material_override = B12Weather.stone(EARTH, -100.0, 0.0)
	flung.amount = count
	flung.one_shot = true
	flung.explosiveness = 0.92
	flung.lifetime = 1.3
	flung.direction = Vector3.UP
	flung.spread = 62.0
	flung.initial_velocity_min = speed * 0.35
	flung.initial_velocity_max = speed
	flung.scale_amount_min = size * 0.3
	flung.scale_amount_max = size
	flung.position = at
	parent.add_child(flung)
	flung.emitting = true
	flung.finished.connect(flung.queue_free)
