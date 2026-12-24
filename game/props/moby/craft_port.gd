class_name MobyCraftPort
extends Prop
## The open port in the galley, where old Fleece was sent to preach to the sharks in
## chapter 64. The player lowers his lantern and hears the sermon. The sharks do not.
##
## Afterwards, once, when nobody is looking, something white lies under the port. It is
## never mentioned.

const HOOK := Vector3(-0.92, 1.72, 0.2)
const LOWERED := Vector3(-0.35, 0.72, -0.5)
const LINES := 7
const SEA := 0.06

var preached := 0
var _white := 0 ## 0 nothing, 1 due, 2 there, 3 seen.

var _station: PropStation
var _water: ShaderMaterial
var _lantern: Node3D
var _cord: MeshInstance3D
var _tongs: Node3D
var _light: OmniLight3D
var _voice: Voice
var _line := 0
var _clock := 0.0
var _stir := 0.3
var _wanted := 0.3
var _splash := 2.0
var _pause := 0.0
var _fin: Node3D
var _lap: AudioStreamPlayer3D
var _stared := 0.0
var _sway := 0.0


func _ready() -> void:
	remember()
	_water = ShaderMaterial.new()
	_water.shader = preload("res://game/props/moby/craft_sea.gdshader")
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.56, 0.82)
	pool.material = _water
	part(pool, Vector3(0, SEA, -0.52)).name = "Sea"
	var beyond := QuadMesh.new()
	beyond.size = Vector2(1.56, 1.9)
	beyond.material = ShaderMaterial.new()
	(beyond.material as ShaderMaterial).shader = preload("res://game/props/moby/craft_night.gdshader")
	part(beyond, Vector3(0, 0.95, -0.92)).name = "Night"
	_fin = pivot(Vector3(0, SEA, -0.5))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.07, 0), Vector2(0.05, 0), Vector2(-0.035, 0.075), Vector2(-0.06, 0.082)]), 0.008, Blocks.material("#23292a r0.3")), Vector3.ZERO, _fin)
	_build_lantern()
	_tongs = pivot(Vector3(0.95, 1.5, 0.05))
	var tongs := BowlingAssembly.new() # Made of straightened iron hoops
	for side: float in [-1.0, 1.0]:
		tongs.box(Vector3(0.022, 0.72, 0.006), Vector3(side * 0.018, -0.36, 0.004 * side), "#4b4038 r0.75 m0.4", Vector3(0, 0, side * 2.6))
		tongs.box(Vector3(0.05, 0.02, 0.012), Vector3(side * 0.045, -0.72, 0), "#4b4038 r0.75 m0.4")
	tongs.cylinder(0.014, 0.02, Vector3(0, -0.02, 0), MobyCraft.IRON, Vector3(90, 0, 0), 8)
	part(tongs.build(), Vector3.ZERO, _tongs)
	handle("Lift the cook's tongs", Vector3(0.22, 0.85, 0.16), Vector3(0.95, 1.15, 0.08), _lift_tongs)
	_voice = Voice.add_to(self, Vector3(-0.2, 1.5, 0.1), 2.0)
	_voice.said.connect(_on_said)
	_lap = loop("loop_moby_craft_lap", Vector3(0, 0.3, -0.4), -9.0, 10.0)
	_station = station("Hear the cook's sermon to the sharks", "[Space]  Go on      [Esc]  Step away", Vector3(1.4, 1.05, 0.3), Vector3(0, 1.2, 0.0), Vector3(0.12, 1.56, 0.42), Vector3(-0.02, 0.42, -0.5))
	_station.field_of_view = 70.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _line > 0:
			_voice.quiet()
			_say_next())
	MobyCraft.only_near(self, 13.0, func(near: bool) -> void: _lap.playing = near)


func _build_lantern() -> void:
	var bracket := BowlingAssembly.new()
	bracket.tube([Vector3(HOOK.x, 1.86, 0), Vector3(HOOK.x, 1.88, 0.14), HOOK + Vector3(0, 0.1, 0), HOOK], 0.007, MobyCraft.IRON, 6)
	part(bracket.build(), Vector3.ZERO)
	_lantern = pivot(HOOK)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.065, 0), Vector2(0.068, 0.02), Vector2(0.05, 0.035), Vector2(0, 0.035)], Vector3(0, -0.3, 0), MobyCraft.TIN, Vector3.ZERO, 14)
	made.lathe([Vector2(0.07, 0), Vector2(0.06, 0.02), Vector2(0.02, 0.055), Vector2(0.012, 0.07), Vector2(0, 0.07)], Vector3(0, -0.11, 0), MobyCraft.TIN, Vector3.ZERO, 14)
	for i: int in 4:
		made.cylinder(0.004, 0.17, Vector3(sin(TAU * i / 4.0 + 0.6) * 0.056, -0.19, cos(TAU * i / 4.0 + 0.6) * 0.056), MobyCraft.TIN, Vector3.ZERO, 5)
	made.tube([Vector3(-0.05, -0.07, 0), Vector3(-0.03, -0.01, 0), Vector3(0, 0.005, 0), Vector3(0.03, -0.01, 0), Vector3(0.05, -0.07, 0)], 0.003, MobyCraft.IRON, 5)
	made.cylinder(0.012, 0.05, Vector3(0, -0.245, 0), MobyCraft.WAX, Vector3.ZERO, 10)
	part(made.build(), Vector3.ZERO, _lantern)
	MobyCraft.flame(_lantern, Vector3(0, -0.22, 0), 1.2)
	_light = lamp(Vector3(0, -0.12, 0.06), MobyCraft.OIL_LIGHT, 0.55, 3.6, _lantern)
	_cord = cylinder(0.003, 1.0, HOOK, MobyCraft.ROPE)
	_cord.hide()


