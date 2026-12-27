extends Prop
## An arc lamp on the crossing's wall. While it is lit and somebody stands at it,
## its beam goes where they look, down into the water too.

const PIVOT := Vector3(0, -0.09, 0.36)
const REACH := 3.6 ## How near the player must stand to turn it.
const REST := Vector3(0.22, 0.12, 0)

var is_on := false

var _head: Node3D
var _beam: SpotLight3D
var _glass: MeshInstance3D
var _button: Interactable
var _aim := Vector2(REST.x, REST.y)


func _ready() -> void:
	remember()
	_head = pivot(PIVOT)
	part(SubwayModels.mesh("inspection_lamp", "Head"), Vector3.ZERO, _head)
	_glass = cylinder(0.15, 0.006, Vector3(0, 0, 0.14), "#fff0cf r0.3 g5", _head)
	_glass.rotation.x = PI / 2.0
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0, 0, 0.16)
	_beam.rotation.y = PI
	_beam.light_color = Color("ffe9c4")
	_beam.light_energy = 14.0
	_beam.spot_range = 28.0
	_beam.spot_angle = 17.0
	_beam.spot_attenuation = 0.8
	_beam.spot_angle_attenuation = 0.4
	_beam.light_specular = 0.3
	_head.add_child(_beam)
	_button = handle("", Vector3(0.44, 0.6, 0.6), Vector3(0, -0.1, 0.32), func(_player: Player) -> void:
		is_on = not is_on
		sound("subway_relay", PIVOT, -6.0)
		if is_on:
			sound("subway_spark", PIVOT, -16.0)
			fact("subway_inspection_lamp")
		_show())
	_button.name = "Switch"
	_show()
	Blocks.light_from_probes(self)
	FloorManager.when_complete(_show)


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = state
	_show()


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(global_position) > REACH:
		return
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	# The point the player looks at, 12 meters away, seen from the lamp.
	var there := to_local(eye.global_position - eye.global_basis.z * 12.0) - PIVOT
	if there.z < 0.5:
		return
	var want := Vector2(clampf(atan2(-there.y, Vector2(there.x, there.z).length()), -0.5, 1.0), clampf(atan2(there.x, there.z), -1.25, 1.25))
	_aim = _aim.lerp(want, 1.0 - exp(-delta * 6.0))
	_show_beam()


func _show() -> void:
	_beam.visible = is_on
	_glass.visible = is_on
	_button.prompt = "Switch off the lamp" if is_on else "Switch on the lamp"
	set_process(is_on)
	_show_beam()


func _show_beam() -> void:
	_head.rotation = Vector3(_aim.x, _aim.y, 0)
	if is_inside_tree():
		get_tree().call_group(&"subway_water", &"shine", _beam.global_position, _head.global_basis.z, is_on)
