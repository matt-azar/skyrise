class_name LabFilesSlideProjector
extends Prop
## The colonel's slides, and the tape of him talking about them.

const LENS := Vector3(0.0, 0.13, 0.24)

var number := 0
var is_lit := false

var _screen: LabFilesScreen
var _tray: Node3D
var _switch: Interactable
var _next: Interactable
var _back: Interactable
var _fan: AudioStreamPlayer3D
var _glow: MeshInstance3D
var _away := 0.0


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	add_to_group(&"lab_files_slides")
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.26, 0.15, 0.34), 0.03, Vector3(0, 0.1, 0), "#c9c0a6 r0.45")
	art.rounded(Vector3(0.264, 0.05, 0.344), 0.02, Vector3(0, 0.05, 0), "#4a453b r0.5")
	art.cylinder(0.033, 0.1, Vector3(0, 0.13, 0.19), "#1d1d1c r0.4", Vector3(90, 0, 0), 22)
	art.cylinder(0.038, 0.02, Vector3(0, 0.13, 0.225), "#a9adae r0.35 m0.85", Vector3(90, 0, 0), 22)
	for i: int in 7:
		art.box(Vector3(0.09, 0.004, 0.006), Vector3(-0.06, 0.176, -0.13 + i * 0.013), "#4a453b r0.5")
	art.box(Vector3(0.07, 0.03, 0.4), Vector3(0.09, 0.18, 0), "#4a453b r0.5")
	for i: int in 4:
		art.cylinder(0.012, 0.014, Vector3(0.1 if i % 2 else -0.1, 0.007, 0.13 if i < 2 else -0.13), "#1a1a1b r0.9", Vector3.ZERO, 10)
	art.text("SIGHTINGS 1-7", 0.02, Vector3(0, 0.1, -0.1715), "#26282a r0.6", "sign", Vector3(0, 180, 0))
	part(art.build(), Vector3.ZERO)
	_tray = pivot(Vector3(0.09, 0.2, 0))
	var slides := LabFilesArt.new()
	slides.box(Vector3(0.062, 0.012, 0.3), Vector3(0, 0, 0), "#1d1d1c r0.5")
	for i: int in 11:
		slides.box(Vector3(0.05, 0.05, 0.003), Vector3(0, 0.028, -0.125 + i * 0.024), "#e6dfc9 r0.9" if i != 4 else "#d5b9a0 r0.9")
		slides.box(Vector3(0.05, 0.004, 0.0032), Vector3(0, 0.05, -0.125 + i * 0.024), "#8a3f2e r0.8")
	part(slides.build(), Vector3.ZERO, _tray)
	var button := LabFilesArt.new()
	for i: int in 3:
		button.cylinder(0.012, 0.01, Vector3(-0.07 + i * 0.07, 0.153, -0.14), ["#a81f6b r0.5", "#e4dfcd r0.4", "#e4dfcd r0.4"][i], Vector3.ZERO, 14)
	part(button.build(), Vector3(0, 0.024, 0))
	_glow = ball(0.026, LENS + Vector3(0, 0, -0.015), "#fff3da g5")
	_switch = handle("Turn on the slides", Vector3(0.06, 0.05, 0.08), Vector3(-0.07, 0.185, -0.15), func(_player: Player) -> void: light(not is_lit))
	_switch.name = "Lamp"
	_next = handle("Next slide", Vector3(0.06, 0.05, 0.08), Vector3(0.0, 0.185, -0.15), func(_player: Player) -> void: turn(1))
	_next.name = "Next"
	_back = handle("Previous slide", Vector3(0.06, 0.05, 0.08), Vector3(0.07, 0.185, -0.15), func(_player: Player) -> void: turn(-1))
	_back.name = "Back"
	_fan = loop("loop_slide_projector", Vector3.ZERO, -20.0, 8.0)
	set_process(false)
	_show()
	FloorManager.when_complete(func() -> void: _screen = LabFilesScreen.of(self))


func capture() -> Variant:
	return number


func restore(state: Variant) -> void:
	number = clampi(int(state), 0, LabFilesSlide.COUNT - 1)
	_show()


func light(on: bool) -> void:
	if on == is_lit or on and _screen == null:
		return
	is_lit = on
	_away = 0.0
	sound("lab_files_lamp", Vector3(-0.07, 0.18, -0.15), -8.0)
	if on:
		if _screen.showing == "film":
			for node: Node in get_parent().get_children():
				if node is LabFilesProjector:
					(node as LabFilesProjector).light(false)
		_screen.paint.set_shader_parameter("blur", 0.0)
		_screen.paint.set_shader_parameter("burn", 0.0)
		_screen.slide.show_slide(number)
		_screen.throw("slides", to_global(LENS))
		_fan.play()
		_tell()
		if not _screen.is_dim:
			Captions.say(self, "Turn down the room lights to see the picture.")
	else:
		_fan.stop()
		if _screen.showing == "slides":
			_screen.throw("")
			_screen.voice.quiet()
	set_process(on)
	_show()


func turn(by: int) -> void:
	number = posmod(number + by, LabFilesSlide.COUNT)
	sound("lab_files_slide_change", Vector3(0.09, 0.2, 0), -6.0)
	_show()
	if not is_lit:
		return
	_screen.throw("")
	await get_tree().create_timer(0.28, false).timeout
	if is_lit:
		_screen.slide.show_slide(number)
		_screen.throw("slides", to_global(LENS))
		_tell()


## Goes to a slide, for pictures.
func jump(to: int) -> void:
	_screen = LabFilesScreen.of(self)
	number = to
	_screen.dim(true)
	light(true)


func _tell() -> void:
	if number < LabFilesSlide.COUNT - 1:
		_screen.voice.speak("lab_files/slide_%d" % (number + 1))
	else:
		_screen.voice.quiet()


func _process(delta: float) -> void:
	_away = 0.0 if LabFilesKit.in_briefing(self, 2.5) else _away + delta
	if _away > 5.0:
		light(false)
		_screen.dim(false)


func _show() -> void:
	_glow.visible = is_lit
	_switch.prompt = "Turn off the slides" if is_lit else "Turn on the slides"
	create_tween().tween_property(_tray, "position:z", 0.12 - number * 0.024, 0.25)
