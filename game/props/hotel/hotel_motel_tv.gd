class_name HotelMotelTv
extends Prop
## A tube television with rabbit ears. One of its stations is the hotel's hall,
## as it is now, from a corner where there is no camera.

const NUMBERS: Array[int] = [2, 6, 7, 9, 13]
const SOUNDS: Array[String] = ["loop_hotel_odd_static", "loop_hotel_odd_tone", "loop_hotel_odd_static", "loop_hotel_odd_road", "loop_ventilation"]
const LOUD: Array[float] = [-19.0, -30.0, -40.0, -13.0, -14.0]
const SNOW: Array[float] = [0.94, 0.06, 0.08, 0.10, 0.16]
const HALL_FROM := Vector3(-9.4, 3.15, 14.3) # On the hotel's lowest storey.
const HALL_TO := Vector3(2.0, 0.6, 3.0)
const LIFE := 0.1 # Seconds between pictures from the hall.

var on := false
var channel := 0

var _glass: ShaderMaterial
var _picture: HotelMotelScreen
var _screen: SubViewport
var _hall: SubViewport
var _hall_camera: Camera3D
var _knob: Node3D
var _speakers: Array[AudioStreamPlayer3D] = []
var _voice: Voice
var _glow: OmniLight3D
var _power: Interactable
var _warm := 0.0
var _next := 0.0
var _talk := 0.0


func _ready() -> void:
	remember()
	_screen = SubViewport.new()
	_screen.size = Vector2i(256, 192)
	_screen.disable_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_screen)
	add_child(_screen)
	_picture = HotelMotelScreen.new()
	_picture.size = Vector2(256, 192)
	_screen.add_child(_picture)
	_hall = SubViewport.new()
	SecondView.like_the_screen(_hall)
	_hall.size = Vector2i(256, 192)
	_hall.use_occlusion_culling = true
	_hall.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_hall)
	_hall_camera = Camera3D.new()
	_hall_camera.fov = 78.0
	_hall_camera.far = 60.0
	_hall.add_child(_hall_camera)
	_picture.hall = _hall.get_texture()
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/hotel/hotel_tube.gdshader") as Shader
	_glass.set_shader_parameter(&"picture", _screen.get_texture())
	part(_bulge(Vector2(0.42, 0.32), 0.03), Vector3(-0.085, 0.27, 0.222)).material_override = _glass
	_knob = pivot(Vector3(0.235, 0.36, 0.232))
	cylinder(0.028, 0.022, Vector3.ZERO, "chrome", _knob).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.045, 0.012), Vector3(0, 0, 0.012), "#1a1512", _knob)
	for id: String in SOUNDS:
		_speakers.append(loop(id, Vector3(0, 0.2, 0.2), -30.0, 9.0))
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0.2), -10.0)
	_voice.earshot = 6.0
	_glow = lamp(Vector3(-0.08, 0.3, 0.6), Color(0.7, 0.82, 1.0), 0.0, 2.6)
	_power = handle("", Vector3(0.46, 0.36, 0.06), Vector3(-0.085, 0.27, 0.23), func(_by: Player) -> void:
		on = not on
		sound("click", Vector3(0, 0.3, 0.2), -6.0)
		_tune())
	handle("Change the channel", Vector3(0.12, 0.34, 0.07), Vector3(0.235, 0.29, 0.24), func(_by: Player) -> void:
		channel = (channel + 1) % NUMBERS.size()
		sound("click", Vector3(0.2, 0.3, 0.2), -4.0, 0.8)
		if not on:
			on = true
		_tune())
	_tune()


func capture() -> Variant:
	return {"on": on, "channel": channel}


func restore(state: Variant) -> void:
	on = (state as Dictionary).get("on", false)
	channel = clampi((state as Dictionary).get("channel", 0), 0, NUMBERS.size() - 1)
	_tune()


func _tune() -> void:
	_power.prompt = "Turn off the television" if on else "Turn on the television"
	_knob.rotation.z = -TAU * NUMBERS[channel] / 13.0
	_picture.channel = channel
	_glass.set_shader_parameter(&"snow", 1.0)
	_glass.set_shader_parameter(&"gray", 1.0 if channel == HotelMotelScreen.HALL else 0.0)
	for i: int in _speakers.size():
		_speakers[i].stop()
		_speakers[i].volume_db = LOUD[i]
	if _voice.is_speaking():
		_voice.quiet()
	_talk = 2.5
	_next = 0.0
	if on:
		_speakers[channel].play()
		set_process(true)


func _process(delta: float) -> void:
	_warm = move_toward(_warm, 1.0 if on else 0.0, delta * (1.1 if on else 3.5))
	_glass.set_shader_parameter(&"power", _warm)
	var snow: float = _glass.get_shader_parameter(&"snow")
	_glass.set_shader_parameter(&"snow", move_toward(snow, SNOW[channel], delta * 2.2))
	_glow.light_energy = 0.3 * _warm * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.02))
	if _warm <= 0.0 and not on:
		_glow.light_energy = 0.0
		set_process(false)
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > 12.0:
		return
	_next -= delta
	if _next < 0.0:
		_next = LIFE if channel == HotelMotelScreen.HALL else 0.04
		if channel == HotelMotelScreen.HALL:
			var floors := FloorManager.containing(self)
			if floors != null and floors.floor_root != null:
				_hall_camera.look_at_from_position(floors.floor_root.to_global(HALL_FROM), floors.floor_root.to_global(HALL_TO))
				_hall.render_target_update_mode = SubViewport.UPDATE_ONCE
		_screen.render_target_update_mode = SubViewport.UPDATE_ONCE
	if on and channel == HotelMotelScreen.WEATHER and player != null and not _voice.is_speaking():
		_talk -= delta
		if _talk < 0.0:
			_talk = 16.0
			_voice.speak("hotel_odd/weather")


## A screen that swells toward the viewer.
func _bulge(size: Vector2, deep: float) -> ArrayMesh:
	const STEPS := 8
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in STEPS + 1:
		for i: int in STEPS + 1:
			var at := Vector2(i, j) / STEPS * 2.0 - Vector2.ONE
			tool.set_uv(Vector2(i, j) / STEPS)
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(at.x * size.x / 2.0, -at.y * size.y / 2.0, deep * (1.0 - at.x * at.x) * (1.0 - at.y * at.y)))
	for j: int in STEPS:
		for i: int in STEPS:
			var a := j * (STEPS + 1) + i
			for k: int in [a, a + 1, a + STEPS + 1, a + 1, a + STEPS + 2, a + STEPS + 1]:
				tool.add_index(k)
	return tool.commit()
