class_name CathedralGlassBench
extends Prop
## The cutting bench: score a sheet and snap it, and stretch a lead came in the vise.
## The bench itself is in the data. Its top is at 0.88.

const FITTINGS := "res://art/models/cathedral_books/fittings.glb"
const TOP := 0.895
const PANE := Vector2(0.44, 0.34)
const AT := Vector3(-0.55, TOP, 0.06)

var glass := 0 ## Which color is on the cloth.
var step := 0 ## Whole, scored, snapped.
var stretched := false

var _halves: Array[MeshInstance3D] = []
var _line: MeshInstance3D
var _cut: Interactable
var _came: MeshInstance3D
var _pull: Interactable
var _wheel: Node3D


func _ready() -> void:
	remember()
	for i: int in 2:
		var way := -1.0 if i == 0 else 1.0
		var outline := PackedVector2Array([Vector2(way * PANE.x / 2, -PANE.y / 2), Vector2(way * PANE.x / 2, PANE.y / 2), Vector2(0.05, PANE.y / 2), Vector2(-0.02, 0.05), Vector2(0.03, -PANE.y / 2)])
		var half := part(Shapes.prism(outline, 0.005, Blocks.material("#ffffff")), AT)
		half.rotation.x = -PI / 2.0
		_halves.append(half)
	_line = pivot_line()
	_wheel = pivot(AT + Vector3(0.3, 0.006, 0.1))
	tube([Vector3(0, 0, 0), Vector3(0.03, 0.012, -0.02), Vector3(0.13, 0.014, -0.06)], 0.007, "#5a3a22 r0.5", _wheel)
	cylinder(0.006, 0.004, Vector3(-0.004, 0.002, 0.002), "#b9bec4 r0.2 m1", _wheel)
	_cut = handle("", Vector3(0.5, 0.12, 0.4), AT + Vector3(0, 0.05, 0), func(_player: Player) -> void: _work())
	_cut.name = "Cut"
	# A came of lead between the vise and the pliers.
	var vise := (load(FITTINGS) as PackedScene).instantiate()
	var iron := (vise.get_node(^"vise") as MeshInstance3D).mesh
	vise.free()
	for side: float in [-1.0, 1.0]:
		var jaws := part(iron, Vector3(0.57 + side * 0.46, TOP - 0.015, 0.02))
		jaws.rotation.y = 0.0 if side > 0.0 else PI
	_came = box(Vector3(0.7, 0.012, 0.014), Vector3(0.52, TOP + 0.075, 0.02), "#767d86 r0.35 m0.8")
	_pull = handle("", Vector3(1.0, 0.16, 0.2), Vector3(0.57, TOP + 0.07, 0.04), func(_player: Player) -> void: _stretch())
	_pull.name = "Lead"
	_show()


func pivot_line() -> MeshInstance3D:
	return tube([Vector3(0.05, 0.0045, -PANE.y / 2) + AT, Vector3(-0.02, 0.0045, -0.05) + AT, Vector3(0.03, 0.0045, PANE.y / 2) + AT], 0.0012, "#f4f8ff r0.2 g0.4")


func _work() -> void:
	step += 1
	match step:
		1:
			sound("cathedral_glass_score", AT)
			_wheel.position = AT + Vector3(0.05, 0.006, -PANE.y / 2)
			create_tween().tween_property(_wheel, "position", AT + Vector3(0.03, 0.006, PANE.y / 2 + 0.02), 0.7)
		2:
			sound("cathedral_glass_snap", AT)
		_:
			step = 0
			glass = (glass + 5) % CathedralGlassDesign.GLASS.size()
			sound("cathedral_glass_slide", AT)
	_show()


func _stretch() -> void:
	stretched = not stretched
	if stretched:
		sound("cathedral_glass_lead", Vector3(0.5, TOP, 0))
	else:
		sound("cathedral_glass_slide", Vector3(0.5, TOP, 0), -4.0, 0.7)
	_show()


func _show() -> void:
	const PROMPTS: Array[String] = ["Score a line", "Snap it", "Lay out another sheet"]
	_cut.prompt = PROMPTS[step]
	_line.visible = step == 1
	var paint := CathedralGlassThings.shining(CathedralGlassThings.SHOP + "sheet.jpg", 0.75, CathedralGlassDesign.color_of(glass))
	for i: int in 2:
		_halves[i].material_override = paint
		_halves[i].position = AT + (Vector3((i * 2 - 1) * 0.022, 0.004, 0) if step == 2 else Vector3(0, 0.0035, 0))
		_halves[i].rotation.y = (i * 2 - 1) * -0.05 if step == 2 else 0.0
	_pull.prompt = "Let the lead go" if stretched else "Stretch the lead"
	var grow := create_tween()
	grow.tween_property(_came, "scale:x", 1.12 if stretched else 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	grow.parallel().tween_property(_came, "position:y", TOP + (0.075 if stretched else 0.055), 0.8)


func capture() -> Dictionary:
	return {"glass": glass, "step": step, "stretched": stretched}


func restore(state: Dictionary) -> void:
	glass = clampi(int(state.get("glass", 0)), 0, CathedralGlassDesign.GLASS.size() - 1)
	step = clampi(int(state.get("step", 0)), 0, 2)
	stretched = bool(state.get("stretched", false))
	_show()
