extends Prop
## "The little window towards the back of the entry". Opening it lights the painting.

var is_open := false

var _leaves: Array[Node3D] = []
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/props/moby/inn_shutter.gdshader") as Shader
	MobyInnParts.panel(self, Vector2(0.72, 0.74), Vector3(0, 1.54, 0.012), glass)
	for bar: Array in [[Vector3(0.022, 0.72, 0.03), Vector3(0, 1.54, 0.03)], [Vector3(0.70, 0.022, 0.03), Vector3(0, 1.66, 0.03)], [Vector3(0.70, 0.022, 0.03), Vector3(0, 1.42, 0.03)]]:
		box(bar[0], bar[1], "moby_white_loose")
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.35, 1.54, 0.085))
		box(Vector3(0.345, 0.71, 0.022), Vector3(-side * 0.174, 0, 0), "moby_board_loose", hinge)
		for y: float in [-0.24, 0.24]:
			box(Vector3(0.32, 0.05, 0.012), Vector3(-side * 0.17, y, 0.016), "moby_beam_loose", hinge)
			box(Vector3(0.16, 0.02, 0.006), Vector3(-side * 0.08, y, 0.025), MobyInnParts.IRON, hinge)
		_leaves.append(hinge)
	_light = lamp(Vector3(0, 1.6, 0.9), Color("8fb0d8"), 0.0, 5.0)
	_handle = handle("", Vector3(0.8, 0.8, 0.16), Vector3(0, 1.54, 0.08), func(_player: Player) -> void:
		_set_open(not is_open)
		sound("moby_inn_shutter", Vector3(0, 1.54, 0.1), -6.0))
	_set_open(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_set_open(bool(state), true)


func _set_open(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the shutters" if now else "Open the little window"
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var seconds := 0.0 if instant else 1.1
	for i: int in 2:
		var turn := (deg_to_rad(-160.0) if i == 0 else deg_to_rad(160.0)) if now else 0.0
		if instant:
			_leaves[i].rotation.y = turn
		else:
			tween.tween_property(_leaves[i], "rotation:y", turn, seconds)
	_light.visible = true
	tween.tween_property(_light, "light_energy", 0.8 if now else 0.0, maxf(seconds, 0.01))
	tween.chain().tween_callback(func() -> void: _light.visible = is_open)
	for painting: Node in get_tree().get_nodes_in_group(&"moby_inn_painting"):
		(painting as MobyInnPainting).set_window(now, instant)
