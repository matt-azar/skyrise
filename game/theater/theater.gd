class_name Theater
extends Prop
## The auditorium's stage: screen, curtains, house lights and the film itself.
## The projector, the wall switches, the piano and the ticket machine all find it
## through `Theater.of`.
##
## The origin is on the low floor under the middle of the screen, facing the seats.

signal changed

const GROUP := &"theater"
const WIDE := 7.2
const TALL := 5.4
const MIDDLE := 4.1 # Height of the screen's centre.
const BURN_AFTER := 3.5 # Seconds a still frame lasts in front of the lamp.
const ONLY_ON_FILM := 6 # Render layer for what the camera saw and you do not.
const HOUSE_CUT := "house_cut"
const UNLABELED := "unlabeled"
const TRICK := "trick_film"
## What the piano plays along with each film. The unlabeled one runs in silence.
const MUSIC: Dictionary[String, String] = {
	"skyscrapers": "entertainer", "subway": "daisy_bell", "haunted_house": "mountain_king",
	"moon": "prelude_in_c", "manhatta": "gymnopedie_1", "usher": "moonlight", "house_cut": "fur_elise", "trick_film": "mountain_king",
}
const SCONCES: Array[Vector2] = [Vector2(5.2, 3.9), Vector2(9.8, 3.9), Vector2(14.4, 3.9), Vector2(19.0, 3.9), Vector2(18.6, 6.9)] # The last is over the balcony.
const HOUSE_LIGHTS: Array[float] = [1.0, 0.35, 0.0]

## The reel on the projector, or "" for none.
var reel := ""
var threaded := false
var lamp_on := false
var motor_on := false
var focus := 0.7 # Sharp near 0.42.
var curtains_open := false
var house := 0 # Which of HOUSE_LIGHTS.
var finished := false
var burn := 0.0

var film: FilmPrint

var _viewport: SubViewport
var _screen: ShaderMaterial
var _picture: MeshInstance3D
var _curtains: Array[Node3D] = []
var _drawn := 0.0 # 0 shut, 1 open.
var _glow: OmniLight3D
var _sconces: Array[OmniLight3D] = []
var _warmers: Array[OmniLight3D] = [] # On the closed curtain, from the footlights.
var _shade: StandardMaterial3D
var _house_level := 1.0
var _light := 0.0
var _still := 0.0
var _camera: SubViewport
var _audience: Node3D
var _tail: AudioStreamPlayer3D
var _take: Array = []
var _take_next := 0
var _take_scene := 0.0
var _piano: Piano
var _accompanies := false


static func of(node: Node) -> Theater:
	return node.get_tree().get_first_node_in_group(GROUP) as Theater


static func reel_title(id: String) -> String:
	match id:
		"":
			return ""
		HOUSE_CUT:
			return "House Cut"
		UNLABELED:
			return "No label"
		TRICK:
			return "Trick Film"
	return FilmPrint.films()[id].title


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_build_screen()
	_build_curtains()
	_build_house_lights()
	FloorManager.when_complete(_find_piano)
	_tail = loop("loop_film_tail", Vector3(0, 3, 24), -8.0)
	_apply_curtains()
	_update_print()


func _find_piano() -> void:
	_piano = Piano.near(self)
	if _piano != null: # Films are longer than rolls, so it starts over.
		_piano.roll_ended.connect(func(id: String) -> void:
			if _accompanies and id == MUSIC.get(reel, ""):
				_piano.play_roll.call_deferred(id))
	_accompany()


## The piano starts with the picture and stops with it. A player at the keys is
## left alone.
func _accompany() -> void:
	if _piano == null or _piano.seat.player != null:
		return
	var wanted := is_showing() and MUSIC.has(reel)
	if wanted == _accompanies:
		return
	_accompanies = wanted
	if wanted:
		_piano.play_roll(MUSIC[reel])
	else:
		_piano.stop_roll()


