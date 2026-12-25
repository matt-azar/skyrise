extends Prop
## A molded chair on a pedestal. The base is in the data, and so is the seat.

@export var color := "#c89a34"
@export var cushion := "#6f7a3a r0.9"


func _ready() -> void:
	var shell := MeshInstance3D.new()
	shell.mesh = MoonLivingKit.shell()
	shell.material_override = MoonLivingKit.thin(color, 0.38)
	shell.position.y = 0.395
	shell.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shell)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.19, 0), Vector2(0.215, 0.014), Vector2(0.2, 0.032), Vector2(0.1, 0.042), Vector2(0, 0.044)]), Blocks.material(cushion)), Vector3(0, 0.43, 0.012))
