class_name HauntedLab
## What the cellar's props share: the words in data/haunted_lab.json, a cloud of
## bits, and a flask of something mixed at the bench.

const FLASK := &"haunted_flask"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json("res://data/haunted_lab.json")
	return _data


## The life machine, or null if this floor has none.
static func machine(from: Node) -> HauntedLifeMachine:
	return from.get_tree().get_first_node_in_group(&"haunted_life_machine") as HauntedLifeMachine


## True when the player is near enough for something to be worth moving.
static func is_near(prop: Node3D, reach := 12.0) -> bool:
	var player := prop.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_squared_to(prop.global_position) < reach * reach


## Bits that fly once: `rise` is their speed upward and `weight` pulls them down.
static func puff(parent: Node3D, at: Vector3, color: Color, count: int, size: float, rise: float, weight: float, seconds: float, spread := 0.03) -> CPUParticles3D:
	var bits := CPUParticles3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * size
	sheet.material = soft()
	bits.mesh = sheet
	bits.position = at
	bits.amount = count
	bits.lifetime = seconds
	bits.one_shot = true
	bits.explosiveness = 0.35
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = spread
	bits.direction = Vector3.UP
	bits.spread = 22.0
	bits.gravity = Vector3(0, -weight, 0)
	bits.initial_velocity_min = rise * 0.5
	bits.initial_velocity_max = rise
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	bits.color_ramp = fade
	bits.finished.connect(bits.queue_free)
	parent.add_child(bits)
	bits.emitting = true
	return bits


static var _soft: StandardMaterial3D


## A soft round dot that always faces the player.
static func soft() -> StandardMaterial3D:
	if _soft == null:
		var dot := GradientTexture2D.new()
		dot.gradient = Gradient.new()
		dot.gradient.set_color(0, Color(1, 1, 1, 0.9))
		dot.gradient.set_color(1, Color(1, 1, 1, 0))
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
		dot.width = 32
		dot.height = 32
		_soft = StandardMaterial3D.new()
		_soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soft.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_soft.billboard_keep_scale = true # Or bits not yet born show as black dots.
		_soft.vertex_color_use_as_albedo = true
		_soft.albedo_texture = dot
	return _soft


## A paint like those in data, for a color worked out in a script.
static func tint(color: Color, more := "") -> StandardMaterial3D:
	return Blocks.paint("#%s %s" % [color.to_html(false), more] if not more.is_empty() else "#" + color.to_html(false))
