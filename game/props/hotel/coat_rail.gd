class_name HotelCoatRail
extends Prop
## A brass rail of coats with numbered tickets. They sway when somebody passes,
## and every pocket can be tried. The origin is on the floor, the rail runs along X.

const HIGH := 1.86

@export var first := 1
@export var count := 20
@export var gap := 0.2

var _coats: MultiMeshInstance3D
var _sway: PackedFloat32Array = []
var _speed: PackedFloat32Array = []
var _awake := 0.0
var _tried: Dictionary[int, bool] = {}


func _ready() -> void:
	_coats = MultiMeshInstance3D.new()
	_coats.multimesh = MultiMesh.new()
	_coats.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_coats.multimesh.use_colors = true
	_coats.multimesh.mesh = HotelCoat.mesh()
	_coats.multimesh.instance_count = count
	_coats.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_coats)
	for i: int in count:
		_sway.append(0.0)
		_speed.append(0.0)
		var number := first + i
		_coats.multimesh.set_instance_color(i, HotelCoat.color_of(number).srgb_to_linear())
		_put(i)
		var tag := words(str(number), 0.032, Vector3(_x(i), HIGH - 0.03, 0.03), Color("2a1a10"), "deco")
		tag.visibility_range_end = 4.5
		if HotelCoat.is_kept(number):
			tube([Vector3(_x(i), HIGH, 0), Vector3(_x(i), HIGH - 0.07, 0)], 0.004, "hotel_brass")
			tube([Vector3(_x(i), HIGH - 0.13, -0.2), Vector3(_x(i), HIGH - 0.07, 0), Vector3(_x(i), HIGH - 0.13, 0.2)], 0.009, "hotel_walnut")
		handle("Check the pockets of %d" % number if not HotelCoat.is_kept(number) else "Look at hanger %d" % number, Vector3(gap * 0.95, 0.95 if not HotelCoat.is_kept(number) else 0.16, 0.48), Vector3(_x(i), HIGH - (0.62 if not HotelCoat.is_kept(number) else 0.08), 0), func(_player: Player) -> void: _search(number, i))
	set_physics_process(false)
	var near := Area3D.new() # Wakes the coats when the player walks along them.
	near.collision_layer = 0
	near.collision_mask = 0xFFFF
	Blocks.add_shape(near, "Shape", Vector3(count * gap + 1.0, 1.8, 1.6), Vector3(0, 0.9, 0))
	near.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_awake = 2.0
			set_physics_process(true))
	add_child(near)


func _x(i: int) -> float:
	return (i - (count - 1) / 2.0) * gap


func _search(number: int, i: int) -> void:
	if HotelCoat.is_kept(number):
		Captions.say(self, "The hanger is empty. This coat is given out at the counter for ticket %d." % number)
		return
	_speed[i] += 1.6
	_awake = 2.0
	set_physics_process(true)
	sound("hotel_coat", Vector3(_x(i), 1.3, 0), -10.0, randf_range(0.9, 1.1))
	if _tried.has(number):
		Captions.say(self, "You have already checked this one.")
	else:
		_tried[number] = true
		Captions.say(self, HotelCoat.POCKETS[(number * 11 + 3) % HotelCoat.POCKETS.size()])


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := to_local(player.global_position)
	var moving := Vector2(player.velocity.x, player.velocity.z).length()
	if absf(at.z) < 0.85 and moving > 0.3:
		_awake = 2.0
	_awake -= delta
	for i: int in count:
		var close := maxf(0.0, 1.0 - absf(at.x - _x(i)) / 0.35) if absf(at.z) < 0.75 else 0.0
		_speed[i] += (close * moving * 0.5 * signf(_x(i) - at.x + 0.01) - _sway[i] * 22.0 - _speed[i] * 1.8) * delta
		_sway[i] += _speed[i] * delta
		_put(i)
	if _awake <= 0.0:
		set_physics_process(false)


func _put(i: int) -> void:
	var number := first + i
	if HotelCoat.is_kept(number):
		_coats.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(_x(i), HIGH, 0)))
		return
	var turn := Basis(Vector3.BACK, _sway[i]) * Basis(Vector3.UP, PI / 2.0 + sin(number * 2.3) * 0.16)
	_coats.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3(1, 0.94 + 0.08 * sin(number * 1.7), 1)), Vector3(_x(i), HIGH, 0)))
