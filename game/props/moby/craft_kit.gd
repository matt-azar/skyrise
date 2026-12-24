class_name MobyCraft
## What the Pequod's trades share: paints, flames, steam, sparks and small things to carry.

const BONE := "#ddd2b8 r0.5"
const WAX := "#efe8d6 r0.42"
const IRON := "#26282a r0.6 m0.6"
const STEEL := "#6d7072 r0.45 m0.75"
const BRASS := "#9a7a3e r0.4 m0.85"
const COPPER := "#8f5232 r0.42 m0.75"
const TIN := "#8b8d8a r0.5 m0.6"
const OAK := "#4a3524 r0.75"
const PINE := "#a88d66 r0.8"
const ROPE := "#8f7a55 r0.95"
const LEATHER := "#3b2a1d r0.75"
const HICKORY := "#5d4a35 r0.95"
const OIL_LIGHT := Color(1.0, 0.72, 0.44)
const FIRE_LIGHT := Color(1.0, 0.6, 0.32)


## Runs a prop's `_process` only while the player is within `reach` meters, and
## tells `change`, if there is one, whenever that begins or ends.
static func only_near(prop: Prop, reach: float, change := Callable()) -> void:
	var timer := Timer.new()
	timer.wait_time = 0.4
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var near := is_near(prop, reach)
		if near == prop.is_processing():
			return
		prop.set_process(near)
		if change.is_valid():
			change.call(near))
	prop.add_child(timer)
	prop.set_process(false)


static func is_near(prop: Node3D, reach: float) -> bool:
	var camera := prop.get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(prop.global_position) < reach


## A small flame, about 5 cm high at size 1. It costs nothing to light.
static func flame(parent: Node3D, at: Vector3, size := 1.0) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/moby/craft_flame.gdshader")
	var made := MeshInstance3D.new()
	made.name = "Flame"
	made.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.004), Vector2(0.0066, 0.012), Vector2(0.0058, 0.022), Vector2(0.003, 0.036), Vector2(0, 0.05)]), paint, 10)
	made.position = at
	made.scale = Vector3.ONE * size
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 26.0
	parent.add_child(made)
	var halo := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.42
	quad.material = preload("res://game/props/moby/craft_halo.tres")
	halo.mesh = quad
	halo.position.y = 0.02
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.visibility_range_end = 26.0
	made.add_child(halo)
	return made


static func steam(parent: Node3D, at: Vector3, width: float, height: float, strength := 0.16) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/food_steam.gdshader")
	paint.set_shader_parameter(&"strength", strength)
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.material = paint
	var made := MeshInstance3D.new()
	made.mesh = quad
	made.position = at + Vector3.UP * height / 2.0
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 12.0
	parent.add_child(made)
	return made


## Bits that fly off once each time `restart` is called: sparks, dust or shavings.
static func bits(parent: Node3D, at: Vector3, way: Vector3, count: int, size: Vector3, color: Color, speed: float, glow := 0.0, life := 0.7) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var bit := BoxMesh.new()
	bit.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	if glow > 0.0:
		paint.emission_enabled = true
		paint.emission = color
		paint.emission_energy_multiplier = glow
	bit.material = paint
	made.mesh = bit
	made.position = at
	made.direction = way
	made.spread = 55.0
	made.amount = count
	made.lifetime = life
	made.one_shot = true
	made.explosiveness = 0.95
	made.emitting = false
	made.initial_velocity_min = speed * 0.4
	made.initial_velocity_max = speed
	made.angular_velocity_min = -400.0
	made.angular_velocity_max = 400.0
	made.gravity = Vector3(0, -6.0, 0)
	made.scale_amount_min = 0.5
	made.particle_flag_align_y = glow > 0.0
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made


## A thing to carry, made from one mesh that stands on its origin.
static func held(id: StringName, title: String, mesh: Mesh, pose: Transform3D) -> Held:
	var box := mesh.get_aabb()
	var made := Held.new(id, title, box.size.max(Vector3.ONE * 0.02))
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	made.add_child(body)
	made.pose = pose
	return made


## Food or drink that goes in steps. `show` gets how many are left.
static func eaten(what: Held, verb: String, times: int, noise: String, show: Callable, last: String) -> Held:
	what.verb = verb
	what.data["left"] = times
	what.on_use = func(player: Player) -> void:
		var left := int(what.data["left"]) - 1
		what.data["left"] = left
		Sounds.play(player.camera, noise, Vector3(0, -0.12, -0.3), -8.0, randf_range(0.92, 1.08))
		show.call(left)
		if left <= 0:
			what.verb = ""
			what.on_use = Callable()
			Captions.say(player, last, 3.5)
			if what.data.has("gone"):
				Hands.of(player).discard()
			else:
				Hands.of(player).describe()
	return what


static func grid(around: int, along: int, room: AABB) -> ArrayMesh:
	return PierFood.grid(around, along, room)


## A ring lying flat, for Shapes.tube.
static func ring(radius: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 17:
		path.append(Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * radius)
	return path


## A finished spermaceti candle, 17 cm tall, standing on y = 0.
static func candle_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0118, 0.15), Vector2(0.0105, 0.16), Vector2(0.006, 0.164), Vector2(0, 0.163)], Vector3.ZERO, WAX, Vector3.ZERO, 14)
	made.cylinder(0.0012, 0.014, Vector3(0, 0.169, 0), "#3a332b r0.9", Vector3.ZERO, 5)
	return made.build()


## An oval mug of tin with a handle, for coffee and for pots of water.
static func mug_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0.004), Vector2(0.038, 0), Vector2(0.04, 0.004), Vector2(0.037, 0.088), Vector2(0.039, 0.09), Vector2(0.034, 0.09), Vector2(0.034, 0.008), Vector2(0, 0.008)], Vector3.ZERO, TIN, Vector3.ZERO, 22)
	made.tube([Vector3(0.036, 0.075, 0), Vector3(0.06, 0.07, 0), Vector3(0.064, 0.045, 0), Vector3(0.056, 0.024, 0), Vector3(0.037, 0.02, 0)], 0.0035, TIN, 6)
	return made.build()
