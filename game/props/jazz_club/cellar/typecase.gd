class_name LullCellarTypeCase
extends Prop
## A cabinet of type. Each drawer slides out and is full of letters.

const FACES: Array[Array] = [["DECO, 24 POINT", "deco", "For labels that intend to be drunk."], ["OLD FACE", "serif", "For labels that intend to be believed."], ["SCRIPT", "script", "For Château. The little hats are in the corner."], ["TYPEWRITER", "typed", "For letters from lawyers, should one be needed."], ["ORNAMENTS", "bold", "Bells, lions, grapes, and one very small elevator."]]
const FIRST := 1.0
const EACH := 0.17

var open_drawer := -1

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	for i: int in FACES.size():
		var drawer := pivot(Vector3(0, FIRST - i * EACH, 0.0))
		var weld := BowlingAssembly.new()
		weld.rounded(Vector3(1.02, 0.15, 0.022), 0.005, Vector3(0, 0, 0.262), "jazz_wood_loose")
		weld.box(Vector3(0.98, 0.01, 0.46), Vector3(0, -0.05, 0.02), "#4a3422 r0.85")
		for j: int in 9:
			weld.box(Vector3(0.006, 0.035, 0.46), Vector3(-0.48 + j * 0.12, -0.03, 0.02), "#6b4a2e r0.8")
		for j: int in 5:
			weld.box(Vector3(0.98, 0.035, 0.006), Vector3(0, -0.03, -0.205 + j * 0.112), "#6b4a2e r0.8")
		for j: int in 170: # Sorts.
			weld.box(Vector3(0.007, 0.012, 0.018), Vector3(dice.randf_range(-0.47, 0.47), -0.037 + dice.randf() * 0.008, dice.randf_range(-0.19, 0.23)), "#85878c r0.35 m0.75", Vector3(dice.randf_range(-30, 30), dice.randf() * 360, 0))
		weld.box(Vector3(0.2, 0.045, 0.004), Vector3(-0.25, 0.01, 0.2745), "#e6dabd r0.85")
		for x: float in [0.12, 0.36]:
			weld.tube([Vector3(x - 0.05, 0.02, 0.272), Vector3(x - 0.045, 0.0, 0.295), Vector3(x + 0.045, 0.0, 0.295), Vector3(x + 0.05, 0.02, 0.272)], 0.005, "#b8924e r0.35 m0.85", 6)
		part(weld.build(), Vector3.ZERO, drawer)
		var face := Lettering.font(FACES[i][1])
		var wide := face.get_string_size(FACES[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.024 / 64.0
		RomeStreet.paint(words(FACES[i][0], 0.024 * minf(1.0, 0.18 / wide), Vector3(-0.25, 0.01, 0.277), Color("2a2520"), FACES[i][1], drawer)).visibility_range_end = 6.0
		_drawers.append(drawer)
		_handles.append(handle("Open the drawer", Vector3(1.02, 0.15, 0.06), Vector3(0, 0, 0.28), func(_by: Player) -> void: _use(i), drawer))


func _use(which: int) -> void:
	open_drawer = -1 if open_drawer == which else which
	sound("jazz_cellar_drawer", _drawers[which].position, -7.0, 0.8)
	if open_drawer == which:
		Captions.say(self, FACES[which][2])
	_show()


func _show(instant := false) -> void:
	for i: int in _drawers.size():
		_handles[i].prompt = "Close the drawer" if i == open_drawer else "Open the drawer"
		var goal := 0.34 if i == open_drawer else 0.0
		if instant:
			_drawers[i].position.z = goal
		else:
			create_tween().tween_property(_drawers[i], ^"position:z", goal, 0.4).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return open_drawer


func restore(state: Variant) -> void:
	open_drawer = clampi(int(state), -1, FACES.size() - 1)
	_show(true)
