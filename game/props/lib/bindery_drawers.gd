extends Prop
## A cabinet of ten type cases. Each drawer slides out with its type in it.

const COUNT := 10
const LOW := 0.082
const STEP := 0.096
const OUT := 0.4
const TRAY := "res://game/props/generated/lib_bindery_tray.tscn"

var _drawers: Array[Node3D] = []
var _open: Array[bool] = []
var _tweens: Array[Tween] = []


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var drawer := pivot(Vector3(0, LOW + i * STEP, 0))
		drawer.add_child((load(TRAY) as PackedScene).instantiate())
		var card := words(String(LibBinderyJob.data().drawers[COUNT - 1 - i]).get_slice(".", 0), 0.017, Vector3(-0.36, 0.049, 0.3035), Color("2a2620"), "serif", drawer)
		card.pixel_size *= minf(1.0, 0.17 / maxf(card.font.get_string_size(card.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * card.pixel_size, 0.01))
		card.visibility_range_end = 4.0
		handle("Open the drawer", Vector3(1.16, 0.09, 0.05), Vector3(0, 0.045, 0.31), _use.bind(i), drawer)
		_drawers.append(drawer)
		_open.append(false)
		_tweens.append(null)


func _use(_player: Player, i: int) -> void:
	_slide(i, not _open[i])
	sound("lib_bindery_drawer", _drawers[i].position, -5.0, randf_range(0.93, 1.05))
	if _open[i]:
		for k: int in COUNT: # One at a time, or the cabinet comes too.
			if k != i and _open[k]:
				_slide(k, false)
		Captions.say(self, String(LibBinderyJob.data().drawers[COUNT - 1 - i]), 3.0)


func _slide(i: int, now: bool, seconds := 0.5) -> void:
	_open[i] = now
	if now and not _drawers[i].has_node(^"Type"):
		_fill(i)
	(_drawers[i].get_child(2) as Interactable).prompt = "Close the drawer" if now else "Open the drawer"
	if _tweens[i] != null:
		_tweens[i].kill()
	if seconds <= 0.0:
		_drawers[i].position.z = OUT if now else 0.0
		return
	_tweens[i] = create_tween()
	_tweens[i].tween_property(_drawers[i], "position:z", OUT if now else 0.0, seconds).set_trans(Tween.TRANS_SINE)


## Type lying in the compartments, a different heap in every drawer.
func _fill(i: int) -> void:
	var type := MultiMeshInstance3D.new()
	type.name = "Type"
	type.multimesh = MultiMesh.new()
	type.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	type.multimesh.mesh = Blocks.box_mesh(Vector3(0.005, 0.005, 0.02), "#8d9196 r0.4 m0.7")
	var many := 0 if i == 1 else (90 if i == 0 else 420)
	type.multimesh.instance_count = many
	var dice := RandomNumberGenerator.new()
	dice.seed = 41 + i
	for k: int in many:
		var cell := Vector2(dice.randi() % 14, dice.randi() % 5)
		var at := Vector3((cell.x + dice.randf_range(0.2, 0.8)) / 14.0 * 1.15 - 0.575, 0.02 + dice.randf() * 0.008, -0.25 + (cell.y + dice.randf_range(0.2, 0.8)) * 0.104)
		type.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.7, 1.3)), at))
	type.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drawers[i].add_child(type)


func capture() -> Dictionary:
	return {"open": _open.find(true)}


func restore(state: Dictionary) -> void:
	for i: int in COUNT:
		_slide(i, i == int(state.get("open", -1)), 0.0)
