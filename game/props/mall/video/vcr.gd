extends "res://game/props/mall/video/shop.gd"
## The store's television and video recorder. It plays any tape in the shop.

const Tapes := preload("res://game/props/mall/video/tapes.gd")
const Trailer := preload("res://game/props/mall/video/trailer.gd")
const SCREEN := Vector3(0, 0.98, 0.262)
const SLOT := Vector3(-0.1, 0.545, 0.25)
const HIDDEN := 9 # The render layer only the tape's camera sees.
const EVERY := 0.12

## Where the picture on the unlabeled tape is taken from, and what it looks at.
@export var lens := Vector3.ZERO
@export var aim := Vector3.ZERO
## Where the chair on it stands.
@export var chair := Vector3.ZERO

var trailer: Trailer
## The tape inside: {"tape": id, "at": seconds}, or empty.
var loaded: Dictionary = {}
var chair_is_here := false

var _viewport: SubViewport
var _station: PropStation
var _slot: Interactable
var _tape: MeshInstance3D
var _music: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _voice: Voice
var _glow: OmniLight3D
var _light: MeshInstance3D
var _camera: Camera3D
var _picture: SubViewport
var _chair: Node3D
var _seat: Seat
var _watched := 0.0
var _said := false
var _next := 0.0


func _ready() -> void:
	remember()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(Trailer.SIZE)
	_viewport.disable_3d = true
	_viewport.msaa_2d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	trailer = Trailer.new()
	_viewport.add_child(trailer)
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/arcade/screen.gdshader") as Shader
	glass.set_shader_parameter(&"picture", _viewport.get_texture())
	glass.set_shader_parameter(&"dots", Vector2(480, 240))
	glass.set_shader_parameter(&"lines", 0.2)
	glass.set_shader_parameter(&"glow", 1.35)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.64, 0.48)
	quad.material = glass
	part(quad, SCREEN)
	_tape = box(Vector3(0.15, 0.025, 0.12), SLOT + Vector3(0, 0, -0.02), "#101014 r0.4")
	_tape.hide()
	_light = box(Vector3(0.012, 0.008, 0.004), Vector3(0.12, 0.53, 0.252), "#ff3020 r0.4 g2")
	_light.hide()
	_glow = lamp(SCREEN + Vector3(0, 0, 0.5), Color("9ab8ff"), 0.5, 3.0)
	_music = loop("loop_mall_v_trailer_horror", SCREEN, -8.0, 13.0)
	_wind = loop("loop_mall_v_tape_wind", SLOT, -8.0, 8.0)
	_voice = Voice.add_to(self, SCREEN, -2.0)
	_station = station("Watch the television", "[Space]  Play or pause      [A] [D]  Rewind, forward      [Q]  Eject", Vector3(0.8, 0.62, 0.06), SCREEN + Vector3(0, 0.02, 0.03),
			SCREEN + Vector3(0, 0.02, 0.78), SCREEN)
	_station.pressed.connect(_pressed)
	_station.finished.connect(func() -> void:
		if trailer.mode in [Trailer.Mode.FORWARD, Trailer.Mode.BACK]:
			_set_mode(Trailer.Mode.PAUSED))
	_slot = handle("Put in a tape", Vector3(0.44, 0.11, 0.08), Vector3(0, 0.54, 0.26), _use_slot)


func capture() -> Variant:
	return {"chair": chair_is_here, "tape": loaded.get("tape", ""), "at": trailer.at}


func restore(state: Variant) -> void:
	if not state is Dictionary:
		return
	if bool(state.get("chair", false)):
		_leave_chair()
	if not String(state.get("tape", "")).is_empty():
		_load({"tape": String(state.tape), "at": float(state.at)})


func _use_slot(player: Player) -> void:
	var held := Hands.carried(self)
	if not loaded.is_empty():
		_eject(player)
	elif held != null and String(held.id).begins_with("tape:"):
		_load({"tape": held.data.tape, "at": held.data.at})
		Hands.of(player).discard()
		sound("mall_v_tape_in", SLOT, -4.0)
		fact("played:" + String(loaded.tape))
		await wait(1.1)
		if not loaded.is_empty() and trailer.mode == Trailer.Mode.PAUSED:
			_set_mode(Trailer.Mode.LIVE if loaded.tape == "tuesday" else Trailer.Mode.PLAYING)
			if trailer.at >= trailer.length:
				Captions.say(self, "Whoever had it last did not rewind.")
	else:
		sound("click", SLOT, -8.0)
		Captions.say(self, "It wants a tape. There are a few around.")


func _load(state: Dictionary) -> void:
	loaded = state
	var about := Tapes.tape(state.tape)
	trailer.load_tape(about, state.at)
	_said = false
	_watched = 0.0
	_tape.show()
	_light.show()
	if not String(about.music).is_empty():
		_music.stream = Sounds.stream("loop_projector" if about.music == "silent" else "loop_mall_v_trailer_" + String(about.music))
	_refresh()