func capture() -> Dictionary:
	return {"preached": preached, "white": _white}


func restore(state: Dictionary) -> void:
	preached = int(state.get("preached", 0))
	_white = int(state.get("white", 0))
	_water.set_shader_parameter(&"white", 1.0 if _white in [2, 3] else 0.0)


func is_white() -> bool:
	return _white in [2, 3]


func _begin() -> void:
	sound("moby_craft_door", _lantern.position, -14.0, 1.5)
	_move_lantern(LOWERED, 1.6)
	_line = 0
	_wanted = 1.0
	_pause = 2.2
	if is_white():
		_pause = INF # Nothing is there to preach to.
		_station.say_hint("[Esc]  Step away")
	else:
		_station.say_hint("[Space]  Go on      [Esc]  Step away")


func _end() -> void:
	_voice.quiet()
	_line = 0
	_pause = 0.0
	_wanted = 0.3
	_move_lantern(HOOK, 1.0)


func _move_lantern(to: Vector3, seconds: float) -> void:
	_cord.show()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lantern, "position", to, seconds)
	tween.tween_callback(func() -> void: _cord.visible = _station.in_use())


func _say_next() -> void:
	_pause = 0.0
	if _line >= LINES:
		return
	_line += 1
	_voice.speak("moby_craft/sermon_%d" % _line)
	_wanted = [1.0, 0.75, 0.35, 0.15, 0.1, 0.55, 1.0][_line - 1] # They nearly listened.


func _on_said(line: String) -> void:
	if not _station.in_use() or line == "moby_craft/angel":
		return
	if _line < LINES:
		_pause = 1.1
		return
	preached += 1
	if preached == 1:
		_white = 1
	_wanted = 0.12 # Gone down to sleep on the coral
	_station.say_hint("[Esc]  Step away")
	Captions.say(self, "They do not hear one word.", 3.0)


func _lift_tongs(_player: Player) -> void:
	if _voice.is_speaking():
		return
	sound("moby_craft_tongs", _tongs.position, -10.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_tongs, "position:y", 2.35, 0.9) # Straight up, very solemnly
	tween.parallel().tween_property(_tongs, "rotation:z", PI, 0.9)
	tween.tween_interval(9.0)
	tween.tween_property(_tongs, "position:y", 1.5, 0.9)
	tween.parallel().tween_property(_tongs, "rotation:z", 0.0, 0.9)
	_voice.speak("moby_craft/angel")


func _process(delta: float) -> void:
	_stir = move_toward(_stir, 0.0 if is_white() else _wanted, delta * 0.35)
	_clock += delta * (0.5 + 1.5 * _stir)
	_sway += delta
	_water.set_shader_parameter(&"clock", _clock)
	_water.set_shader_parameter(&"stir", _stir)
	var near := 1.0 - clampf((_lantern.position.y - 0.5) / 1.3, 0.0, 0.85)
	_water.set_shader_parameter(&"lantern", near)
	_light.light_energy = 0.55 + 0.35 * near + 0.03 * sin(_sway * 9.0)
	_lantern.rotation = Vector3(sin(_sway * 1.1) * 0.05, 0, sin(_sway * 0.8) * 0.06)
	if _cord.visible:
		var long := maxf(1.86 - _lantern.position.y, 0.05)
		_cord.scale.y = long
		_cord.position = _lantern.position + Vector3(0, long / 2.0, 0)
	# The first shark's fin breaks the surface. The same path is in the shader.
	var along := fposmod(_clock * 0.26, 3.8) - 1.9
	_fin.position = Vector3(along, SEA - 0.03 + 0.02 * _stir, -0.52 - 0.26 + 0.07 * sin(_clock * 0.7))
	_fin.visible = absf(along) < 0.72 and not is_white()
	_splash -= delta * (0.25 + 2.2 * _stir)
	if _splash <= 0.0 and not is_white():
		_splash = randf_range(1.0, 2.6)
		sound("moby_craft_slap_%d" % (randi() % 2), Vector3(randf_range(-0.6, 0.6), 0.1, -0.5), lerpf(-19.0, -7.0, _stir), randf_range(0.85, 1.15))
	if _pause > 0.0 and _station.in_use():
		_pause -= delta
		if _pause <= 0.0:
			_say_next()
	_look_for_white(delta)


func _look_for_white(delta: float) -> void:
	var ship := Pequod.of(self)
	if ship == null or _white in [0, 4] or _station.in_use() and _white == 1:
		return
	var watched := ship.is_any_watched([to_global(Vector3(0, SEA + 0.02, -0.5)), to_global(Vector3(-0.6, SEA + 0.02, -0.3)), to_global(Vector3(0.6, SEA + 0.02, -0.3)), to_global(Vector3(0, 1.2, 0.05))])
	match _white:
		1:
			if not watched and not MobyCraft.is_near(self, 3.5):
				_white = 2
		2:
			if watched and MobyCraft.is_near(self, 2.2):
				_stared += delta
				if _stared > 1.5:
					_white = 3
		3:
			if not watched and not MobyCraft.is_near(self, 3.5):
				_white = 4
	_water.set_shader_parameter(&"white", 1.0 if is_white() else 0.0)
