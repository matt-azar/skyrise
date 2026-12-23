extends Prop
## The lounge's little stage: footlights on a switch, and a slope nobody sees so
## that stepping up is easy. The boards, curtain and starburst come from data.

const HALF := 1.6
const DEEP := 1.25
const TALL := 0.18
const SLOPE := 0.34 # How far out the unseen slope begins.
## Degrees round the bow. The generator puts the brass shells at the same places.
const FOOTLIGHTS: Array[float] = [28.0, 45.0, 62.0, 118.0, 135.0, 152.0]

@export var lit := true

var _bulbs: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _switch: Interactable
var _lever: MeshInstance3D


func _ready() -> void:
	remember()
	_make_slope()
	for degrees: float in FOOTLIGHTS:
		var way := Vector3(cos(deg_to_rad(degrees)) * 1.5, 0, sin(deg_to_rad(degrees)) * 1.15)
		_bulbs.append(ball(0.024, way * 0.965 + Vector3(0, TALL + 0.034, 0), "#ffb469 g3"))
	_light = lamp(Vector3(0, 0.62, 0.75), Color("ff9650"), 1.3, 3.6)
	box(Vector3(0.05, 0.08, 0.008), Vector3(1.53, 1.32, -1.131), "#b08a3c r0.28 m1")
	_lever = box(Vector3(0.01, 0.026, 0.02), Vector3(1.53, 1.32, -1.125), "#23211f r0.5")
	_switch = handle("", Vector3(0.18, 0.2, 0.12), Vector3(1.53, 1.32, -1.11), func(_player: Player) -> void:
		lit = not lit
		sound("breaker", Vector3(1.53, 1.32, -1.1), -16.0, 1.5)
		_show())
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = bool(state)
	_show()


func _show() -> void:
	_switch.prompt = "Turn the footlights off" if lit else "Turn the footlights on"
	_lever.rotation.x = -0.5 if lit else 0.5
	_light.visible = lit
	for bulb: MeshInstance3D in _bulbs:
		bulb.mesh.surface_set_material(0, Blocks.material("#ffb469 g3" if lit else "#d8c8a8 r0.3"))


## One solid with sloping sides: the player walks up it anywhere on the bow.
func _make_slope() -> void:
	var points := PackedVector3Array()
	for level: int in 2:
		var out := SLOPE * (1 - level)
		var high := TALL * level
		points.append(Vector3(-HALF - out, high, -DEEP))
		points.append(Vector3(HALF + out, high, -DEEP))
		for i: int in 17:
			var angle := PI * i / 16.0
			points.append(Vector3(cos(angle) * (HALF + out), high, sin(angle) * (DEEP + out)))
	var solid := ConvexPolygonShape3D.new()
	solid.points = points
	var node := CollisionShape3D.new()
	node.name = "Slope"
	node.shape = solid
	add_child(node)
