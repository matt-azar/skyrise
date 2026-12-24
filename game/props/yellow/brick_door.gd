extends YellowDoor
## A door that opens on brick. The next time it opens on something else, in turn: the
## same wallpaper, then a second door, which opens on brick.

enum { BRICK, PAPER, DOOR }

var behind := BRICK

var _brick: MeshInstance3D
var _paper: MeshInstance3D
var _second: Node3D
var _second_open := false
var _opened := false


func _ready() -> void:
	super()
	add_child(_plate())
	_brick = part(_bricks(), Vector3(0, 0, -0.02))
	_paper = box(Vector3(width, height, 0.02), Vector3(0, height / 2.0, -0.012), "yellow_wall")
	_second = pivot(Vector3(-width / 2.0, 0, 0.012))
	box(Vector3(width - 0.03, height - 0.03, 0.03), Vector3(width / 2.0, height / 2.0, 0), "yellow_oak", _second)
	ball(0.028, Vector3(width - 0.1, 1.0, 0.03), "#a08a50 r0.3 m0.8", _second)
	handle("Open door", Vector3(width - 0.05, height - 0.05, 0.05), Vector3(width / 2.0, height / 2.0, 0.0), _use_second, _second)
	_show()


func _plate() -> Node3D:
	var plate := Node3D.new()
	plate.position = Vector3(width / 2.0 + 0.17, 1.55, 0.102)
	box(Vector3(0.16, 0.05, 0.004), Vector3.ZERO, "#3a3226 r0.5", plate)
	label("STORAGE", 0.022, Vector3(0, 0, 0.0026), Color("dccf9e"), "sign", plate)
	return plate


## Brick laid in from the other side, with the mortar squeezed out toward the door.
func _bricks() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 13
	var backing := BoxMesh.new()
	backing.size = Vector3(width, height, 0.02)
	var made := ArrayMesh.new()
	tool.append_from(backing, 0, Transform3D(Basis.IDENTITY, Vector3(0, height / 2.0, -0.02)))
	tool.set_material(Blocks.material("#8f8a7a r1.0"))
	tool.commit(made)
	var tones: Array[String] = ["#7a4030 r0.95", "#8a4c38 r0.95", "#6c3a30 r0.95"]
	for tone: int in 3:
		var bricks := SurfaceTool.new()
		bricks.begin(Mesh.PRIMITIVE_TRIANGLES)
		dice.seed = 13
		for row: int in ceili(height / 0.075):
			for column: int in 7:
				var pick := dice.randi() % 3
				var x := -width / 2.0 - 0.1 + column * 0.205 + (0.1 if row % 2 == 1 else 0.0)
				var left := maxf(x - 0.097, -width / 2.0)
				var right := minf(x + 0.097, width / 2.0)
				var top := minf(row * 0.075 + 0.064, height)
				var out := dice.randf_range(0.0, 0.007)
				if pick != tone or right - left < 0.02:
					continue
				var one := BoxMesh.new()
				one.size = Vector3(right - left, top - row * 0.075, 0.03)
				bricks.append_from(one, 0, Transform3D(Basis.IDENTITY, Vector3((left + right) / 2.0, (top + row * 0.075) / 2.0, out - 0.008)))
		bricks.set_material(Blocks.material(tones[tone]))
		bricks.commit(made)
	return made


func swing(opening: bool, instant := false) -> void:
	if opening and not is_open and _opened and _hinge.rotation.y == 0.0: # Shut, so nobody can see it change.
		behind = (behind + 1) % 3
		_second_open = false
	_opened = _opened or opening
	_show()
	super(opening, instant)


func _use_second(_by: Player) -> void:
	_second_open = not _second_open
	sound("door_open" if _second_open else "door_close", Vector3.UP, -10.0, 1.05)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_second, "rotation:y", -1.7 if _second_open else 0.0, 0.8)


func _show() -> void:
	if _brick == null:
		return
	_brick.visible = behind != PAPER
	_paper.visible = behind == PAPER
	_second.visible = behind == DOOR
	_second.rotation.y = 0.0 if not _second_open else -1.7
	for area: Node in _second.find_children("*", "Interactable", true, false):
		(area as Interactable).enabled = behind == DOOR


func capture() -> Variant:
	return [is_open, behind, _opened]


func restore(state: Variant) -> void:
	_opened = state[2]
	behind = int(state[1])
	is_open = bool(state[0])
	swing(is_open, true)
	_show()