func _eject(player: Player) -> void:
	if loaded.is_empty():
		return
	var id: String = loaded.tape
	var stopped := trailer.at
	loaded = {}
	_set_mode(Trailer.Mode.EMPTY)
	trailer.eject()
	_tape.hide()
	_light.hide()
	sound("mall_v_tape_out", SLOT, -4.0)
	_refresh()
	if id == "tuesday":
		_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if _watched > 6.0:
			_leave_chair()
		elif _chair != null and not chair_is_here:
			_chair.hide()
	Hands.of(player).take(Tapes.hold(id, stopped))


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		var player := _station.player
		if not loaded.is_empty():
			_station.leave()
			_eject(player)
	elif loaded.is_empty() or loaded.tape == "tuesday":
		return
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		sound("click", SLOT, -10.0)
		_set_mode(Trailer.Mode.PAUSED if trailer.mode == Trailer.Mode.PLAYING else Trailer.Mode.PLAYING)
	elif event.is_action_pressed(&"left"):
		_set_mode(Trailer.Mode.BACK)
	elif event.is_action_pressed(&"right"):
		_set_mode(Trailer.Mode.FORWARD)
	elif event.is_action_released(&"left") or event.is_action_released(&"right"):
		_set_mode(Trailer.Mode.PLAYING)


func _set_mode(now: Trailer.Mode) -> void:
	trailer.play(now)
	if now == Trailer.Mode.PLAYING:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()
	if now in [Trailer.Mode.FORWARD, Trailer.Mode.BACK]:
		sound("mall_v_tape_click", SLOT, -10.0)
		_wind.play()
	else:
		_wind.stop()
	if now == Trailer.Mode.LIVE:
		_start_live()


func _refresh() -> void:
	_slot.prompt = "Eject the tape" if not loaded.is_empty() else "Put in a tape"
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	if not is_near(9.0):
		if (_music.playing or _wind.playing) and not loaded.is_empty():
			_set_mode(Trailer.Mode.PAUSED)
		return
	if loaded.is_empty():
		var held := Hands.carried(self)
		_slot.prompt = "Put %s in the player" % held.title if held != null and String(held.id).begins_with("tape:") else "Put in a tape"
	_next -= delta
	var busy := trailer.mode in [Trailer.Mode.PLAYING, Trailer.Mode.FORWARD, Trailer.Mode.BACK]
	var every := 0.0 if busy else EVERY
	if _next > 0.0:
		return
	_next = every
	trailer.run(delta if busy else EVERY)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_glow.light_energy = 0.42 + 0.1 * sin(trailer.at * 2.1) + (0.1 * randf() if busy else 0.0)
	if trailer.mode == Trailer.Mode.LIVE:
		_picture.render_target_update_mode = SubViewport.UPDATE_ONCE
		_watched += EVERY
	elif trailer.mode == Trailer.Mode.PLAYING:
		if not _said and trailer.at > 8.0 and trailer.at < 10.0 and not Tapes.tape(loaded.tape).has("film"):
			_said = true
			_voice.speak("mall_video/t_" + String(loaded.tape))
		if trailer.at >= trailer.length and _music.playing:
			_music.stop()


# The tape with no label ---------------------------------------------------------

func _start_live() -> void:
	if _camera == null:
		_picture = SubViewport.new()
		_picture.size = Vector2i(320, 240)
		_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_picture)
		_camera = Camera3D.new()
		_camera.fov = 82
		_camera.cull_mask = 1 | (1 << (HIDDEN - 1))
		_picture.add_child(_camera)
		_camera.global_transform = global_transform * Transform3D(Basis.looking_at(aim - lens), lens)
	trailer.live = _picture.get_texture()
	var player := visitor()
	if player != null:
		player.camera.set_cull_mask_value(HIDDEN, false)
	_make_chair()
	_chair.show()


func _make_chair() -> void:
	if _chair != null:
		return
	_chair = pivot(chair)
	_chair.rotation.y = 2.5
	boxes([[Vector3(0.44, 0.02, 0.4), Vector3(0, 0.45, 0), "#8a8478 r0.5 m0.3"], [Vector3(0.44, 0.22, 0.02), Vector3(0, 0.76, -0.2), "#8a8478 r0.5 m0.3"],
			[Vector3(0.025, 0.92, 0.025), Vector3(-0.22, 0.45, -0.05), "#5a564e r0.4 m0.5", Basis(Vector3.RIGHT, -0.32)],
			[Vector3(0.025, 0.92, 0.025), Vector3(0.22, 0.45, -0.05), "#5a564e r0.4 m0.5", Basis(Vector3.RIGHT, -0.32)],
			[Vector3(0.025, 0.56, 0.025), Vector3(-0.2, 0.23, 0.0), "#5a564e r0.4 m0.5", Basis(Vector3.RIGHT, 0.5)],
			[Vector3(0.025, 0.56, 0.025), Vector3(0.2, 0.23, 0.0), "#5a564e r0.4 m0.5", Basis(Vector3.RIGHT, 0.5)]], _chair)
	if not chair_is_here:
		for node: Node in _chair.get_children():
			(node as VisualInstance3D).layers = 1 << (HIDDEN - 1)
	_chair.hide()


## It was only on the tape. Now it is only in the store.
func _leave_chair() -> void:
	chair_is_here = true
	_make_chair()
	for node: Node in _chair.get_children():
		if node is VisualInstance3D:
			(node as VisualInstance3D).layers = 1
	_chair.show()
	if _seat == null:
		_seat = Seat.new()
		_seat.size = Vector3(0.5, 0.9, 0.5)
		_seat.position = Vector3(0, 0.47, 0)
		_chair.add_child(_seat)
