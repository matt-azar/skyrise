extends PenthouseTerraceProp
## A length of cloth that falls from a rail and spreads over the floor in folds.

@export var wide := 1.7
@export var tall := 2.3
@export var out := 1.3
@export var material := "pent_velvet"


func _ready() -> void:
	const ACROSS := 60
	const DOWN := 26
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for row: int in DOWN + 1:
		for column: int in ACROSS + 1:
			tool.add_vertex(_cloth(float(column) / ACROSS, float(row) / DOWN))
	for row: int in DOWN:
		for column: int in ACROSS:
			var a := row * (ACROSS + 1) + column
			for corner: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	var cloth := (Blocks.material(material) as StandardMaterial3D).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(cloth)
	part(tool.commit(), Vector3.ZERO)


## Down the back first, then round and forward along the floor.
func _cloth(across: float, down: float) -> Vector3:
	var length := (tall + out) * down
	var bend := 0.28
	var x := (across - 0.5) * wide
	var fold := sin(across * 44.0 + sin(across * 9.0) * 1.7) * 0.035 + sin(across * 17.0 + down * 2.0) * 0.02
	var fall := tall - bend
	if length < fall:
		var spread := 0.86 + 0.14 * down
		return Vector3(x * spread, tall - length, fold * (0.5 + 0.7 * down))
	var turned := minf((length - fall) / (bend * PI / 2.0), 1.0)
	var angle := turned * PI / 2.0
	var past := maxf(length - fall - bend * PI / 2.0, 0.0)
	var over := Vector3(x * (0.95 + past * 0.16), bend - sin(angle) * bend, bend - cos(angle) * bend + past)
	var ripple := absf(fold) * 0.9 + 0.012 + 0.016 * sin(past * 9.0 + across * 14.0)
	return over + Vector3(sin(past * 4.0) * 0.05, maxf(sin(angle), 0.0) * ripple, cos(angle) * fold * 0.9)
