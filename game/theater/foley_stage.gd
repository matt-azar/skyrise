class_name FoleyStage
extends Prop
## The foley room's screen and tape desk. A minute of a silent film plays, and
## whatever the player bangs, shakes or rattles goes on the track. The Haunted
## House then plays with that sound in the auditorium.
##
## The origin is under the middle of the screen, facing the room.

const GROUP := &"foley_stage"
const FILM := "haunted_house"
const FROM := 144.7
const LONG := 60.0
const KEY := "theater_foley"

enum Mode {IDLE, RECORDING, PLAYING}

var mode := Mode.IDLE
var take: Array = []

var _viewport: SubViewport
var _film: FilmPrint
var _next := 0
var _record: Interactable
var _play: Interactable
var _red: StandardMaterial3D
var _time: Label3D
var _player: Player


static func saved_take() -> Array:
	var kept: Variant = Save.section("stations").get(KEY, [])
	return kept if kept is Array else []


func _ready() -> void:
	add_to_group(GROUP)
	take = saved_take().duplicate(true)
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(FilmPrint.SIZE)
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_viewport)
	add_child(_viewport)
	_film = FilmPrint.new()
	_film.with_leader = false
	_film.load_clips([{"film": FILM, "from": FROM, "to": FROM + LONG}])
	_film.ended.connect(_on_ended)
	_viewport.add_child(_film)
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/theater/screen.gdshader")
	glass.set_shader_parameter(&"film", _viewport.get_texture())
	glass.set_shader_parameter(&"lamp", 1.0)
	glass.set_shader_parameter(&"threaded", 1.0)
	glass.set_shader_parameter(&"running", 1.0)
	glass.set_shader_parameter(&"power", 1.1)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.84, 1.38)
	quad.material = glass
	part(quad, Vector3(0, 1.85, 0.035))
	lamp(Vector3(0, 1.8, 0.9), Color(1.0, 0.95, 0.86), 0.5, 4.0)
	# The desk stands to one side, so that nothing hides the screen.
	_red = Blocks.paint("#ff2a1a g0").duplicate()
	_red.emission_enabled = true
	_red.emission = Color(1.0, 0.1, 0.05)
	_red.emission_energy_multiplier = 0.0
	var bulb := ball(0.022, Vector3(1.75, 1.06, 0.62), "metal")
	bulb.mesh.surface_set_material(0, _red)
	_record = handle("Record a take", Vector3(0.2, 0.16, 0.2), Vector3(1.6, 1.0, 0.75), func(_by: Player) -> void: record())
	_play = handle("Play the take", Vector3(0.2, 0.16, 0.2), Vector3(1.9, 1.0, 0.75), func(_by: Player) -> void: play())
	cylinder(0.035, 0.03, Vector3(1.6, 0.985, 0.76), "#a01717 r0.35")
	cylinder(0.035, 0.03, Vector3(1.9, 0.985, 0.76), "#1d1a18 r0.35")
	_time = words("", 0.05, Vector3(1.75, 1.13, 0.5), Color(1.0, 0.62, 0.25), "typed")
	Blocks.light_from_probes(self)
	_update()


func record() -> void:
	if mode == Mode.RECORDING:
		_stop()
		return
	take = []
	_begin(Mode.RECORDING)
	Captions.say(self, "Recording. Make some noise for the picture.")


func play() -> void:
	if mode == Mode.PLAYING:
		_stop()
		return
	if take.is_empty():
		Captions.say(self, "The tape is blank. Record a take first.")
		return
	_begin(Mode.PLAYING)


## Something in the room made a sound.
func hit(sound_id: String) -> void:
	if mode == Mode.RECORDING:
		take.append([snappedf(_film.at, 0.01), sound_id])


func _begin(new_mode: Mode) -> void:
	mode = new_mode
	_next = 0
	_film.rewind()
	sound("switch", Vector3(1.75, 1, 0.75), -8.0)
	_update()


func _stop() -> void:
	if mode == Mode.RECORDING:
		Save.section("stations")[KEY] = take.duplicate(true)
		fact("foley_take")
		Captions.say(self, "Saved. The Haunted House will play with your sounds.")
	mode = Mode.IDLE
	sound("switch", Vector3(1.75, 1, 0.75), -8.0)
	_update()


func _on_ended() -> void:
	if mode != Mode.IDLE:
		_stop()
	_film.rewind()


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
		return
	var near := to_local(_player.global_position).length() < 13.0
	_film.running = near or mode != Mode.IDLE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _film.running else SubViewport.UPDATE_DISABLED
	_red.emission_energy_multiplier = (4.0 if fmod(_film.at, 1.0) < 0.6 else 1.5) if mode == Mode.RECORDING else 0.0
	_time.text = "%02d" % maxi(int(LONG - _film.at), 0) if mode != Mode.IDLE else "--"
	if mode == Mode.PLAYING:
		while _next < take.size() and float(take[_next][0]) <= _film.at:
			sound(String(take[_next][1]), Vector3(0, 1.6, 0.5), -2.0)
			_next += 1


func _update() -> void:
	_record.prompt = "Stop recording" if mode == Mode.RECORDING else "Record a take"
	_play.prompt = "Stop the tape" if mode == Mode.PLAYING else "Play the take"
