class_name SuburbTelevision
extends Prop
## A television in a living room. One channel is a test pattern, one is the
## weather, one looks at the street, and one looks out of the set next door.

enum Channel { PATTERN, STREET, NEXT_DOOR, WEATHER }

const SIZE := Vector2i(320, 240)
const EYE := Vector3(0, 0.62, 0.27)
const NEAR := 9.0

@export var other := "" ## The node of the other set.

var on := false
var channel := Channel.STREET

var _screen: ShaderMaterial
var _face: MeshInstance3D
var _view: SubViewport
var _camera: Camera3D
var _card: ImageTexture
var _glow: OmniLight3D
var _hum: AudioStreamPlayer3D
var _tone: AudioStreamPlayer3D
var _knob: Node3D
var _voice: Voice
var _since := 0.0


func _ready() -> void:
	remember()
	rounded(Vector3(0.78, 0.6, 0.42), 0.03, Vector3(0, 0.68, 0), "#7a5636 r0.45")
	rounded(Vector3(0.72, 0.53, 0.02), 0.012, Vector3(0, 0.69, 0.212), "#2a2622 r0.4")
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.14, 0.14]:
			tube([Vector3(side * 0.27, 0.39, z), Vector3(side * 0.33, 0, z * 1.3)], 0.014, "#5d4028 r0.5")
		tube([Vector3(0, 0.98, -0.05), Vector3(side * 0.3, 1.36, -0.12)], 0.004, "chrome")
	var tube_face := QuadMesh.new()
	tube_face.size = Vector2(0.5, 0.4)
	_screen = ShaderMaterial.new()
	_screen.shader = load("res://game/props/suburb/screen.gdshader") as Shader
	tube_face.material = _screen
	_face = part(tube_face, Vector3(-0.085, 0.7, 0.2255))
	_knob = pivot(Vector3(0.27, 0.83, 0.225))
	cylinder(0.034, 0.02, Vector3(0, 0, 0.008), "#c8b68c r0.4 m0.4", _knob).rotation.x = PI / 2.0
	box(Vector3(0.008, 0.05, 0.012), Vector3(0, 0, 0.022), "#2a2622 r0.4", _knob)
	cylinder(0.022, 0.02, Vector3(0.27, 0.72, 0.232), "#c8b68c r0.4 m0.4").rotation.x = PI / 2.0
	for i: int in 6:
		box(Vector3(0.09, 0.006, 0.004), Vector3(0.27, 0.5 + 0.022 * i, 0.224), "#4a4038 r0.6")
	words("EVENTIDE", 0.016, Vector3(0.27, 0.655, 0.2245), Color("#c8b68c"), "script")
	handle("Turn the dial", Vector3(0.12, 0.1, 0.1), Vector3(0.27, 0.83, 0.25), func(_player: Player) -> void: turn()).name = "Dial"
	handle("Television", Vector3(0.12, 0.08, 0.1), Vector3(0.27, 0.72, 0.25), func(_player: Player) -> void: switch(not on)).name = "Power"
	_glow = lamp(Vector3(-0.08, 0.75, 0.7), Color("#a9c4e6"), 0.55, 3.4)
	_hum = loop("loop_suburb_tv", Vector3(0, 0.6, 0.2), -22.0, 6.0)
	_tone = loop("loop_suburb_tone", Vector3(0, 0.6, 0.2), -26.0, 7.0)
	_voice = Voice.add_to(self, Vector3(0, 0.6, 0.25), -6.0)
	_voice.said.connect(func(_id: String) -> void:
		if on and channel == Channel.WEATHER:
			_voice.speak("suburb/weather_%d" % SuburbTown.of(self).hour))
	_card = ImageTexture.create_from_image(_pattern())
	switch(false)


func capture() -> Variant:
	return [on, channel]


func restore(state: Variant) -> void:
	channel = int(state[1]) as Channel
	switch(bool(state[0]), true)


func switch(now: bool, quiet := false) -> void:
	on = now
	if not quiet and is_inside_tree() and is_node_ready():
		sound("switch", Vector3(0.27, 0.72, 0.25), -10.0, 0.8)
	(get_node(^"Power") as Interactable).prompt = "Turn off the television" if on else "Turn on the television"
	(get_node(^"Dial") as Interactable).enabled = on
	_show()


