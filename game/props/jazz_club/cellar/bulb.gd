class_name LullCellarBulb
extends Prop
## A bare bulb on a cord, on one of the fuse box's circuits, with a chain of its own. The
## origin is on the ground below it. Only one on each circuit gives a real light.

const GROUP := &"jazz_cellar_bulbs"

@export var circuit := "still"
@export var shines := false
@export var hangs_at := 2.35
@export var reach := 6.5
@export var ceiling := 3.35

var pulled := true

var _live := true
var _glass: MeshInstance3D
var _light: OmniLight3D
var _swing: Node3D


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_swing = pivot(Vector3(0, ceiling, 0))
	var drop := hangs_at - ceiling
	var weld := BowlingAssembly.new()
	weld.cylinder(0.0035, -drop - 0.06, Vector3(0, (drop + 0.06) / 2.0, 0), "#1a1614 r0.8", Vector3.ZERO, 6)
	weld.lathe([Vector2(0, 0), Vector2(0.02, 0.002), Vector2(0.021, 0.045), Vector2(0.012, 0.065), Vector2(0, 0.07)], Vector3(0, drop + 0.022, 0), "#b8924e r0.35 m0.85", Vector3.ZERO, 14)
	weld.cylinder(0.05, 0.02, Vector3(0, -0.01, 0), "#e8e2d2 r0.4", Vector3.ZERO, 16)
	weld.tube([Vector3(0.02, drop + 0.04, 0), Vector3(0.03, drop + 0.02, 0), Vector3(0.03, drop - 0.16, 0)], 0.0012, "#b8924e r0.35 m0.85", 4)
	weld.ball(Vector3.ONE * 0.012, Vector3(0.03, drop - 0.165, 0), "#b8924e r0.35 m0.85", Vector3.ZERO, 8)
	part(weld.build(), Vector3.ZERO, _swing)
	_glass = lathe([Vector2(0, -0.05), Vector2(0.018, -0.045), Vector2(0.03, -0.022), Vector2(0.028, 0.002), Vector2(0.014, 0.03), Vector2(0, 0.032)], Vector3(0, drop - 0.008, 0), "#ffd9a0 r0.2 g3.4", _swing)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shines:
		_light = lamp(Vector3(0, drop - 0.09, 0), Color("ffd9a0"), 1.5, reach, _swing)
	handle("Pull the chain", Vector3(0.12, 0.34, 0.12), Vector3(0.02, hangs_at - 0.06, 0), func(_by: Player) -> void:
		pulled = not pulled
		sound("click", Vector3(0, hangs_at, 0), -8.0, 0.8)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		for angle: float in [0.07, -0.05, 0.03, -0.015, 0.0]:
			tween.tween_property(_swing, ^"rotation:z", angle, 0.5)
		_show())
	_show()


## The fuse box says what is live.
func follow(box_: LullCellarFuses) -> void:
	_live = box_.is_live(circuit)
	_show()


func _show() -> void:
	var lit := pulled and _live
	_glass.material_override = null if lit else Blocks.material("#cfc6b2 r0.12 a0.6")
	if _light != null:
		_light.visible = lit


func capture() -> Variant:
	return pulled


func restore(state: Variant) -> void:
	pulled = bool(state)
	_show()