func _build_screen() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(FilmPrint.SIZE) * 2
	_viewport.size_2d_override = Vector2i(FilmPrint.SIZE)
	_viewport.size_2d_override_stretch = true
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	film = FilmPrint.new()
	film.ended.connect(_on_film_ended)
	FeatureSound.set_up()
	film.set_bus(FeatureSound.BUS)
	_viewport.add_child(film)
	_screen = ShaderMaterial.new()
	_screen.shader = load("res://game/theater/screen.gdshader")
	_screen.set_shader_parameter(&"film", _viewport.get_texture())
	var backing := StandardMaterial3D.new()
	backing.albedo_color = Color(0.72, 0.71, 0.68)
	backing.roughness = 0.95
	var cloth := QuadMesh.new()
	cloth.size = Vector2(WIDE + 0.1, TALL + 0.1)
	cloth.material = backing
	part(cloth, Vector3(0, MIDDLE, 0.0))
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, TALL)
	quad.material = _screen
	_picture = part(quad, Vector3(0, MIDDLE, 0.012))
	_picture.hide()
	for side: float in [-1.0, 1.0]: # Black masking.
		box(Vector3(0.35, TALL + 0.7, 0.05), Vector3(side * (WIDE / 2.0 + 0.175), MIDDLE, 0.03), "velvet_black")
		box(Vector3(WIDE + 0.7, 0.35, 0.05), Vector3(0, MIDDLE + side * (TALL / 2.0 + 0.175), 0.03), "velvet_black")
	_glow = lamp(Vector3(0, MIDDLE - 0.3, 2.2), Color(1.0, 0.95, 0.86), 0.0, 15.0)
	_glow.omni_attenuation = 0.7
	_glow.light_specular = 0.0
	_glow.distance_fade_enabled = false



## Two halves, each a strip of cloth in deep folds. Drawing one squeezes it.
func _build_curtains() -> void:
	const FOLDS := 13
	const HALF := 4.15
	const TOP := 7.35
	const LOW := 0.72
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("velvet_red"))
	var steps := FOLDS * 10
	for i: int in steps + 1:
		var along := float(i) / steps
		var angle := along * FOLDS * TAU
		var out := sin(angle) * 0.1 + sin(angle * 0.31 + 1.0) * 0.03
		var slope := cos(angle) * 0.1 * FOLDS * TAU / HALF
		var normal := Vector3(-slope, 0, 1).normalized()
		for y: float in [LOW, TOP]:
			tool.set_normal(normal)
			tool.add_vertex(Vector3(along * HALF, y, out))
	for i: int in steps:
		var a := i * 2
		for index: int in [a, a + 1, a + 2, a + 2, a + 1, a + 3]:
			tool.add_index(index)
	var cloth := tool.commit()
	(Blocks.material("velvet_red") as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * 4.15, 0, 0.45))
		half.rotation.y = 0.0 if side < 0 else PI
		part(cloth, Vector3.ZERO, half)
		var hem := box(Vector3(4.15, 0.12, 0.02), Vector3(2.075, 0.8, 0.13 * -side), "brass", half)
		hem.scale.z = 0.5
		_curtains.append(half)


func _build_house_lights() -> void:
	_shade = StandardMaterial3D.new()
	_shade.albedo_color = Color(1.0, 0.85, 0.6)
	_shade.emission_enabled = true
	_shade.emission = Color(1.0, 0.72, 0.4)
	for side: float in [-1.0, 1.0]:
		for place: Vector2 in SCONCES:
			var at := Vector3(side * 5.86, place.y, place.x)
			var sconce := pivot(at)
			sconce.rotation.y = -side * PI / 2.0
			box(Vector3(0.24, 0.7, 0.03), Vector3(0, 0, 0.015), "brass", sconce)
			for step: int in 3: # A stepped glass fan.
				var blade := box(Vector3(0.22 - step * 0.06, 0.34 + step * 0.13, 0.04), Vector3(0, 0.06, 0.05 + step * 0.035), "lamp_glow", sconce)
				(blade.mesh as BoxMesh).material = _shade
			var light := lamp(Vector3(0, 0.25, 0.75), Color(1.0, 0.74, 0.46), 0.0, 6.5, sconce)
			light.distance_fade_begin = 32.0
			_sconces.append(light)
	for x: float in [-2.6, 2.6]:
		var warmer := lamp(Vector3(x, 1.15, 1.75), Color(1.0, 0.55, 0.3), 0.0, 6.0)
		warmer.distance_fade_enabled = false
		_warmers.append(warmer)


## The reel is loaded on the projector, but not threaded yet.
func mount(id: String) -> void:
	reel = id
	threaded = false
	finished = false
	burn = 0.0
	_update_print()
	changed.emit()


func unmount() -> String:
	var was := reel
	stop()
	mount("")
	return was


func thread() -> void:
	threaded = true
	burn = 0.0
	_still = 0.0
	changed.emit()


func set_lamp(on: bool) -> void:
	lamp_on = on
	_still = 0.0
	changed.emit()


func start() -> bool:
	if finished:
		_rewind()
	motor_on = true
	if threaded:
		film.running = true
		_seek_take()
	changed.emit()
	return threaded


