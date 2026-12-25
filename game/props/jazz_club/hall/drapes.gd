class_name LullHallDrapes
extends Prop
## Velvet over one of the hall's tall windows. The cord draws them, and the city is behind.
## The origin is on the ground at the wall, and they face the room.

const TOP := 3.5
const WIDE := 2.1
const GATHERED := 0.3 # Each side, when they are open.
const SECONDS := 1.6

## The ground they hang down to, and where the cord is. 0 leaves the cord out.
@export var foot := 0.0
@export var cord := 1.1
@export var drawn := true

var _sides: Array[MeshInstance3D] = []
var _pull: Node3D
var _handle: Interactable
var _part := 0.0
var _tween: Tween


func _ready() -> void:
	remember()
	for i: int in 2:
		var side := part(LullHallCloth.sheet(TOP - foot - 0.02, 7, 0.026), Vector3(-WIDE / 2.0 if i == 0 else WIDE / 2.0, TOP, 0))
		side.rotation.y = 0.0 if i == 0 else PI
		_sides.append(side)
	_sides[1].mesh = LullHallDrapes.turned(_sides[1].mesh)
	_sides[1].rotation.y = 0.0
	if cord != 0.0:
		_pull = pivot(Vector3(cord, 0, 0.13))
		BarMesh.once("jazz_hall_cord_pull", _pull, func() -> void:
			tube([Vector3(0, 3.46, 0), Vector3(0, 1.62, 0)] as Array[Vector3], 0.006, "#b8924e r0.5 m0.5", _pull)
			lathe([Vector2(0.0, 1.38), Vector2(0.026, 1.38), Vector2(0.022, 1.52), Vector2(0.03, 1.54), Vector2(0.03, 1.56), Vector2(0.012, 1.6), Vector2(0.006, 1.64)] as Array[Vector2], Vector3.ZERO, "#c77a55 r0.5 m0.4", _pull))
		_handle = handle("", Vector3(0.2, 0.7, 0.16), Vector3(cord, 1.55, 0.13), func(_by: Player) -> void: pull())
	_show(0.0 if drawn else 1.0)


## The same sheet hanging from its other edge: x = 0 to -1.
static func turned(mesh: Mesh) -> Mesh:
	return BarMesh.shared("jazz_hall_turned %d" % mesh.get_instance_id(), func() -> Mesh:
		var made := ArrayMesh.new()
		for i: int in mesh.get_surface_count():
			var tool := SurfaceTool.new()
			tool.append_from(Shapes.loose(mesh), i, Transform3D(Basis.IDENTITY, Vector3(-1, 0, 0)))
			tool.set_material(mesh.surface_get_material(i))
			tool.commit(made)
		return made)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	drawn = bool(state)
	_show(0.0 if drawn else 1.0)


func pull() -> void:
	drawn = not drawn
	sound("hotel_curtain", Vector3(0, 2.6, 0), -8.0, 0.92)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_show, _part, 0.0 if drawn else 1.0, SECONDS)
	var tug := create_tween().set_trans(Tween.TRANS_SINE)
	tug.tween_property(_pull, "position:y", -0.16, 0.3)
	tug.tween_property(_pull, "position:y", 0.0, 0.5)


## 0 is drawn across, 1 is open.
func _show(open: float) -> void:
	_part = open
	for side: MeshInstance3D in _sides:
		side.scale.x = lerpf(WIDE / 2.0 + 0.02, GATHERED, open)
		side.scale.z = lerpf(1.0, 1.35, open)
	if _handle != null:
		_handle.prompt = "Open the drapes" if drawn else "Close the drapes"
