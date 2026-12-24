extends Prop
## The filmstrip projector and its record. Twelve pictures and a beep for each. The
## origin is the projector's stand, and the screen hangs `throw` meters away at -Z.

const FRAMES := 12

@export var throw := 7.0
@export var screen_height := 1.55

var frame := -1

var _station: PropStation
var _screen: MeshInstance3D
var _beam: SpotLight3D
var _paper: StandardMaterial3D
var _voice: Voice
var _fan: AudioStreamPlayer3D
var _bulb: MeshInstance3D


func _ready() -> void:
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.15, 0.15]:
			box(Vector3(0.025, 0.86, 0.025), Vector3(x, 0.43, z), "steel")
	box(Vector3(0.5, 0.025, 0.4), Vector3(0, 0.87, 0), "#6d7a6c r0.5")
	box(Vector3(0.5, 0.025, 0.4), Vector3(0, 0.35, 0), "#6d7a6c r0.5")
	rounded(Vector3(0.15, 0.17, 0.26), 0.02, Vector3(-0.08, 0.98, 0), "#5d6a70 r0.4 m0.3")
	cylinder(0.035, 0.12, Vector3(-0.08, 1.0, -0.18), "#16171a r0.35").rotation.x = PI / 2.0
	cylinder(0.03, 0.03, Vector3(-0.08, 1.1, 0.04), "#16171a r0.35")
	rounded(Vector3(0.24, 0.06, 0.26), 0.01, Vector3(0.14, 0.915, 0.02), "#7a3a30 r0.5")
	cylinder(0.1, 0.006, Vector3(0.13, 0.95, 0.02), "#16171a r0.25")
	BarMesh.merge(self)
	Blocks.add_shape(self, "Solid", Vector3(0.5, 0.9, 0.4), Vector3(0, 0.45, 0))
	_bulb = cylinder(0.028, 0.004, Vector3(-0.08, 1.0, -0.242), "#fff4dc r0.2 g3")
	_bulb.rotation.x = PI / 2.0
	var wide := 2.0
	_screen = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, wide * 0.75)
	_paper = VaultKit.paper("lecture.jpg", Rect2(0, 0, 0.25, 1.0 / 3.0), 1.1).duplicate() as StandardMaterial3D
	_screen.mesh = quad
	_screen.position = Vector3(0, screen_height, -throw)
	add_child(_screen)
	box(Vector3(wide + 0.12, wide * 0.75 + 0.12, 0.02), Vector3(0, screen_height, -throw - 0.015), "#d9d6cc r0.8")
	cylinder(0.035, wide + 0.2, Vector3(0, screen_height + wide * 0.375 + 0.09, -throw), "#3a423a r0.5").rotation.z = PI / 2.0
	_beam = SpotLight3D.new()
	_beam.position = Vector3(-0.08, 1.05, -0.4)
	_beam.look_at_from_position(_beam.position, Vector3(0, screen_height, -throw), Vector3.UP)
	_beam.light_color = Color("ffeccc")
	_beam.light_energy = 1.2
	_beam.spot_range = throw + 2.0
	_beam.spot_angle = 13.0
	_beam.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_beam)
	_station = station("Watch the lecture", "[D] [Space]  Next picture      [A]  Back      [Esc]  Leave it", Vector3(0.52, 0.4, 0.44), Vector3(0, 1.0, 0), Vector3(0.35, 1.5, 0.3), Vector3(0, screen_height, -throw))
	_station.field_of_view = 34.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		if frame < 0:
			show_frame(0))
	_station.finished.connect(func() -> void: show_frame(-1))
	_voice = Voice.add_to(self, Vector3(0.14, 1.0, 0), 2.0)
	_fan = loop("loop_slide_projector", Vector3(-0.08, 1.0, 0), -14.0, 9.0)
	Basement.of(self).power_changed.connect(func(on: bool) -> void:
		if not on:
			show_frame(-1))
	show_frame(-1)


func show_frame(now: int) -> void:
	if now >= 0 and not Basement.of(self).power():
		Captions.say(self, "No power. The first picture is dark.")
		now = -1
	var was := frame
	frame = now
	var lit := now >= 0
	_screen.material_override = _paper if lit else Blocks.material("#e6e3d8 r0.8")
	_beam.visible = lit
	_bulb.visible = lit
	if not lit:
		_voice.quiet()
		if was >= 0:
			_fan.stop()
		return
	_paper.uv1_offset = Vector3((now % 4) / 4.0, floorf(now / 4.0) / 3.0, 0)
	if not _fan.playing:
		_fan.play()
	if was >= 0:
		sound("vault_beep", Vector3(0.14, 1.0, 0), -16.0)
		sound("slide_click", Vector3(-0.08, 1.0, 0), -12.0)
	_voice.speak("basement_vault/lecture_%d" % (now + 1))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire"):
		show_frame((frame + 1) % FRAMES)
	elif event.is_action_pressed(&"left"):
		show_frame(maxi(frame - 1, 0))
