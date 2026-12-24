extends Prop
## Bolted up high, so that nobody can change the channel. The knob comes off in
## your hand if you stand on something, so it was replaced by a cord.

const SCENES: Array[float] = [6.5, 7.5, 11.5, 8.0, 12.5, 9.5, 9.5]
const PIXELS := Vector2i(640, 480)
const SIZE := Vector2(0.47, 0.352)
const CLOSE := 9.0
const FRAME := 1.0 / 12.0
const CHANNELS := 4

## 0 is off, 1 the film, 2 the hall, 3 the card.
var channel := 1

var _film: WaitingFilm
var _panel: WaitingPanel
var _hall: SubViewport
var _voice: Voice
var _music: AudioStreamPlayer3D
var _light: OmniLight3D
var _wait := 0.0


class Card extends Control:
	func _draw() -> void:
		var tints: Array[Color] = [Color("d8d2bd"), Color("c9a23a"), Color("3f8a88"), Color("4f7a3f"), Color("9a4a6a"), Color("a8362b"), Color("2b4a86")]
		for i: int in 7:
			draw_rect(Rect2(i * 91.5, 0, 92, 480), tints[i])
		draw_circle(Vector2(320, 240), 150, Color("33251c"), true, -1.0, true)
		draw_circle(Vector2(320, 240), 140, Color("d8d2bd"), true, -1.0, true)
		draw_string(Lettering.font("sign"), Vector2(0, 232), "PLEASE", HORIZONTAL_ALIGNMENT_CENTER, 640, 54, Color("33251c"))
		draw_string(Lettering.font("sign"), Vector2(0, 286), "STAND BY", HORIZONTAL_ALIGNMENT_CENTER, 640, 54, Color("33251c"))


func _ready() -> void:
	remember()
	_film = WaitingFilm.new()
	_panel = WaitingPanel.make(_film, PIXELS, SIZE, 1.1)
	_panel.position = Vector3(-0.08, 0.28, 0.512)
	add_child(_panel)
	_hall = SubViewport.new()
	_hall.size = PIXELS / 2
	_hall.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_hall)
	var eye := Camera3D.new()
	eye.fov = 82.0
	eye.far = 60.0
	_hall.add_child(eye)
	eye.global_position = Vector3(-7.3, global_position.y - position.y + 2.45, 1.8)
	eye.rotation_degrees = Vector3(-18, 214, 0)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.4), -9.0)
	_voice.earshot = 6.5
	_voice.max_distance = 14.0
	_music = loop("loop_waiting_hold", Vector3(0, 0.3, 0.4), -20.0, 10.0)
	_light = lamp(Vector3(-0.08, 0.2, 0.8), Color("d9c9a0"), 0.25, 3.0)
	# A cord hangs down to where people can reach.
	cylinder(0.003, 0.42, Vector3(0.26, -0.18, 0.5), "#d9cfb6 r0.7")
	ball(0.014, Vector3(0.26, -0.4, 0.5), "#c9743a r0.4")
	handle("Pull the cord", Vector3(0.6, 0.75, 0.55), Vector3(0, 0.08, 0.36), func(_player: Player) -> void:
		_choose((channel + 1) % CHANNELS)
		sound("click", Vector3(0.26, -0.3, 0.5), -8.0, 0.8))
	_choose(channel)


func capture() -> Variant:
	return channel


func restore(state: Variant) -> void:
	_choose(int(state))


func _choose(to: int) -> void:
	channel = to
	if _voice.is_speaking():
		_voice.quiet()
	_music.playing = channel == 3
	_panel.visible = channel > 0
	_light.visible = channel > 0
	_panel.material().emission_texture = _hall.get_texture() if channel == 2 else _panel.viewport.get_texture()
	match channel:
		1:
			_film = WaitingFilm.new()
			_panel.put(_film)
		2:
			Captions.say(self, "(Channel two is the hall. You aren't on it.)")
		3:
			_panel.put(Card.new())
	_wait = 0.0


func _process(delta: float) -> void:
	if channel == 0 or channel == 3:
		return
	var player := WaitingKit.player(self)
	var close := player != null and player.global_position.distance_to(global_position) < CLOSE and to_local(player.global_position).z > 0.0
	_wait -= delta
	if channel == 2:
		if close and _wait <= 0.0:
			_wait = 0.6
			_hall.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	if not close: # The film waits for somebody to watch it.
		return
	var before := _film.time
	_film.time += delta
	if before == 0.0:
		_voice.speak("waiting/film_%d" % _film.scene)
	if _film.time > SCENES[_film.scene] and not _voice.is_speaking():
		_film.scene = (_film.scene + 1) % SCENES.size()
		_film.time = 0.0
	if _wait <= 0.0:
		_wait = FRAME
		_panel.redraw()