func turn() -> void:
	channel = ((channel + 1) % Channel.size()) as Channel
	sound("suburb_key", Vector3(0.27, 0.83, 0.25), -8.0)
	create_tween().tween_property(_knob, ^"rotation:z", -TAU * channel / Channel.size(), 0.12)
	_show()


func _show() -> void:
	_screen.set_shader_parameter(&"power", 1.0 if on else 0.0)
	_glow.visible = on
	_hum.playing = on
	_tone.playing = on and channel == Channel.PATTERN
	_voice.quiet()
	var live := on and channel in [Channel.STREET, Channel.NEXT_DOOR]
	if live:
		_make_camera()
		_aim()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		_screen.set_shader_parameter(&"picture", _view.get_texture())
	elif _view != null:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if on and not live:
		_card = ImageTexture.create_from_image(_pattern() if channel == Channel.PATTERN else _weather())
		_screen.set_shader_parameter(&"picture", _card)
	if on and channel == Channel.WEATHER:
		_voice.speak("suburb/weather_%d" % SuburbTown.of(self).hour)
	set_process(live)


func _make_camera() -> void:
	if _view != null:
		return
	_view = SubViewport.new()
	_view.size = SIZE
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_camera.fov = 58.0
	_camera.far = 60.0
	_view.add_child(_camera)
	_camera.make_current()


func _aim() -> void:
	var props := get_parent() as Node3D
	if channel == Channel.STREET: # From the lamp post, at the front of this very house.
		var side := signf(position.x)
		_camera.fov = 66.0
		_camera.global_transform = props.global_transform * Transform3D(Basis.looking_at(Vector3(side * 6.4, -0.75, -side * 0.9)), Vector3(side * 3.6, 3.3, 8.5 + side * 1.2))
	else:
		_camera.fov = 74.0
		var there := props.get_node_or_null(NodePath(other)) as Node3D
		if there != null:
			_camera.global_transform = there.global_transform * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.05), EYE)


## A few pictures a second, and only for somebody near enough to watch.
func _process(delta: float) -> void:
	_since += delta
	if _since > 0.2 and SuburbTown.of(self).distance_to_player(self) < NEAR and SuburbTown.of(self).is_watched(to_global(Vector3(0, 0.7, 0.3))):
		_since = 0.0
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Bars, a ring and a house instead of the usual head.
func _pattern() -> Image:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var at := Vector2(x - 160, y - 120)
			var shade := 0.42 if (x / 20 + y / 20) % 2 == 0 else 0.5
			var far := at.length()
			if far < 100:
				shade = 0.78
				if absf(far - 97) < 2.0 or absf(far - 60) < 1.0 or absf(at.x) < 1.0 and absf(at.y) > 60:
					shade = 0.08
				if at.y > 62 and at.y < 82:
					shade = floorf((at.x + 80) / 26.0) / 6.0
				if absf(at.x) < 34 and at.y > -6 and at.y < 36: # The house.
					shade = 0.16
					if absf(absf(at.x) - 18) < 7 and at.y > 4 and at.y < 16 or absf(at.x) < 5 and at.y > 16:
						shade = 0.78
				if at.y <= -6 and at.y > -32 and absf(at.x) < (at.y + 32) * 1.6:
					shade = 0.3
			image.set_pixel(x, y, Color(shade, shade, shade))
	return image


## Tonight's sky, with a sun that is always in the same place.
func _weather() -> Image:
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	var hour := SuburbTown.of(self).hour
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var shade := lerpf(0.35, 0.7, y / 240.0)
			if y > 176:
				shade = 0.24
			for i: int in 5: # Five days, all the same.
				var middle := Vector2(36 + 62 * i, 96)
				var far := middle.distance_to(Vector2(x, y))
				if absf(x - middle.x) < 26 and y > 56 and y < 160:
					shade = 0.86 if y < 136 else 0.12
				if y < 122 and far < 15 and (y < 100 or hour == SuburbTown.Hour.NOON):
					shade = 0.2 if hour != SuburbTown.Hour.WORN else 0.8
				if absf(x - middle.x) < 22 and absf(y - 104) < 1.5:
					shade = 0.1
			image.set_pixel(x, y, Color(shade, shade, shade))
	return image
