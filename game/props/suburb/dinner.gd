class_name SuburbDinner
extends Prop
## A table laid for four. The food is warm. Eat it, go away, and it is laid again.

@export var laid_for := 4

var _bites: Array[int] = []
var _food: Array[Node3D] = []
var _plates: Array[Interactable] = []
var _steam: Array[GPUParticles3D] = []

static var _puff: StandardMaterial3D


static func steam_material() -> StandardMaterial3D:
	if _puff == null:
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		soft.gradient = Gradient.new()
		soft.gradient.set_color(0, Color(1, 1, 1, 0.16))
		soft.gradient.set_color(1, Color(1, 1, 1, 0))
		_puff = StandardMaterial3D.new()
		_puff.albedo_texture = soft
		_puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff.albedo_color = Color(0.9, 0.88, 0.85)
	return _puff


func _ready() -> void:
	remember()
	const TOP := 0.745
	for i: int in laid_for:
		var side := 1.0 if i < 2 else -1.0
		var at := Vector3(side * 0.24, TOP, -0.42 + 0.84 * (i % 2))
		var place := pivot(at)
		place.rotation.y = 0.0 if side > 0.0 else PI
		part(SuburbKit.mesh("things/dinner", "place"), Vector3.ZERO, place)
		part(SuburbKit.mesh("things/dinner", "glass"), at + Vector3(-side * 0.13, 0, side * -0.1))
		var food := pivot(at + Vector3(0, 0.01, 0))
		for bite: int in 3:
			var piece := pivot(Vector3.ZERO, food)
			part(SuburbKit.mesh("things/dinner", "food_%d" % (bite + 1)), Vector3.ZERO, piece)
		_food.append(food)
		_bites.append(3)
		var made := handle("Eat a little", Vector3(0.26, 0.12, 0.26), at + Vector3(0, 0.05, 0), func(player: Player) -> void: eat(i, player))
		made.name = "Plate%d" % (i + 1)
		_plates.append(made)
	# The dish in the middle, always steaming.
	part(SuburbKit.mesh("things/dinner", "dish"), Vector3(0, TOP, 0))
	for at: Vector3 in [Vector3(0, TOP + 0.09, 0), Vector3(0.24, TOP + 0.03, 0.42), Vector3(-0.24, TOP + 0.03, -0.42)]:
		var steam := GPUParticles3D.new()
		steam.position = at
		steam.amount = 9
		steam.lifetime = 2.6
		steam.preprocess = 2.6
		var motion := ParticleProcessMaterial.new()
		motion.direction = Vector3.UP
		motion.spread = 16.0
		motion.initial_velocity_min = 0.08
		motion.initial_velocity_max = 0.15
		motion.gravity = Vector3(0, 0.02, 0)
		motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		motion.emission_sphere_radius = 0.05
		steam.process_material = motion
		var puff := QuadMesh.new()
		puff.size = Vector2(0.14, 0.14)
		puff.material = steam_material()
		steam.draw_pass_1 = puff
		steam.visibility_range_end = 8.0
		add_child(steam)
		_steam.append(steam)
	SuburbTown.of(self).whenever_unseen(self, 15.0, Vector3(0, 0.8, 0), func() -> void:
		if SuburbTown.of(self).distance_to_player(self) > 5.0:
			lay_again())


func capture() -> Variant:
	return _bites


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _bites.size()):
		_bites[i] = int(state[i])
		_show(i)


func eat(i: int, _player: Player) -> void:
	if _bites[i] <= 0:
		return
	_bites[i] -= 1
	sound("bite" if _bites[i] == 2 else "clink", _food[i].position, -12.0)
	_show(i)


func lay_again() -> void:
	for i: int in _bites.size():
		_bites[i] = 3
		_show(i)


func left_on(i: int) -> int:
	return _bites[i]


func _show(i: int) -> void:
	for bite: int in 3:
		(_food[i].get_child(bite) as Node3D).visible = bite >= 3 - _bites[i]
	_plates[i].enabled = _bites[i] > 0
