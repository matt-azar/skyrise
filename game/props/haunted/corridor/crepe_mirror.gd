class_name HauntedCrepeMirror
extends Prop
## A mirror covered with black crepe, as they are while somebody in the house is
## dead. Lift it and there is the corridor, and not only the corridor.

const AT := Vector3(0, 1.72, 0.145)
const SIZE := Vector2(0.72, 1.0)
const SECONDS := 0.9

var lifts := 0
var is_lifted := false

var _glass: StandardMaterial3D
var _cloth: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	var pane := part(sheet, AT)
	_glass = StandardMaterial3D.new()
	_glass.roughness = 0.12
	_glass.albedo_color = Color(0.62, 0.72, 0.72)
	pane.material_override = _glass
	_cloth = part(_drape(), AT + Vector3(0, SIZE.y / 2.0 + 0.09, 0.03))
	_handle = handle("", Vector3(0.84, 1.1, 0.12), AT + Vector3(0, 0, 0.03), func(_player: Player) -> void: lift(not is_lifted))
	_show()
	HauntedHouse.behind_back(self, 9.0, AT, func() -> void:
		if is_lifted: # Somebody is particular about it.
			is_lifted = false
			_cloth.scale.y = 1.0
			_show())


func capture() -> Variant:
	return lifts


func restore(state: Variant) -> void:
	lifts = int(state)
	_show()


func lift(up: bool) -> void:
	if up == is_lifted:
		return
	is_lifted = up
	if up:
		_show()
		lifts += 1
	sound("rustle", AT, -8.0, 0.8)
	var tween := create_tween()
	tween.tween_property(_cloth, "scale:y", 0.16 if up else 1.0, SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_show)


func _show() -> void:
	_handle.prompt = "Let the crepe fall" if is_lifted else "Lift the crepe"
	if not is_lifted or _glass.albedo_texture == null:
		_glass.albedo_texture = load(HauntedWalkPicture.WALKS % ("walk_%d" % (lifts % 9))) as Texture2D


## Cloth that hangs in folds from y = 0, over the frame.
func _drape() -> ArrayMesh:
	const ACROSS := 28
	const DOWN := 10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("haunted_velvet_black"))
	for row: int in DOWN + 1:
		for column: int in ACROSS + 1:
			var x := float(column) / ACROSS - 0.5
			var y := float(row) / DOWN
			var fold := 0.03 + 0.016 * sin(column * 1.35 + y * 0.9) * (0.35 + y) + 0.006 * sin(column * 2.9)
			var hem := 0.03 * sin(column * 0.7) * y
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(x * (0.86 + 0.06 * y), -y * 1.17 + hem, fold))
	for row: int in DOWN:
		for column: int in ACROSS:
			var a := row * (ACROSS + 1) + column
			for corner: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
