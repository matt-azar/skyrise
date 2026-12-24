extends HauntedProp
## A music box with a moth that turns to the start of the waltz, and slows as the
## spring runs down. A strip of the last page is folded in its lid.

const SPRING := 34.0

@export var strip := 0

var open := false

var _lid: Node3D
var _moth: Node3D
var _drum: Node3D
var _music: AudioStreamPlayer3D
var _handle: Interactable
var _left := 0.0
var _paper: HauntedWaltzStrip


func _ready() -> void:
	var wood := "haunted_wood"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.3, 0.09, 0.012), Vector3(0, 0.055, side * 0.094), wood)
		box(Vector3(0.012, 0.09, 0.2), Vector3(side * 0.144, 0.055, 0), wood)
		for end: float in [-1.0, 1.0]:
			ball(0.012, Vector3(side * 0.13, 0.008, end * 0.085), "haunted_brass")
	box(Vector3(0.28, 0.006, 0.18), Vector3(0, 0.05, 0), "haunted_velvet_plum")
	_drum = pivot(Vector3(-0.055, 0.073, 0.03))
	cylinder(0.016, 0.13, Vector3.ZERO, "#b9903e r0.25 m1", _drum).rotation.z = PI / 2.0
	for i: int in 40:
		var a := i * 2.4
		box(Vector3(0.0015, 0.0025, 0.0015), Vector3(-0.06 + i * 0.003, cos(a) * 0.0165, sin(a) * 0.0165), "#e6d8b0 r0.3 m1", _drum)
	for i: int in 22:
		box(Vector3(0.0035, 0.0015, 0.03 - i * 0.0006), Vector3(-0.115 + i * 0.0055, 0.075, 0.062), "#c8c8c4 r0.25 m1")
	_moth = pivot(Vector3(0.085, 0.055, 0))
	cylinder(0.034, 0.005, Vector3.ZERO, "#8fa6a8 r0.08 m0.9", _moth)
	cylinder(0.0015, 0.05, Vector3(0, 0.025, 0), "haunted_brass", _moth)
	part(HauntedShapes.sphere(Vector3(0.008, 0.032, 0.008), Blocks.material("#2a2024 r0.6"), 10), Vector3(0, 0.058, 0), _moth)
	for side: float in [-1.0, 1.0]:
		var wing := part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0.0), Vector2(side * 0.012, -0.018), Vector2(side * 0.022, -0.012), Vector2(side * 0.018, 0.0), Vector2(side * 0.036, 0.016), Vector2(side * 0.032, 0.026), Vector2(0, 0.012)]), 0.0012, Blocks.material("#e6d3a0 r0.6")), Vector3(0, 0.056, 0), _moth)
		wing.rotation.y = side * 0.4
	_lid = pivot(Vector3(0, 0.1, -0.1))
	box(Vector3(0.306, 0.014, 0.206), Vector3(0, 0.008, 0.1), wood, _lid)
	box(Vector3(0.27, 0.002, 0.17), Vector3(0, 0.0, 0.1), "haunted_velvet_plum", _lid)
	box(Vector3(0.03, 0.022, 0.004), Vector3(0, 0.0, 0.205), "haunted_brass", _lid)
	_paper = HauntedWaltzStrip.add_to(_lid, strip, Vector3(0, -0.004, 0.1), Vector3(PI / 2.0, 0, 0))
	_paper.set_open(false)
	_music = loop("loop_haunted_parlor_box", Vector3(0, 0.1, 0), -7.0, 14.0)
	_handle = handle("Open the music box", Vector3(0.32, 0.12, 0.23), Vector3(0, 0.06, 0), func(_by: Player) -> void: set_open(not open))
	set_process(false)
	Blocks.light_from_probes(self)


func set_open(now: bool) -> void:
	open = now
	_handle.prompt = "Close the music box" if now else "Open the music box"
	create_tween().tween_property(_lid, ^"rotation:x", -1.95 if now else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	sound("haunted_parlor_tick", Vector3(0, 0.1, 0), -12.0, 0.6)
	_paper.set_open(now)
	if now:
		sound("hotel_crank", Vector3.ZERO, -16.0, 1.6)
		_left = SPRING
		_music.play()
		set_process(true)
	else:
		_music.stop()
		set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	var pace := clampf(_left / 9.0, 0.0, 1.0) ** 0.5
	if pace <= 0.35:
		_music.stop()
		set_process(false)
		return
	_music.pitch_scale = pace
	_moth.rotation.y += delta * 1.6 * pace
	_drum.rotation.x += delta * 0.5 * pace
