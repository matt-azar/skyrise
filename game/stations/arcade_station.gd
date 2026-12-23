class_name ArcadeStation
extends ScreenStation
## The screen and controls of one arcade machine. The game only runs, draws and
## makes noise while somebody plays. Best scores go in the save.

const VOICES := 4
const FIT := 1.1 # Room to leave around the screen.

var machine := ""
var game: ArcadeGame
## A table lies flat, so the player leans over it.
var is_table := false

var _voices: Array[AudioStreamPlayer3D] = []
var _next_voice := 0
var _engine: AudioStreamPlayer3D


func _ready() -> void:
	game = ArcadeMachines.make_game(machine)
	super()
	wants_mouse = false
	hint = "Esc  Step away"
	prompt = "Play " + game.title.capitalize()
	pixels = game.size * game.detail
	viewport.size = pixels
	viewport.size_2d_override = game.size
	viewport.size_2d_override_stretch = true
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/arcade/screen.gdshader")
	glass.set_shader_parameter(&"picture", viewport.get_texture())
	glass.set_shader_parameter(&"dots", Vector2(game.size))
	if is_table:
		glass.set_shader_parameter(&"curve", 0.0)
		glass.set_shader_parameter(&"lines", 0.0)
	((get_node(^"Glass") as MeshInstance3D).mesh as QuadMesh).material = glass
	for i: int in VOICES:
		_voices.append(_add_voice("Voice%d" % (i + 1)))
	_engine = _add_voice("Engine")
	_engine.stream = ArcadeSound.hum(55.0)
	var kept: Variant = Save.section("stations").get(station_key(), [])
	if kept is Array:
		game.scores = (kept as Array).map(func(score: Variant) -> int: return int(score))
	game.scores_changed.connect(_keep_scores)
	game.sounded.connect(_play)
	_place_view(75.0)


func _exit_tree() -> void:
	super()
	if game != null and game.state == ArcadeGame.State.PLAYING:
		game.bank_score()


func use(by: Player) -> void:
	if enabled and player == null:
		_place_view(Settings.field_of_view)
	super(by)


func _make_interface() -> Control:
	var frame := Control.new()
	frame.add_child(game)
	return frame


func _begin() -> void:
	super()
	game.set_active(true)


func _finish() -> void:
	game.set_active(false)
	_engine.stop()
	super()


func _process(_delta: float) -> void:
	if player == null:
		return
	if game.engine > 0.0:
		_engine.pitch_scale = game.engine
		if not _engine.playing:
			_engine.play()
	elif _engine.playing:
		_engine.stop()


## Games read the controls themselves, once a tick.
func _station_input(_event: InputEvent) -> void:
	pass


## Puts the eye where the whole screen just fits.
func _place_view(field: float) -> void:
	if is_table:
		view.position = Vector3(0, -screen_size.y * 0.57, screen_size.y * 0.5)
		view.rotation = Vector3(deg_to_rad(90.0 - 55.0), 0, 0)
		return
	var half := tan(deg_to_rad(field) / 2.0)
	var window := get_viewport().get_visible_rect().size
	var aspect := window.x / maxf(window.y, 1.0)
	view.position.z = maxf(screen_size.y, screen_size.x / aspect) / 2.0 / half * FIT


func _keep_scores(scores: Array) -> void:
	Save.section("stations")[station_key()] = scores


func _play(stream: AudioStream) -> void:
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = stream
	voice.play()


func _add_voice(id: String) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.name = id
	voice.unit_size = 1.5
	voice.max_distance = 14.0
	voice.volume_db = -6.0
	add_child(voice)
	return voice
