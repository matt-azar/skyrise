class_name RomeHeavensDrop
extends Prop
## A painted cloth on a batten, with its line at the pin rail. Let go, its sandbag takes it
## up to the beams. Hauled in, it hangs to the floor.

@export var picture := "skyline"
@export var width := 5.0
@export var tall := 3.3
## Where its line is made off, from the middle of the cloth.
@export var pin := Vector3(3.0, 1.1, 0.0)
@export var called := "the city"
@export var down := true

const UP := 2.95

var _cloth: Node3D
var _bag: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	_cloth = pivot(Vector3.ZERO)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/rome_heavens/%s.jpg" % picture) as Texture2D
	paint.roughness = 0.95
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sheet := ArrayMesh.new() # Hung cloth, so it falls in slow folds.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	const STEPS := 40
	for i: int in STEPS:
		for j: int in 4:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(i + step.x) / STEPS
				var v := float(j + step.y) / 4.0
				var deep := 0.025 * (0.3 + v)
				tool.set_uv(Vector2(u, v))
				tool.set_normal(Vector3(-cos(u * 44.0) * deep * 44.0 / width, 0, 1).normalized())
				tool.add_vertex(Vector3((u - 0.5) * width, tall * (1.0 - v) + 0.04, sin(u * 44.0) * deep))
	sheet = tool.commit()
	part(sheet, Vector3.ZERO, _cloth)
	for y: float in [0.03, tall + 0.05]:
		cylinder(0.026, width + 0.16, Vector3(0, y, 0), "rome_timber_moving", _cloth).rotation.z = PI / 2.0
	for x: float in [-0.42, 0.0, 0.42]:
		cylinder(0.008, 2.4, Vector3(x * width, tall + 1.25, 0), "#9a835c r0.95", _cloth)
	_bag = pivot(pin + Vector3(0, 2.0, 0.0))
	part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.22), Vector2(0.09, -0.21), Vector2(0.115, -0.06), Vector2(0.09, 0.08), Vector2(0.03, 0.13), Vector2(0.05, 0.17), Vector2(0, 0.17)]), Blocks.material("rome_canvas")), Vector3.ZERO, _bag)
	cylinder(0.009, 3.4, Vector3(0, 1.8, 0), "#9a835c r0.95", _bag)
	_handle = handle("", Vector3(0.3, 0.7, 0.36), pin, func(_player: Player) -> void: fly(not down))
	remember()
	_place(down)


func fly(now: bool) -> void:
	down = now
	sound("rome_heavens_rope", pin, -4.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_cloth, "position:y", 0.0 if down else UP, 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_bag, "position:y", pin.y + (2.0 if down else 0.35), 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.chain().tween_callback(func() -> void: sound("rome_heavens_thunk", Vector3(0, 0.2 if down else 4.0, 0), -8.0))
	_handle.prompt = ("Fly out " if down else "Bring in ") + called


func _place(now: bool) -> void:
	down = now
	_cloth.position.y = 0.0 if down else UP
	_bag.position.y = pin.y + (2.0 if down else 0.35)
	_handle.prompt = ("Fly out " if down else "Bring in ") + called


func capture() -> Dictionary:
	return {"down": down}


func restore(state: Dictionary) -> void:
	_place(bool(state.get("down", down)))
