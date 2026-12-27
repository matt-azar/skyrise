class_name ElevatorSign
extends Prop
## Shows where the elevator is, behind glass in a brass rim, with an arrow for the way it
## goes. Faces +Z. `wings` adds brass lines to both sides.

const AMBER := Color(1.0, 0.72, 0.3)
const LIT := "#ffb84d g2.2"
const UNLIT := "#4a3a22 r0.7"

@export var size := Vector2(0.3, 0.09)
@export var wings := 0.0

var _label: Label3D
var _arrows: Dictionary[int, MeshInstance3D] = {}


func _ready() -> void:
	var made := ArtMesh.new()
	made.block(Vector3(0, 0, 0.002), Vector3(size.x, size.y, 0.004), "#050403 r0.95") # Matte, or it mirrors the ceiling and hides the number.
	made.frame("brass", size, 0.55)
	for side: float in [-1.0, 1.0] if wings > 0.0 else []:
		for i: int in 3:
			var long := wings - absf(i - 1.0) * wings * 0.28
			made.block(Vector3(side * (size.x / 2.0 + 0.022 + long / 2.0), (i - 1) * size.y * 0.26, 0.003), Vector3(long, 0.007 if i == 1 else 0.004, 0.006),
					ElevatorLook.GLINT if i == 1 else ElevatorLook.BRASS)
	part(made.finish(ArtMesh.material("pins", 0.25)), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_label = words("", size.y * 0.8, Vector3(0, 0, 0.0065), AMBER, "sign")
	_label.name = "Label"
	_label.shaded = false
	var tall := size.y * 0.2
	for way: int in [1, -1]:
		var outline := PackedVector2Array([Vector2(-tall, -tall * 0.8 * way), Vector2(0, tall * 0.8 * way), Vector2(tall, -tall * 0.8 * way)])
		_arrows[way] = part(Shapes.prism(outline, 0.001, Blocks.material(UNLIT)), Vector3(-way * size.x * 0.36, 0, 0.0055))
	show_level("", 0)


## `way` is 1 while going up, -1 while going down and 0 at rest.
func show_level(text: String, way: int) -> void:
	_label.text = text
	for side: int in _arrows:
		_arrows[side].material_override = Blocks.material(LIT if side == way else UNLIT)
