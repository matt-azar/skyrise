class_name HotelNightCoffee
extends Prop
## The night manager's coffee. It is always still warm, and when nobody is
## looking it is full again.

var _coffee: MeshInstance3D
var _is_full := true
var _steam: CPUParticles3D
var _timer: Timer


func _ready() -> void:
	_coffee = cylinder(0.034, 0.004, Vector3(0, 0.066, 0), "#2a150a r0.1")
	_steam = CPUParticles3D.new()
	_steam.amount = 7
	_steam.lifetime = 2.6
	_steam.preprocess = 2.6
	_steam.position = Vector3(0, 0.07, 0)
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = 0.014
	_steam.direction = Vector3.UP
	_steam.spread = 12.0
	_steam.gravity = Vector3.ZERO
	_steam.initial_velocity_min = 0.03
	_steam.initial_velocity_max = 0.06
	_steam.visibility_range_end = 9.0
	var puff := QuadMesh.new()
	puff.size = Vector2(0.05, 0.07)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 32
	soft.height = 32
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 0.95, 0.88, 0.09))
	soft.gradient.set_color(1, Color(1, 0.95, 0.88, 0.0))
	var material := StandardMaterial3D.new()
	material.albedo_texture = soft
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff.material = material
	_steam.mesh = puff
	add_child(_steam)
	handle("Try the coffee", Vector3(0.12, 0.12, 0.12), Vector3(0, 0.05, 0), _sip)
	_timer = Timer.new()
	_timer.wait_time = 6.0
	_timer.timeout.connect(_refill)
	add_child(_timer)


func _sip(_player: Player) -> void:
	if not _is_full:
		Captions.say(self, "Empty. The cup is still warm.", 2.0)
		return
	_is_full = false
	sound("slurp", Vector3(0, 0.07, 0), -12.0, 0.9)
	Captions.say(self, "Still warm.", 2.0)
	_steam.emitting = false
	create_tween().tween_property(_coffee, "position:y", 0.012, 1.0)
	_timer.start()


func _refill() -> void:
	var hotel := Hotel.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if hotel == null or player == null or hotel.is_watched(global_position) or player.global_position.distance_to(global_position) < 3.0:
		return
	_timer.stop()
	_is_full = true
	_coffee.position.y = 0.066
	_steam.emitting = true
