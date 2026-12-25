class_name P83Lap
extends FinaleAct
## One lap round the mountain. The hour moves only with the runner: from noon at the first line, through sunset
## in the west, to a full moon over the sea at the last. Whoever stops, stops the sun, and nothing is lost.
## Whoever goes back turns it back.

const WORDS := preload("res://game/props/finale/purgatorio/p83_words.gdshader")
const RIBBON := preload("res://game/props/finale/purgatorio/p83_ribbon.gdshader")
const GLOW := 0.22 ## The moon's light in them at the end.
const JUMP := 6.0 ## Degrees. More than this in one frame is not running.

var turned := -1.0 ## Degrees from the start line, or -1 before it was crossed.
var pack: P83Pack

var _angle := 0.0
var _shown := -1.0
var _safe := Vector3.INF
var _cut := 0.0
var _ribbon: ShaderMaterial
var _ribbon_node: MeshInstance3D
var _track: ShaderMaterial
var _speed := 0.0 # Meters a second along the track, smoothed.
var _wind: AudioStreamPlayer
var _went := 0.0 # Meters since the many feet came down.
var _breaths := 0.0
var _effort := 0.0 # Rises while the player runs, and slowly falls.


## How much of the lap is done, from 0 to 1.
func share() -> float:
	return 1.0 if is_done() else clampf(turned / P83Plan.number("lap"), 0.0, 1.0)


func speed() -> float:
	return _speed


## For pictures: the moment after the ribbon.
func show_finish() -> void:
	pack.share = 1.0
	pack.place_at(P83Plan.number("finish") + 1.0)
	_arrive()


func focus() -> Vector3:
	var angle := P83Plan.angle_of(player_at())
	if turned < 0.0:
		angle = P83Plan.number("start")
	return to_global(P83Plan.place(angle + 14.0, 36.2, 1.4))


func _build() -> void:
	pack = P83Pack.new()
	pack.name = "Pack"
	add_child(pack)
	_cut_words()
	_ribbon = ShaderMaterial.new()
	_ribbon.shader = RIBBON
	_ribbon_node = part(_ribbon_mesh(), Vector3.ZERO)
	_ribbon_node.material_override = _ribbon
	_ribbon_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ribbon_node.visible = false
	_wind = AudioStreamPlayer.new()
	_wind.stream = Sounds.stream("loop_finale_p83_wind")
	_wind.volume_db = -40.0
	add_child(_wind)
	_wind.play()
	var sea := AudioStreamPlayer.new()
	sea.stream = Sounds.stream("loop_finale_purgatorio")
	sea.volume_db = -17.0
	add_child(sea)
	sea.play()
	_track = FinaleGround.of(self).material_of("p83_track")
	_angle = P83Plan.number("start") - 4.0
	pack.place_at(_angle)
	FloorManager.when_complete(func() -> void:
		_shown = -1.0
		_show_hour())


func _show_done() -> void:
	pack.glow = GLOW
	pack.stand(P83Plan.number("finish") + 4.0)


func _process(delta: float) -> void:
	var eye := to_local(_eye().global_position)
	var angle := P83Plan.angle_of(eye)
	if Args.has("shots") and not is_done(): # Pictures show each place at its own hour.
		turned = fposmod(angle - P83Plan.number("start"), 360.0)
		if turned > P83Plan.number("lap") + 1.0:
			turned = -1.0
		_ribbon_node.visible = turned > P83Plan.number("lap") * 0.6
	var turn := wrapf(angle - _angle, -180.0, 180.0)
	_angle = angle
	if absf(turn) > JUMP: # Set down somewhere else.
		if not Args.has("shots"):
			_count(turn, true)
		pack.share = share()
		pack.place_at(angle)
		turn = 0.0
	elif not Args.has("shots"):
		_count(turn, false)
	var out := Vector2(eye.x, eye.z).length()
	_speed = lerpf(_speed, deg_to_rad(turn) * out / maxf(delta, 0.001), 1.0 - exp(-6.0 * delta))
	_sound_of(turn, delta)
	pack.share = share()
	pack.advance(angle, turn, out, delta)
	_show_hour()
	if is_done() and pack.glow < GLOW and pack.stay:
		pack.glow = move_toward(pack.glow, GLOW, delta * 0.08)
	if _ribbon_node.visible and is_done():
		_cut += delta
		_ribbon.set_shader_parameter(&"broken", _cut)
		_ribbon_node.visible = _cut < 7.0


