extends PenthouseKitchenProp
## A painting that never hangs straight for long, with a lamp over it.

const PICTURE := "res://art/textures/penthouse_kitchen/supper.jpg"
const SIZE := Vector2(1.6, 1.0)

var crooked := true

var _frame: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_frame = pivot(Vector3(0, SIZE.y / 2.0, 0))
	var parts: Array = [[Blocks.box_mesh(Vector3(SIZE.x + 0.1, SIZE.y + 0.1, 0.012), "#1a1410 r0.8"), Vector3(0, 0, 0.006)]]
	for i: int in 3:
		var edge := 0.034 - i * 0.008
		var out := 0.085 - i * 0.03
		var tint: String = ["pent_walnut", "pent_brass", "#14201c r0.4"][i]
		for side: float in [-1.0, 1.0]:
			parts.append([Blocks.box_mesh(Vector3(0.03, SIZE.y + out * 2.0, edge), tint), Vector3(side * (SIZE.x / 2.0 + out - 0.015), 0, 0.012 + edge / 2.0)])
			parts.append([Blocks.box_mesh(Vector3(SIZE.x + out * 2.0, 0.03, edge), tint), Vector3(0, side * (SIZE.y / 2.0 + out - 0.015), 0.012 + edge / 2.0)])
	show_mesh(PenthouseLarder.gather(parts), Vector3.ZERO, _frame)
	var quad := QuadMesh.new()
	quad.size = SIZE
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(PICTURE) as Texture2D
	paint.roughness = 0.55
	paint.emission_enabled = true # Keeps the picture readable in the lamplight.
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.12
	quad.material = paint
	show_mesh(quad, Vector3(0, 0, 0.0145), _frame)
	_handle = handle("", Vector3(SIZE.x, SIZE.y, 0.08), Vector3(0, SIZE.y / 2.0, 0.04), _use)
	mind_visits()
	_show(true)


func capture() -> Variant:
	return crooked


func restore(state: Variant) -> void:
	crooked = bool(state)
	_show(true)


func _use(_player: Player) -> void:
	if crooked:
		crooked = false
		sound("click", Vector3(0, 0.5, 0), -14.0, 0.7)
		_show()
		Captions.say(self, "\"Supper, Level 80.\" Straight again.")
	else:
		Captions.say(self, "\"Supper, Level 80.\" One window is lit. It is this one.")


func _left_alone() -> void:
	crooked = true
	_show(true)


func _show(instant := false) -> void:
	_handle.prompt = "Straighten the picture" if crooked else "Look at the picture"
	var to := -0.045 if crooked else 0.0
	if instant:
		_frame.rotation.z = to
	else:
		create_tween().tween_property(_frame, "rotation:z", to, 0.4).set_trans(Tween.TRANS_SINE)
