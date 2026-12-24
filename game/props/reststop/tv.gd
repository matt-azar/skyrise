extends Prop
## A television on a dresser. Channel 2 has a late movie, 5 has signed off, 9 is
## snow, and 11 is the parking lot.

const CHANNELS: Array[int] = [2, 5, 9, 11]
const LOT_FROM := Vector3(8.7, 6.4, 13.8)
const LOT_TO := Vector3(-7.0, 2.6, 2.0)
const MOVIE := "res://art/films/haunted_house.ogv"

@export var on := false

var channel := 0

var _glass: ShaderMaterial
var _movie: VideoStreamPlayer
var _screen: SubViewport
var _lot: SubViewport
var _camera: Camera3D
var _snow: AudioStreamPlayer3D
var _tone: AudioStreamPlayer3D
var _light: OmniLight3D
var _knob: Node3D
var _power: Interactable
var _label: Label3D
var _voice: Voice
var _next := 0.0
var _talk := 6.0


func _ready() -> void:
	remember()
	_screen = SubViewport.new()
	_screen.size = Vector2i(320, 240)
	_screen.disable_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_screen)
	_lot = SubViewport.new()
	_lot.size = Vector2i(320, 240)
	_lot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_lot)
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_lot.add_child(_camera)
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/reststop/tube.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2(0.46, 0.35)
	quad.material = _glass
	part(quad, Vector3(-0.07, 0.27, 0.222)).visibility_range_end = 0.0
	_knob = pivot(Vector3(0.25, 0.36, 0.225))
	cylinder(0.03, 0.02, Vector3.ZERO, "chrome", _knob).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.05, 0.012), Vector3(0, 0, 0.012), "#121415 r0.5", _knob)
	_label = words("", 0.02, Vector3(0.25, 0.415, 0.226), Color("ff9a50"), "sign")
	handle("Change the channel", Vector3(0.12, 0.13, 0.08), Vector3(0.25, 0.37, 0.24), func(_player: Player) -> void:
		channel = (channel + 1) % CHANNELS.size()
		sound("reststop_clunk", Vector3(0.25, 0.36, 0.2), -14.0, 1.5)
		_show())
	_power = handle("", Vector3(0.12, 0.12, 0.08), Vector3(0.25, 0.2, 0.24), func(_player: Player) -> void:
		on = not on
		sound("reststop_toggle", Vector3(0.25, 0.2, 0.2), -9.0)
		_show())
	cylinder(0.02, 0.02, Vector3(0.25, 0.2, 0.225), "chrome").rotation.x = PI / 2.0
	_light = lamp(Vector3(-0.07, 0.3, 0.6), Color("a8c8ff"), 0.8, 3.4)
	_snow = loop("loop_reststop_static", Vector3(0, 0.2, 0.2), -22.0, 8.0)
	_tone = loop("loop_reststop_movie", Vector3(0, 0.2, 0.2), -17.0, 8.0)
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0.2), -8.0)
	_voice.earshot = 5.0
	_show()


func capture() -> Variant:
	return [on, channel]


func restore(state: Variant) -> void:
	on = bool(state[0])
	channel = int(state[1])
	_show()


func _show() -> void:
	_power.prompt = "Turn off the television" if on else "Turn on the television"
	_label.text = str(CHANNELS[channel])
	_knob.rotation.z = -channel * 0.6
	_light.visible = on
	_glass.set_shader_parameter(&"on", 1.0 if on else 0.0)
	_glass.set_shader_parameter(&"kind", channel)
	_snow.stop()
	_tone.stop()
	if on and channel == 0:
		_tone.play()
	elif on and channel == 2:
		_snow.play()
	if _movie != null and not (on and channel == 0):
		_movie.queue_free()
		_movie = null
	if on and channel == 0 and _movie == null:
		_movie = VideoStreamPlayer.new()
		_movie.stream = load(MOVIE) as VideoStream
		_movie.expand = true
		_movie.size = Vector2(320, 240)
		_movie.loop = true
		_movie.volume = 0.0
		_screen.add_child(_movie)
		_movie.play()
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and channel == 0 else SubViewport.UPDATE_DISABLED
	_glass.set_shader_parameter(&"picture", _screen.get_texture() if channel == 0 else _lot.get_texture())
	_talk = 3.0


func _process(delta: float) -> void:
	if not on:
		return
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(global_position) < 8.0
	if _movie != null:
		_movie.paused = not near
	_light.light_energy = 0.7 + 0.25 * sin(Time.get_ticks_msec() * 0.0021) * sin(Time.get_ticks_msec() * 0.0067)
	if not near:
		return
	if channel == 1:
		_talk -= delta
		if _talk <= 0.0:
			_talk = 34.0
			_voice.speak("reststop/tv_signoff")
	elif channel == 3:
		_next -= delta
		var floors := FloorManager.containing(self)
		if _next <= 0.0 and floors != null:
			_next = 0.5
			_camera.global_position = floors.floor_root.to_global(LOT_FROM)
			_camera.look_at(floors.floor_root.to_global(LOT_TO))
			_lot.render_target_update_mode = SubViewport.UPDATE_ONCE
