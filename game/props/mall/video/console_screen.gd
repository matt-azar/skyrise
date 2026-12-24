extends ScreenStation
## The console's television. It holds one game at a time, which only runs while
## somebody plays. Best scores go in the save.

const VOICES := 4

var game: ArcadeGame
var id := ""
var garbled := false

var _frame: Control
var _idle: Node2D
var _glass: ShaderMaterial
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var _tick := 0.0


func _ready() -> void:
	pixels = Vector2i(640, 480)
	super()
	wants_mouse = false
	prompt = "Pick up the controller"
	hint = "[Esc]  Put it down"
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/arcade/screen.gdshader") as Shader
	_glass.set_shader_parameter(&"picture", viewport.get_texture())
	_glass.set_shader_parameter(&"dots", Vector2(320, 240))
	_glass.set_shader_parameter(&"glow", 1.3)
	((get_node(^"Glass") as MeshInstance3D).mesh as QuadMesh).material = _glass
	for i: int in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 1.5
		voice.max_distance = 12.0
		voice.volume_db = -7.0
		add_child(voice)
		_voices.append(voice)
	view.position = Vector3(0, 0.02, screen_size.y / 2.0 / tan(deg_to_rad(75.0) / 2.0) * 1.18)


func _make_interface() -> Control:
	_frame = Control.new()
	_frame.size = Vector2(pixels)
	_idle = Node2D.new()
	_idle.draw.connect(_draw_idle)
	_frame.add_child(_idle)
	return _frame


func show_game(now: ArcadeGame, is_garbled := false, cart := "") -> void:
	if game != null:
		if game.state == ArcadeGame.State.PLAYING:
			game.bank_score()
		game.queue_free()
	game = now
	garbled = is_garbled
	id = cart
	_idle.visible = game == null
	if game != null:
		var holder := Control.new()
		_frame.add_child(holder)
		holder.add_child(game) # The game sets its size as it arrives.
		var fit := minf(float(pixels.x) / game.size.x, float(pixels.y) / game.size.y)
		holder.scale = Vector2.ONE * fit
		holder.position = (Vector2(pixels) - Vector2(game.size) * fit) / 2.0
		var kept: Variant = Save.section("stations").get(station_key() + ":" + id, [])
		if kept is Array:
			game.scores = (kept as Array).map(func(score: Variant) -> int: return int(score))
		game.scores_changed.connect(func(scores: Array) -> void: Save.section("stations")[station_key() + ":" + id] = scores)
		game.sounded.connect(func(stream: AudioStream) -> void:
			_next = (_next + 1) % VOICES
			_voices[_next].stream = stream
			_voices[_next].play())
		game.tree_exited.connect(holder.queue_free)
		if player != null:
			game.set_active(true)
	_idle.queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if player != null else SubViewport.UPDATE_ONCE


func _begin() -> void:
	super()
	if game != null:
		game.set_active(true)
	elif garbled:
		Captions.say(self, "The game does not load. Take the cartridge out and clean it.")


func _finish() -> void:
	if game != null:
		if game.state == ArcadeGame.State.PLAYING:
			game.bank_score()
			game._enter(ArcadeGame.State.TITLE)
		game.set_active(false)
	super()


## Games read the controls themselves.
func _station_input(_event: InputEvent) -> void:
	pass


func _process(delta: float) -> void:
	if game != null or player == null:
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.15
		_idle.queue_redraw()


func _draw_idle() -> void:
	var a := Rect2(0, 0, 640, 480)
	if not garbled:
		_idle.draw_rect(a, Color("1a1430"))
		PixelFont.draw(_idle, "PASTIME 8", Vector2(320, 170), Color("58e0d8"), 6.0, 0.5)
		PixelFont.draw(_idle, "NO CARTRIDGE", Vector2(320, 260), Color("a9b0c0"), 3.0, 0.5)
		return
	_idle.draw_rect(a, Color("6a6a72"))
	for i: int in 150:
		var at := Vector2(randi() % 40, randi() % 30) * 16.0
		_idle.draw_rect(Rect2(at, Vector2(16, 16)), [Color("9a9aa4"), Color("44444c"), Color("c03a5a"), Color("2a8a86")][randi() % 4])
	PixelFont.draw(_idle, "MA?L R%T 88/", Vector2(randi() % 60 + 40, 220), Color.WHITE, 6.0)