## Wind, breath and the feet of all the others, by nothing but how fast the player goes.
func _sound_of(turn: float, delta: float) -> void:
	var fast := clampf(absf(_speed) / 5.0, 0.0, 1.0)
	_wind.volume_db = lerpf(-30.0, -9.0, sqrt(fast))
	_wind.pitch_scale = lerpf(0.85, 1.2, fast)
	_effort = move_toward(_effort, fast, delta * (0.09 if fast > _effort else 0.16))
	if not pack.stay:
		_went += absf(deg_to_rad(turn)) * 32.0
		if _went > 1.75: # Half a stride of theirs.
			_went = fmod(_went, 1.75)
			var beside := P83Plan.place(_angle + randf_range(-4.0, 6.0), 32.2, 0.3)
			sound("finale_p83_feet_%d" % (randi() % 4), beside, lerpf(-17.0, -3.0, fast) + share() * 2.0, randf_range(0.94, 1.06))
	_breaths += delta * lerpf(0.55, 1.5, _effort)
	if _breaths > 1.0:
		_breaths -= 1.0
		if _effort > 0.35:
			_breathe("in", -30.0 + _effort * 9.0)
			get_tree().create_timer(0.42 / lerpf(0.7, 1.3, _effort)).timeout.connect(_breathe.bind("out", -29.0 + _effort * 9.0))


func _breathe(way: String, volume_db: float) -> void:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream("finale_p83_breath_%s_%d" % [way, randi() % 2])
	speaker.volume_db = volume_db
	speaker.pitch_scale = randf_range(0.93, 1.05)
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()


func _eye() -> Camera3D:
	return get_viewport().get_camera_3d() if Args.has("shots") else player().camera


func _physics_process(_delta: float) -> void:
	var at := player_at()
	if player().is_on_floor():
		_safe = at
	elif at.y < -4.0:
		var angle := P83Plan.angle_of(at if _safe == Vector3.INF else _safe)
		player().place(to_global(P83Plan.place(angle, 36.0, 0.1)))


func _count(turn: float, jumped: bool) -> void:
	if is_done():
		return
	var lap := P83Plan.number("lap")
	if turned < 0.0:
		var from_start := wrapf(_angle - P83Plan.number("start"), -180.0, 180.0)
		if not jumped and turn > 0.0 and from_start >= 0.0 and from_start < 8.0:
			turned = from_start
	else:
		turned += turn
		if turned < 0.0:
			turned = -1.0
	_ribbon_node.visible = turned > lap * 0.6
	if turned >= lap:
		_arrive()


func _arrive() -> void:
	turned = P83Plan.number("lap")
	_cut = 0.0
	var at := player_at()
	_ribbon.set_shader_parameter(&"where", Vector2(at.x, at.z).length())
	pack.stop()
	sound("finale_p83_ribbon", P83Plan.place(P83Plan.number("finish"), 36.0, 1.2), -6.0)
	finish()
	var mark := "res://game/props/finale/purgatorio/purgatorio_mark.gd"
	if ResourceLoader.exists(mark):
		(load(mark) as GDScript).call(&"release", player(), Finale.marks())


func _show_hour() -> void:
	var now := share()
	if absf(now - _shown) < 0.0002:
		return
	_shown = now
	P83Hours.show(self, now)
	if _track != null:
		_track.set_shader_parameter(&"passed", now if turned >= 0.0 or is_done() else 0.0)


## The lines on the cornice, one strip for each.
func _cut_words() -> void:
	var front := P83Plan.number("front") - 0.15
	for entry: Array in P83Plan.of("words"):
		var picture := load("res://art/textures/finale_p83/words_%d_%d.png" % [entry[0], entry[1]]) as Texture2D
		var tall := 0.58
		var wide := tall * picture.get_width() / picture.get_height()
		var strip := part(_strip(float(entry[2]), wide, tall, front), Vector3.ZERO)
		var gold := ShaderMaterial.new()
		gold.shader = WORDS
		gold.set_shader_parameter(&"words", picture)
		gold.set_shader_parameter(&"size", Vector2(wide, tall))
		strip.material_override = gold
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _strip(from: float, wide: float, tall: float, out: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := ceili(wide / 0.4)
	for i: int in steps + 1:
		var k := i / float(steps)
		var angle := from + rad_to_deg(wide * k / out)
		var way := Vector3(cos(deg_to_rad(angle)), 0, -sin(deg_to_rad(angle)))
		for up: int in 2:
			tool.set_normal(way)
			tool.set_uv(Vector2(k, 1.0 - up))
			tool.add_vertex(way * out + Vector3.UP * (3.17 + tall * up))
	for i: int in steps:
		for j: int in [0, 1, 2, 2, 1, 3]:
			tool.add_index(i * 2 + j)
	return tool.commit()


## Across the finish, from the wall to the rim. UV.x is the distance from the middle.
func _ribbon_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var angle := P83Plan.number("finish")
	var count := 64
	for i: int in count + 1:
		var out := lerpf(32.4, 39.7, i / float(count))
		for up: int in 2:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(out, up))
			tool.add_vertex(P83Plan.place(angle, out, 1.06 + 0.13 * up))
	for i: int in count:
		for j: int in [0, 1, 2, 2, 1, 3]:
			tool.add_index(i * 2 + j)
	return tool.commit()
