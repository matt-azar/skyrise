extends Prop
## The colonel's lectern: his notes, a microphone that is on, and a lamp over the page.

var _is_live := false
var _lit := true
var _light: Interactable
var _bulb: MeshInstance3D
var _says := 0


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	var art := LabFilesArt.new()
	art.tube([Vector3(0.2, 1.1, -0.14), Vector3(0.2, 1.24, -0.12), Vector3(0.17, 1.33, 0.0), Vector3(0.15, 1.35, 0.05)], 0.006, "#a9adae r0.3 m0.85")
	art.rounded(Vector3(0.045, 0.045, 0.08), 0.02, Vector3(0.143, 1.355, 0.08), "#a9adae r0.35 m0.85")
	for i: int in 5:
		art.box(Vector3(0.046, 0.003, 0.03), Vector3(0.143, 1.34 + i * 0.008, 0.1), "#26282a r0.5")
	art.tube([Vector3(-0.24, 1.08, 0.2), Vector3(-0.24, 1.26, 0.2)], 0.006, "#b08d4a r0.35 m0.85")
	art.tube([Vector3(-0.24, 1.26, 0.2), Vector3(0.0, 1.27, 0.2)], 0.006, "#b08d4a r0.35 m0.85")
	art.prism(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.018, 0.03), Vector2(-0.018, 0.03)]), 0.3, Vector3(0.0, 1.25, 0.19), "#3d4a3c r0.4 m0.4", Vector3(0, 90, 0))
	# The Annex's mark on the front: a door with a light by it
	art.lathe([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.006), Vector2(0.0, 0.006)], Vector3(0, 0.62, 0.216), "#b08d4a r0.4 m0.8", Vector3(90, 0, 0), 40)
	art.box(Vector3(0.07, 0.13, 0.004), Vector3(-0.02, 0.61, 0.224), "#26282a r0.6")
	art.ball(Vector3(0.028, 0.028, 0.01), Vector3(0.05, 0.655, 0.224), "#f4ecd0 r0.4")
	art.text("WEIGHTS AND MEASURES", 0.032, Vector3(0, 0.4, 0.217), "#d9b766 r0.4", "sign")
	art.text("ANNEX", 0.026, Vector3(0, 0.36, 0.217), "#d9b766 r0.4", "sign")
	part(art.build(), Vector3.ZERO)
	_bulb = box(Vector3(0.026, 0.004, 0.28), Vector3(0, 1.249, 0.19), "#ffd9a0 g3")
	_bulb.rotation.y = PI / 2
	var paper := LabFilesKit.document("speech", Vector3(-0.05, 1.127, 0.0), self, PI)
	paper.rotation = Vector3(deg_to_rad(-14.0), PI, 0)
	paper.name = "Speech"
	handle("Speak into it", Vector3(0.11, 0.12, 0.16), Vector3(0.145, 1.35, 0.07), _speak).name = "Microphone"
	_light = handle("Turn off the lamp", Vector3(0.32, 0.07, 0.08), Vector3(0, 1.27, 0.2), func(_player: Player) -> void:
		_lit = not _lit
		sound("lab_files_lamp", Vector3(0, 1.2, 0.2), -10.0, 1.2)
		_show())
	_light.name = "Lamp"
	_show()


func capture() -> Variant:
	return _lit


func restore(state: Variant) -> void:
	_lit = bool(state)
	_show()


func _show() -> void:
	_bulb.visible = _lit
	_light.prompt = "Turn off the lamp" if _lit else "Turn on the lamp"


func _speak(_player: Player) -> void:
	_is_live = not _is_live
	if _is_live:
		sound("lab_files_mic", Vector3(0.1, 1.9, 1.0), -4.0)
		Captions.say(self, "It is on. The empty chairs give you their attention.")
		return
	_says += 1
	if _says % 3 == 0:
		sound("lab_files_feedback", Vector3(0.1, 1.9, 1.0), -12.0)
		Captions.say(self, "It objects.")
	else:
		sound("lab_files_breath", Vector3(0.1, 1.9, 1.0), -2.0)
		Captions.say(self, ["You breathe. The room breathes a little after.", "You say nothing. It carries beautifully."][_says % 2])
