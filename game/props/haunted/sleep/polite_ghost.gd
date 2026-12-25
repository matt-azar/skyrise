class_name HauntedPoliteGhost
extends HauntedSleep
## A folded sheet with two holes in it. Lift it and it stands up, begs your
## pardon the first time, and folds itself again.

const TALL := 1.62

var is_up := false
var met := 0

var _figure: Node3D
var _folded: Node3D
var _use: Interactable
var _voice: Voice


func _ready() -> void:
	remember()
	_folded = pivot(Vector3(0, 0.47, 0))
	for i: int in 3:
		rounded(Vector3(0.42, 0.04, 0.32), 0.016, Vector3(0, 0.02 + 0.04 * i, 0), LINEN, _folded)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.026, 0.001), Vector2(0, 0.001)] as Array[Vector2], Vector3(side * 0.045, 0.1205, 0.03), "#060506 r1", _folded)
	fuse(_folded)
	_figure = pivot(Vector3(0, 0.42, 0))
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/haunted/sleep/bedsheet.gdshader") as Shader
	part(folded([Vector2(0.44, 0), Vector2(0.38, 0.25), Vector2(0.3, 0.6), Vector2(0.27, 0.95), Vector2(0.26, 1.12), Vector2(0.17, 1.24), Vector2(0.135, 1.34), Vector2(0.135, 1.44), Vector2(0.1, 1.55), Vector2(0.04, 1.61), Vector2(0.0, TALL)] as Array[Vector2],
			Vector2(1.0, 0.8), 8, 0.14, look), Vector3.ZERO, _figure)
	for side: float in [-1.0, 1.0]:
		var hole := part(HauntedShapes.sphere(Vector3(0.052, 0.08, 0.02), Blocks.material("#020202 r1"), 16), Vector3(side * 0.05, 1.4, 0.099), _figure)
		hole.rotation.y = side * 0.3
	_voice = Voice.add_to(self, Vector3(0, 1.8, 0.1))
	_use = handle("Take the top sheet", Vector3(0.5, 0.26, 0.42), Vector3(0, 0.56, 0), func(_player: Player) -> void: rise())
	_figure.hide()
	set_process(false)


func capture() -> Variant:
	return met


func restore(state: Variant) -> void:
	met = int(state)


func rise() -> void:
	if is_up:
		return
	is_up = true
	allow(_use, false)
	_folded.hide()
	_figure.show()
	_figure.scale = Vector3(0.7, 0.08, 0.6)
	set_process(true)
	sound("hotel_sheets", Vector3(0, 0.8, 0), -10.0, 0.7)
	var grow := create_tween().set_trans(Tween.TRANS_SINE)
	grow.tween_property(_figure, "scale", Vector3.ONE, 2.4)
	await grow.finished
	if met == 0:
		_voice.speak(VOICES + "sheet_2")
		await _voice.said
	met += 1
	if not await pause(1.5):
		return
	sound("hotel_sheets", Vector3(0, 0.8, 0), -10.0, 0.85)
	var shrink := create_tween().set_trans(Tween.TRANS_SINE)
	shrink.tween_property(_figure, "scale", Vector3(0.6, 0.06, 0.5), 1.5)
	await shrink.finished
	_figure.hide()
	_folded.show()
	set_process(false)
	is_up = false
	allow(_use, true)


## Hangs in the air.
func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_figure.position.y = 0.42 + 0.03 * sin(t * 1.3)
