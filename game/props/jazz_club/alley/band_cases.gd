extends Prop
## Cases waiting to be carried in. Two of them open.

var opened := false

var _lid: Node3D
var _use: Interactable
var _inside: Node3D
var _look: Interactable


func _ready() -> void:
	remember()
	# A trumpet case on top of the pile, with its lid on the hinge at the back.
	var at := Vector3(-0.12, 0.37, 0.24)
	var hide := "#5a3a26 r0.55"
	_inside = pivot(at)
	box(Vector3(0.52, 0.012, 0.24), Vector3(0, 0.006, 0), hide, _inside)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.52, 0.08, 0.01), Vector3(0, 0.04, side * 0.115), hide, _inside)
		box(Vector3(0.01, 0.08, 0.22), Vector3(side * 0.255, 0.04, 0), hide, _inside)
	box(Vector3(0.5, 0.05, 0.22), Vector3(0, 0.034, 0), "#5a2030 r0.95", _inside)
	# A mute, a bottle of valve oil, a folded handkerchief and a mouthpiece
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.044, 0), Vector2(0.046, 0.01), Vector2(0.022, 0.12), Vector2(0.0, 0.122)]), Blocks.material("#aeb3b4 r0.3 m0.9"), 18), Vector3(-0.11, 0.1, 0.0), _inside).rotation.z = PI / 2.0
	rounded(Vector3(0.09, 0.012, 0.09), 0.004, Vector3(0.0, 0.066, 0.03), "#e8e0d0 r0.95", _inside).rotation.y = 0.2
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.05), Vector2(0.006, 0.056), Vector2(0.006, 0.07), Vector2(0, 0.071)]), Blocks.material("#7a4a1e r0.15"), 12), Vector3(0.13, 0.072, -0.05), _inside).rotation.z = PI / 2.0
	rounded(Vector3(0.1, 0.002, 0.065), 0.001, Vector3(0.17, 0.062, 0.04), "#efe6cc r0.8", _inside).rotation.y = -0.3
	_lid = pivot(at + Vector3(0, 0.08, -0.12))
	rounded(Vector3(0.53, 0.055, 0.245), 0.014, Vector3(0, 0.0275, 0.12), hide, _lid)
	box(Vector3(0.49, 0.004, 0.21), Vector3(0, 0.001, 0.12), "#5a2030 r0.95", _lid)
	words("T. MARSH\nTRUMPET", 0.03, Vector3(0, 0.0558, 0.12), Color("e6dabd"), "sign", _lid).rotation.x = -PI / 2.0
	for x: float in [-0.17, 0.17]:
		rounded(Vector3(0.03, 0.035, 0.008), 0.003, Vector3(x, 0.01, 0.246), "#b8924e r0.32 m0.9", _lid)
	words("HATCH", 0.09, Vector3(0.83, 0.33, 0.4065), Color("e6dabd"), "sign")
	words("FRAGILE\n(ask me how I know)", 0.034, Vector3(-0.98, 0.42, 0.3), Color("e6dabd"), "hand")
	_use = handle("", Vector3(0.54, 0.16, 0.28), at + Vector3(0, 0.07, 0.01), func(_by: Player) -> void:
		opened = not opened
		_show(false))
	_look = handle("Read the card", Vector3(0.13, 0.05, 0.09), at + Vector3(0.17, 0.09, 0.05), func(_by: Player) -> void:
		Captions.say(self, "\"Teddy: the downbeat is at nine. This is printed on a card because telling you has not worked. C.V.\"", 6.0))
	handle("Thump the drum case", Vector3(0.62, 0.62, 0.28), Vector3(0.83, 0.32, 0.28), func(_by: Player) -> void:
		sound("bowling_music_kick", Vector3(0.83, 0.3, 0.3), -4.0, 0.8))
	_show(true)


func _show(instant: bool) -> void:
	_use.prompt = "Close the case" if opened else "Open the trumpet case"
	_use.position = Vector3(-0.12, 0.44, 0.25) if not opened else Vector3(-0.12, 0.62, 0.1)
	_inside.visible = true
	LullAlley.allow(_look, opened)
	var angle := -1.85 if opened else 0.0
	if instant:
		_lid.rotation.x = angle
		return
	sound("airport_latch", Vector3(-0.12, 0.45, 0.3), -8.0)
	create_tween().tween_property(_lid, ^"rotation:x", angle, 0.5).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	opened = bool(state)
	_show(true)
