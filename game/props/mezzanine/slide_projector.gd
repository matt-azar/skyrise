extends Prop
## A carousel projector left on its stand. It points along -Z, at a screen on the
## wall, and each press drops the next slide.

const SLIDES: Array[Array] = [
	["1_pit", "1.  The hole. March 1968."],
	["2_steel", "2.  Seventeen floors. Two weeks ahead of the drawings."],
	["3_beam", "3.  Lunch on 58. Everybody had just stepped away."],
	["4_glass", "4.  Glass to 41. August 1968."],
	["5_top", "5.  Topping out, floor 84. November 1967."],
	["6_lobby", "6.  Opening day. The doors had been open for an hour."],
	["7_done", "7.  Finished. Taken from the park by a visitor."],
	["8_room", "8.  This one is not labeled."],
]
const LENS := Vector3(0, 1.08, -0.2)

## How far away the wall is, from the prop's middle.
@export var throw := 3.0
## How high the middle of the picture is.
@export var height := 1.75
@export var picture_size := Vector2(2.1, 1.4)

var number := 0
var is_on := false

var _picture: MeshInstance3D
var _paint: StandardMaterial3D
var _drum: Node3D
var _lens_glow: MeshInstance3D
var _spill: OmniLight3D
var _fan: AudioStreamPlayer3D
var _power: Interactable
var _dropping := false


func _ready() -> void:
	remember()
	_drum = pivot(Vector3(0, 1.19, 0.02))
	cylinder(0.145, 0.045, Vector3.ZERO, "#1a1b1c r0.4", _drum)
	cylinder(0.04, 0.052, Vector3.ZERO, "#8a8c8e r0.35 m0.6", _drum)
	for i: int in 24:
		var slot := box(Vector3(0.004, 0.014, 0.05), Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0)) * 0.11 + Vector3.UP * 0.026, "#e4dfd0 r0.6" if i < SLIDES.size() else "#2c2e30 r0.5", _drum)
		slot.rotation.y = i * TAU / 24.0
	_lens_glow = cylinder(0.024, 0.004, LENS + Vector3(0, 0, -0.056), "#fff2d0 g4")
	_lens_glow.rotation.x = PI / 2.0
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sheet := QuadMesh.new()
	sheet.size = picture_size
	sheet.material = _paint
	_picture = part(sheet, Vector3(0, height, -throw))
	_spill = lamp(Vector3(0, height, -throw + 0.7), Color("ffe0b0"), 0.9, 3.6)
	_fan = loop("loop_slide_projector", LENS, -16.0, 9.0)
	_power = handle("", Vector3(0.1, 0.07, 0.08), Vector3(0.13, 1.06, 0.18), func(_player: Player) -> void:
		sound("switch", LENS, -8.0)
		_switch(not is_on))
	_power.name = "Power"
	var next := handle("Next slide", Vector3(0.09, 0.07, 0.08), Vector3(0.02, 1.06, 0.18), func(_player: Player) -> void: advance(1))
	next.name = "Next"
	var back := handle("Last slide", Vector3(0.09, 0.07, 0.08), Vector3(-0.09, 1.06, 0.18), func(_player: Player) -> void: advance(-1))
	back.name = "Back"
	for spot: Array in [[0.13, "#b8302a r0.4"], [0.02, "#d8d2c0 r0.4"], [-0.09, "#d8d2c0 r0.4"]]:
		rounded(Vector3(0.034, 0.02, 0.012), 0.004, Vector3(spot[0], 1.06, 0.172), spot[1])
	_switch(false)


func capture() -> Variant:
	return {"number": number, "on": is_on}


func restore(state: Variant) -> void:
	number = int(state.number)
	_drum.rotation.y = -number * TAU / 24.0
	_switch(state.on)


func advance(step: int) -> void:
	if _dropping:
		return
	_dropping = true
	number = posmod(number + step, SLIDES.size())
	sound("mezzanine/slide", LENS, -4.0)
	_picture.hide()
	var tween := create_tween()
	tween.tween_interval(0.12)
	tween.tween_property(_drum, "rotation:y", _drum.rotation.y - step * TAU / 24.0, 0.18)
	tween.tween_interval(0.12)
	await tween.finished
	_dropping = false
	if is_on:
		_show_slide()


func _switch(now: bool) -> void:
	is_on = now
	_power.prompt = "Switch off the projector" if now else "Switch on the projector"
	_lens_glow.visible = now
	_spill.visible = now
	_picture.visible = now
	if now:
		FloorManager.when_complete(_fan.play)
		_show_slide()
	else:
		_fan.stop()


func _show_slide() -> void:
	_paint.albedo_texture = load("res://art/mezzanine/slide_%s.jpg" % SLIDES[number][0])
	_picture.show()
	if is_inside_tree() and is_node_ready():
		Captions.say(self, SLIDES[number][1], 4.0)
		fact("slide:" + String(SLIDES[number][0]))
