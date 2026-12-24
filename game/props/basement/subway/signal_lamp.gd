extends Prop
## A signal beside the track, worked by one of the levers in the tower. It faces +Z.

@export var lever := 1

var _red: MeshInstance3D
var _green: MeshInstance3D
var _glow: OmniLight3D
var _was := -1
var _basement: Basement


func _ready() -> void:
	_basement = Basement.of(self)
	for lens: Array in [[0.12, "_red"], [-0.12, "_green"]]:
		var made := cylinder(0.085, 0.02, Vector3(0, lens[0], 0.115), "#20211d r0.2")
		made.rotation.x = PI / 2.0
		made.visibility_range_end = 0.0
		set(lens[1], made)
	_glow = lamp(Vector3(0, 0, 0.4), Color.RED, 0.5, 4.5)
	FloorManager.when_complete(_look)


func _physics_process(_delta: float) -> void:
	if (Engine.get_physics_frames() + get_index()) % 12 == 0:
		_look()


func _look() -> void:
	var clear := SubwaySignals.current != null and SubwaySignals.current.is_clear(lever - 1)
	var state := (2 if clear else 1) if _basement.power() else 0
	if state == _was:
		return
	if _was > 0 and state > 0:
		sound("subway_relay", Vector3.ZERO, -8.0)
	_was = state
	_red.material_override = Blocks.material("#ff3020 r0.2 g4" if state == 1 else "#2a100d r0.2")
	_green.material_override = Blocks.material("#4dffa0 r0.2 g3" if state == 2 else "#0d2018 r0.2")
	_glow.visible = state > 0
	_glow.light_color = Color("ff4030") if state == 1 else Color("58ffa8")