func stop() -> void:
	motor_on = false
	film.running = false
	_still = 0.0
	if finished:
		_rewind()
	changed.emit()


## Winds the film on, or back with fewer than 0 seconds. False if there is
## nothing to wind.
func wind(seconds: float) -> bool:
	if reel.is_empty() or film.live != null or film.clips.is_empty():
		return false
	finished = false
	film.seek(film.at + seconds)
	_seek_take()
	changed.emit()
	return true


func set_curtains(open: bool) -> void:
	if open == curtains_open:
		return
	curtains_open = open
	sound("curtain", Vector3(0, 6, 1), -4.0)
	changed.emit()


func set_house(step: int) -> void:
	house = posmod(step, HOUSE_LIGHTS.size())
	changed.emit()


## True while a film is moving through a lit projector.
func is_showing() -> bool:
	return motor_on and lamp_on and threaded and not finished


func sharpness() -> float:
	return clampf(1.0 - absf(focus - 0.42) / 0.42, 0.0, 1.0)


func _rewind() -> void:
	finished = false
	film.rewind()
	film.running = false


func _on_film_ended() -> void:
	finished = true
	film.running = false
	changed.emit()


## Puts the reel's own clips on the film strip.
func _update_print() -> void:
	film.card = ""
	film.live = null
	film.live_seconds = 0.0
	film.live_show = Callable()
	film.running = false
	_take = []
	if _camera != null:
		_camera.queue_free()
		_camera = null
		_audience.queue_free()
		_audience = null
	match reel:
		"":
			film.load_clips([])
		UNLABELED:
			film.load_clips([])
			_build_camera()
			film.live = _camera.get_texture()
		TRICK:
			film.load_clips([])
			var trick := TrickFilm.of(self)
			if trick != null and trick.has_film():
				film.card = "The Halcyon\npresents"
				film.live = trick.texture()
				film.live_seconds = trick.seconds()
				film.live_show = trick.show_at
		HOUSE_CUT:
			var cut: Array[Dictionary] = []
			cut.assign(CuttingBench.saved_cut())
			film.card = "The Halcyon\npresents"
			film.load_clips(cut)
		_:
			film.load_clips(FilmPrint.whole(reel))
			if reel == FoleyStage.FILM:
				_take = FoleyStage.saved_take()
				_take_scene = FilmPrint.LEADER + FoleyStage.FROM


## A lens where the screen is, looking back at the seats. It is not only the
## seats that it sees.
func _build_camera() -> void:
	_camera = SubViewport.new()
	_camera.size = Vector2i(400, 300)
	_camera.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_camera)
	var lens := Camera3D.new()
	lens.fov = 52.0
	lens.near = 0.1
	lens.far = 40.0
	lens.cull_mask = 1 | (1 << (ONLY_ON_FILM - 1))
	var gray := Environment.new()
	gray.background_mode = Environment.BG_COLOR
	gray.background_color = Color.BLACK
	gray.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	gray.ambient_light_color = Color.WHITE
	gray.ambient_light_energy = 0.35
	gray.adjustment_enabled = true
	gray.adjustment_saturation = 0.0
	gray.adjustment_contrast = 1.25
	lens.environment = gray
	_camera.add_child(lens)
	lens.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-9), PI, 0)), Vector3(0, 4.6, 0.7))
	# Every seat is taken. Nobody is in them, but every cushion is down.
	_audience = Node3D.new()
	add_child(_audience)
	SeatRow.add_lowered(get_tree().get_nodes_in_group(SeatRow.GROUP), _audience, 1 << (ONLY_ON_FILM - 1))


