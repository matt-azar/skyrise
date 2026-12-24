class_name LullCameraStudioLamp
extends Prop
## A tungsten lamp on a stand with casters. It switches, and its head tips up and down.
## It shines along +Z.

@export var on := true
@export var tip := 0.35 ## Radians down.

var _light: SpotLight3D
var _head: Node3D
var _face: MeshInstance3D
var _glow: MeshInstance3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var stand := pivot(Vector3.ZERO)
	for i: int in 3:
		var a := TAU * i / 3.0 + PI
		LullCameraKit.rod(stand, [Vector3(0, 0.34, 0), Vector3(sin(a) * 0.3, 0.05, cos(a) * 0.3)], 0.009, "#1b1a1d r0.45")
		LullCameraKit.rod(stand, [Vector3(0, 0.14, 0), Vector3(sin(a) * 0.2, 0.15, cos(a) * 0.2)], 0.005, "#1b1a1d r0.45")
		LullCameraKit.add(stand, Shapes.sphere(Vector3.ONE * 0.044, Blocks.material("#1b1a1d r0.6"), 10), Vector3(sin(a) * 0.3, 0.022, cos(a) * 0.3))
	LullCameraKit.rod(stand, [Vector3(0, 0.12, 0), Vector3(0, 1.2, 0)], 0.014, "#1b1a1d r0.45", 10)
	LullCameraKit.rod(stand, [Vector3(0, 1.15, 0), Vector3(0, 1.86, 0)], 0.0095, LullCameraKit.NICKEL, 10)
	LullCameraKit.add(stand, Blocks.cylinder_mesh(Vector3(0.042, 0.05, 0.042), LullCameraKit.NICKEL), Vector3(0, 1.17, 0))
	LullCameraKit.rod(stand, [Vector3(0, 1.17, 0), Vector3(0.05, 1.17, 0)], 0.005, LullCameraKit.NICKEL)
	LullCameraKit.rod(stand, [Vector3(-0.17, 1.92, 0), Vector3(-0.17, 1.82, 0), Vector3(0.17, 1.82, 0), Vector3(0.17, 1.92, 0)], 0.007, "#1b1a1d r0.45")
	LullCameraKit.rod(stand, [Vector3(0, 1.84, -0.1), Vector3(0.03, 1.2, -0.05), Vector3(-0.03, 0.4, -0.03), Vector3(0.05, 0.006, -0.12), Vector3(0.1, 0.006, -0.5)], 0.004, "#2a2a2e r0.8")
	LullCameraKit.merge(stand)
	_head = pivot(Vector3(0, 1.92, 0))
	var bowl := lathe([Vector2(0.035, -0.12), Vector2(0.06, -0.1), Vector2(0.1, -0.05), Vector2(0.14, 0.03), Vector2(0.16, 0.12), Vector2(0.165, 0.12)], Vector3.ZERO, "#2f3032 r0.4 m0.5", _head)
	bowl.rotation.x = PI / 2.0
	var inside := lathe([Vector2(0.158, 0.12), Vector2(0.136, 0.03), Vector2(0.096, -0.045), Vector2(0.03, -0.09), Vector2(0, -0.09)], Vector3.ZERO, "#e4e3df r0.3 m0.8", _head)
	inside.rotation.x = PI / 2.0
	cylinder(0.04, 0.1, Vector3(0, 0, -0.15), "#2f3032 r0.4 m0.5", _head).rotation.x = PI / 2.0
	for i: int in 4: # Barn doors.
		var a := PI / 2.0 * i
		var flap := pivot(Vector3(sin(a) * 0.16, cos(a) * 0.16, 0.12), _head)
		flap.rotation.z = -a
		var leaf := box(Vector3(0.21, 0.13, 0.003), Vector3(0, 0.06, 0.03), "#1b1a1d r0.5", flap)
		leaf.rotation.x = 0.55
	_face = ball(0.05, Vector3(0, 0, 0.0), "#ffffff", _head)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 0, 0.13)
	_light.rotation.y = PI
	_light.light_color = Color("ffdcae")
	_light.light_energy = 3.2
	_light.spot_range = 6.0
	_light.spot_angle = 48.0
	_light.spot_angle_attenuation = 0.7
	_light.light_specular = 0.2
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 16.0
	_light.distance_fade_length = 4.0
	_head.add_child(_light)
	_head.rotation.x = tip
	_switch = handle("", Vector3(0.3, 0.5, 0.3), Vector3(0, 1.4, 0), func(_by: Player) -> void:
		on = not on
		sound("jazz_camera_clunk", Vector3(0, 1.8, 0), -10.0)
		_show())
	handle("Tip the lamp", Vector3(0.36, 0.34, 0.34), Vector3(0, 1.92, 0), func(_by: Player) -> void:
		tip = 0.0 if tip > 0.5 else tip + 0.2
		sound("jazz_camera_set", Vector3(0, 1.8, 0), -18.0, 1.6)
		create_tween().tween_property(_head, ^"rotation:x", tip, 0.3).set_trans(Tween.TRANS_SINE))
	Blocks.add_shape(self, "Stand", Vector3(0.3, 2.0, 0.3), Vector3(0, 1.0, 0))
	_show()


func capture() -> Variant:
	return [on, tip]


func restore(state: Variant) -> void:
	on = bool(state[0])
	tip = float(state[1])
	_head.rotation.x = tip
	_show()


func _show() -> void:
	_light.visible = on
	_face.material_override = Blocks.material("#fff0cf g4" if on else "#d8d4c8 r0.2")
	_switch.prompt = "Turn off the lamp" if on else "Turn on the lamp"
