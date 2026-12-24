extends Prop
## The slide projector on its stand, with the course called Sitting and Looking.

const LENS := Vector3(0, 1.02, -0.24)

var on := false
var slide := 0
var shown: Array = [] # How often each slide has been up.

var _station: PropStation
var _tray: Node3D
var _fan: AudioStreamPlayer3D
var _glass: StandardMaterial3D
var _switch: Interactable
var _busy := false


func _ready() -> void:
	remember()
	shown.resize(SecurityTrainingSlides.COUNT)
	shown.fill(0)
	_tray = pivot(Vector3(0.02, 1.105, 0.02))
	lathe([Vector2(0.03, 0), Vector2(0.125, 0), Vector2(0.13, 0.006), Vector2(0.13, 0.012), Vector2(0.03, 0.012)], Vector3.ZERO, "#1a1c1b r0.4", _tray)
	for i: int in 24:
		var mount := box(Vector3(0.003, 0.045, 0.05), Basis(Vector3.UP, TAU * i / 24.0) * Vector3(0, 0.034, 0.092), "#e8e0c6 r0.8", _tray)
		mount.rotation.y = TAU * i / 24.0
	_glass = Blocks.paint("#8fb0c0 r0.1").duplicate() as StandardMaterial3D
	var lens := cylinder(0.03, 0.006, LENS + Vector3(0, 0, -0.012), "#8fb0c0 r0.1")
	(lens.mesh as CylinderMesh).material = _glass
	lens.rotation.x = PI / 2.0
	_fan = loop("loop_security_training_fan", LENS, -18.0, 9.0)
	_switch = handle("", Vector3(0.1, 0.12, 0.16), Vector3(0.2, 1.02, 0.04), func(_player: Player) -> void: switch(not on))
	_station = station("Run the slides", "[A] [D]  Slides      [Space]  Lamp", Vector3(0.32, 0.3, 0.42), Vector3(0, 1.08, 0.03), Vector3(0.0, 1.62, 0.1), Vector3(0, 1.96, -4.0))
	_station.field_of_view = 34.0
	_station.began.connect(func() -> void: switch(true))
	_station.pressed.connect(_on_pressed)
	FloorManager.when_complete(_show)


func switch(now: bool) -> void:
	if on == now:
		return
	on = now
	sound("security_training_button", LENS, -6.0, 0.8)
	_show()


func turn(step: int) -> void:
	if _busy or not on:
		return
	_busy = true
	slide = posmod(slide + step, SecurityTrainingSlides.COUNT)
	sound("security_training_slide", LENS, -6.0)
	var swing := create_tween()
	swing.tween_property(_tray, "rotation:y", _tray.rotation.y - step * TAU / 24.0, 0.28)
	swing.tween_callback(func() -> void:
		_busy = false
		_show())


func _show() -> void:
	_switch.prompt = "Turn off the projector" if on else "Turn on the projector"
	_glass.emission_enabled = on
	_glass.emission = Color("fff0c8")
	_glass.emission_energy_multiplier = 3.0
	_fan.playing = on
	var screen := SecurityTrainingScreen.of(self)
	if screen == null:
		return
	if not screen.taken.is_connected(_on_taken):
		screen.taken.connect(_on_taken)
	if on:
		screen.show_page(self, SecurityTrainingSlides.paint.bind(slide, int(shown[slide])))
		shown[slide] = int(shown[slide]) + 1
	else:
		screen.leave(self)


func _on_taken(by: Object) -> void:
	if by != null and by != self and on: # The examination needs the screen.
		on = false
		_switch.prompt = "Turn on the projector"
		_glass.emission_enabled = false
		_fan.playing = false


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)
	elif event.is_action_pressed(&"fire"):
		switch(not on)


func capture() -> Dictionary:
	return {"on": on, "slide": slide, "shown": shown.duplicate()}


func restore(state: Dictionary) -> void:
	on = bool(state.get("on", false))
	slide = clampi(int(state.get("slide", 0)), 0, SecurityTrainingSlides.COUNT - 1)
	var was: Array = state.get("shown", [])
	for i: int in mini(was.size(), shown.size()):
		shown[i] = int(was[i])
	FloorManager.when_complete(_show)