func _process(delta: float) -> void:
	var shown := lamp_on and curtains_open
	if motor_on and threaded and not finished:
		film.running = burn <= 0.0
	_still = _still + delta if lamp_on and threaded and not motor_on and not reel.is_empty() else 0.0
	if _still > BURN_AFTER:
		if burn == 0.0:
			sound("fizz", Vector3(0, 3, 23), -4.0, 0.6)
			Captions.say(self, "The film is burning. It needs to keep moving, or the lamp off.")
		burn = minf(burn + delta * 0.45, 1.0)
		if burn >= 1.0:
			threaded = false
			burn = 0.0
			changed.emit()
	var drawing := film.running or (shown and burn > 0.0)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if drawing else SubViewport.UPDATE_DISABLED
	if _camera != null:
		_camera.render_target_update_mode = SubViewport.UPDATE_ALWAYS if film.running and shown else SubViewport.UPDATE_DISABLED
		_hide_audience()
	_apply_curtains(delta)
	_light = lerpf(_light, (film.light() if threaded and not finished else 1.0) if lamp_on else 0.0, 1.0 - exp(-9.0 * delta))
	_picture.visible = _light > 0.004
	_screen.set_shader_parameter(&"lamp", clampf(_light * 9.0, 0.0, 1.0) if lamp_on else _light)
	_screen.set_shader_parameter(&"running", 1.0 if film.running else 0.0)
	_screen.set_shader_parameter(&"blur", pow(absf(focus - 0.42) * 2.0, 1.3))
	_screen.set_shader_parameter(&"burn", burn)
	_screen.set_shader_parameter(&"threaded", 1.0 if threaded and not finished else 0.0)
	_glow.light_energy = _light * 1.5 * _drawn
	_glow.visible = _glow.light_energy > 0.005
	_house_level = move_toward(_house_level, HOUSE_LIGHTS[house], delta / 2.5)
	for light: OmniLight3D in _sconces:
		light.light_energy = _house_level * 2.0
		light.visible = _house_level > 0.003
	for light: OmniLight3D in _warmers:
		light.light_energy = _house_level * 2.8
		light.visible = _house_level > 0.003
	_shade.emission_energy_multiplier = 0.03 + _house_level * 2.2
	var flapping := finished and motor_on
	if flapping != _tail.playing:
		if flapping:
			_tail.play()
		else:
			_tail.stop()
	if film.running and film.has_sound():
		FeatureSound.follow(self, 1.0 - exp(-10.0 * delta))
	_play_take()
	_accompany()


## Light on the screen, for the beam from the booth.
func beam() -> float:
	return _light


func _apply_curtains(delta := 100.0) -> void:
	_drawn = move_toward(_drawn, 1.0 if curtains_open else 0.0, delta / 5.0)
	var eased := smoothstep(0.0, 1.0, _drawn)
	for half: Node3D in _curtains:
		half.scale.x = lerpf(1.0, 0.13, eased)


func _hide_audience() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.camera.set_cull_mask_value(ONLY_ON_FILM, false)


## The sounds the player made in the foley room, in time with the film.
func _seek_take() -> void:
	_take_next = 0
	while _take_next < _take.size() and _take_scene + float(_take[_take_next][0]) < film.at:
		_take_next += 1


func _play_take() -> void:
	if not film.running or _take.is_empty():
		return
	while _take_next < _take.size() and _take_scene + float(_take[_take_next][0]) <= film.at:
		sound(String(_take[_take_next][1]), Vector3(0, 3, 1), 0.0)
		_take_next += 1


func capture() -> Dictionary:
	return {
		"reel": reel, "threaded": threaded, "lamp": lamp_on, "motor": motor_on, "focus": focus,
		"curtains": curtains_open, "house": house, "at": film.at, "finished": finished,
	}


func restore(state: Dictionary) -> void:
	reel = state.get("reel", "")
	if Feature.is_feature(reel) and not Feature.is_here(reel): # Its file is gone.
		reel = ""
	threaded = state.get("threaded", false) and not reel.is_empty()
	lamp_on = state.get("lamp", false)
	motor_on = state.get("motor", false)
	focus = state.get("focus", focus)
	curtains_open = state.get("curtains", false)
	house = int(state.get("house", 0))
	_drawn = 1.0 if curtains_open else 0.0
	_house_level = HOUSE_LIGHTS[house]
	_update_print()
	film.load_clips(film.clips, float(state.get("at", 0.0)))
	finished = state.get("finished", false)
	film.running = motor_on and threaded and not finished
	_seek_take()
	changed.emit()


## The house lights now, from 0 to 1.
func house_level() -> float:
	return _house_level


## Anyone standing in the beam throws a shadow on the picture.
func shade(lens: Vector3) -> void:
	var shaded := 0.0
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		var from := to_local(lens)
		var feet := to_local(player.global_position)
		var head := feet + Vector3.UP * clampf(to_local(player.camera.global_position).y - feet.y + 0.13, 0.6, 1.9)
		var near := from.z - head.z
		if near > 0.3 and head.z > 0.5:
			var grown := (from.z - 0.1) / near
			var top := from + (head - from) * grown
			var low := from + (feet - from) * grown
			var place := Vector4(top.x / WIDE + 0.5, 0.5 - (top.y - MIDDLE) / TALL, 0.5 - (low.y - MIDDLE) / TALL, 0.22 * grown / TALL)
			if absf(place.x - 0.5) < 0.5 + place.w and place.y < 1.0:
				_screen.set_shader_parameter(&"shade", place)
				shaded = 1.0
	_screen.set_shader_parameter(&"shaded", shaded)
