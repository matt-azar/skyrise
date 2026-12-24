class_name GymTrack
extends Prop
## The running track on level 20: its banked corners and paint, the lap clock over
## the start line, a split lamp at each corner and the pace light that runs ahead.
##
## The clock starts by itself when somebody crosses the line. A lap counts when
## they pass all four corners in order and stay off the cardio floor. Its origin is
## in the middle of the building, on level 20's floor.

const GROUP := &"gym_track"
const RECORD := "track_lap"
const LENS_STEP := 0.55
const SHOW_LAP := 3.5
## Seconds a lap the pace light can run, slowest first. 0 is off.
const PACES: Array[float] = [0.0, 50.0, 40.0, 32.0, 27.5, 25.0]
const LEG := 0.31 # Between two footfalls at a run.

## Seconds into the lap, or -1 while nobody runs.
var clock := -1.0
var laps := 0
var last_lap := NAN
var pace := 0
## Corners passed on this lap.
var passed := 0
var is_cut := false
## How far round the pace light is, or -1.
var rabbit := -1.0
## True while somebody runs half a lap behind.
var followed := false

var _boards: Array[GymBulbs] = []
var _splits: Array[GymBulbs] = []
var _split_times: Array[float] = [NAN, NAN, NAN, NAN]
var _was := Vector2.INF
var _best_at_start := NAN
var _lenses: ShaderMaterial
var _glow: OmniLight3D
var _shown_for := 0.0
var _idle := 0.0
var _run := 0.0 # Meters since the last time somebody followed.
var _next_follow := 95.0
var _step_in := 0.0
var _steps := 0
var _stopping := false
var _dice := RandomNumberGenerator.new()


static func of(from: Node) -> GymTrack:
	return from.get_tree().get_first_node_in_group(GROUP) as GymTrack


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_dice.seed = 64
	var rubber := GymTrackPaint.banking()
	part(rubber, Vector3.ZERO)
	var ground := CollisionShape3D.new()
	ground.shape = rubber.create_trimesh_shape()
	add_child(ground)
	part(GymTrackPaint.paint(), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: int in 2: # Over the line, one face for each way of coming.
		var board := GymBulbs.new(Vector2i(40, 9), 1.36)
		board.position = Vector3(-0.092 if side == 0 else 0.092, 2.72, 14.02)
		board.rotation.y = -PI / 2.0 if side == 0 else PI / 2.0
		add_child(board)
		_boards.append(board)
	for i: int in 4: # Ahead on the wall as a runner comes to the corner.
		var from := GymTrackPath.CORNERS[i]
		var before := Vector2(0, 1).rotated(-i * PI / 2.0)
		var ahead := before.rotated(-PI / 2.0)
		var spot := from + ahead * 1.6 + before * 0.82
		var lamp_box := pivot(Vector3(spot.x, 2.05, spot.y))
		lamp_box.rotation.y = atan2(-ahead.x, -ahead.y)
		var case := BowlingAssembly.new()
		case.rounded(Vector3(0.92, 0.4, 0.07), 0.03, Vector3.ZERO, "#1c2b4a r0.45")
		case.rounded(Vector3(0.96, 0.44, 0.04), 0.02, Vector3(0, 0, -0.02), "#cfd2d6 r0.26 m0.5")
		case.text("CORNER %d" % (i + 1), 0.075, Vector3(0, 0.125, 0.0365), "#f2b632 r0.5", "round")
		part(case.build(), Vector3.ZERO, lamp_box)
		var split := GymBulbs.new(Vector2i(32, 9), 0.8)
		split.position = Vector3(0, -0.055, 0.037)
		lamp_box.add_child(split)
		_splits.append(split)
	_build_lenses()
	_glow = lamp(Vector3.ZERO, Color("ffb23a"), 1.6, 2.4)
	_glow.hide()
	_show_time()
	set_physics_process(false)
	var guard := Timer.new() # Nothing here runs until somebody is on this level.
	guard.wait_time = 0.3
	guard.timeout.connect(func() -> void:
		if not is_physics_processing() and _runner() != null:
			set_physics_process(true))
	add_child(guard)
	guard.start()


func capture() -> Variant:
	return {"pace": pace, "laps": laps, "last": last_lap if not is_nan(last_lap) else -1.0}


func restore(state: Variant) -> void:
	pace = clampi(int(state.pace), 0, PACES.size() - 1)
	laps = int(state.laps)
	last_lap = float(state.last) if float(state.last) > 0.0 else NAN


func set_pace(new_pace: int) -> void:
	pace = posmod(new_pace, PACES.size())
	rabbit = 0.0 if pace > 0 else -1.0 # It waits on the line.
	_show_rabbit()


func _build_lenses() -> void:
	var count := floori(GymTrackPath.LAP / LENS_STEP)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	_lenses = ShaderMaterial.new()
	_lenses.shader = load("res://game/props/gym/training_pace.gdshader") as Shader
	_lenses.set_shader_parameter(&"lap", GymTrackPath.LAP)
	many.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0.03, 0.008), Vector2(0.018, 0.014), Vector2(0, 0.016)]), _lenses, 10)
	many.instance_count = count
	for i: int in count:
		var along := i * GymTrackPath.LAP / count
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, GymTrackPath.at(along, 0.035)))
		many.set_instance_custom_data(i, Color(along, 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.name = "PaceLights"
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


## The player, if they are on this level.
func _runner() -> Player:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return null
	var height := to_local(player.global_position).y
	return player if height > -0.6 and height < 1.5 else null


func _physics_process(delta: float) -> void:
	var player := _runner()
	if player == null:
		if clock >= 0.0:
			_stop()
		followed = false
		_was = Vector2.INF
		set_physics_process(false)
		return
	var local := to_local(player.global_position)
	var now := Vector2(local.x, local.z)
	if _was != Vector2.INF:
		_move(_was, now, delta)
	_was = now
	_run_rabbit(delta)
	_follow(player, now, delta)


## One step of the player, on the plan.
func _move(from: Vector2, to: Vector2, delta: float) -> void:
	var in_lane := to.y > GymTrackPath.INNER.y - 0.05 and to.y < GymTrackPath.INNER.y + 1.7
	var crossed := in_lane and from.x < 0.0 and to.x >= 0.0 and from.distance_to(to) < 1.0
	if clock >= 0.0:
		clock += delta
		_shown_for -= delta
		# Standing about ends the run.
		_idle = _idle + delta if from.distance_to(to) < 0.5 * delta else 0.0
		if not is_cut and not GymTrackPath.holds(to, 0.45):
			is_cut = true
		if passed < 4:
			var corner := GymTrackPath.CORNERS[passed]
			if (to - corner).dot(corner.sign()) > -0.4 and (to.abs() - GymTrackPath.INNER).x > -0.35 and (to.abs() - GymTrackPath.INNER).y > -0.35:
				_pass_corner()
		if in_lane and from.x >= 0.0 and to.x < 0.0 or _idle > 20.0:
			_stop()
	if crossed:
		_cross()
	elif clock >= 0.0:
		_show_time()


func _pass_corner() -> void:
	_split_times[passed] = clock
	_splits[passed].say(["%05.2f" % clock], GymBulbs.AMBER if not is_cut else GymBulbs.RED)
	var at := _splits[passed].global_position
	sound("gym_training_split", to_local(at), -8.0, 1.0 + passed * 0.12)
	passed += 1


func _cross() -> void:
	var is_clean := clock >= 0.0 and passed == 4 and not is_cut
	if is_clean:
		last_lap = clock
		laps += 1
		_shown_for = SHOW_LAP
		sound("gym_training_buzz", Vector3(0, 2.6, 14.0), -5.0)
		var is_best := GymClub.post(self, RECORD, last_lap)
		var line := "Lap: %s." % GymClub.written(RECORD, last_lap)
		if GymClub.beats(RECORD, last_lap, GymClub.records()[RECORD].mark) and is_best:
			line += " That beats the board."
		elif is_best:
			line += " Your best."
		Captions.say(self, line)
		GymClub.tell(self, &"lap", {"seconds": last_lap, "laps": laps})
		fact("gym_track_lap")
	elif clock >= 0.0 and passed > 0:
		_shown_for = SHOW_LAP
		Captions.say(self, "No lap. It counts all four corners, and only the track.")
		last_lap = NAN
	else:
		_shown_for = 0.0
		sound("gym_training_split", Vector3(0, 2.6, 14.0), -8.0, 0.8)
	clock = 0.0
	passed = 0
	is_cut = false
	_idle = 0.0
	if rabbit < 0.0 and pace > 0 or rabbit >= 0.0:
		rabbit = 1.5 # A little ahead, from the first step.
	_show_time()


func _stop() -> void:
	clock = -1.0
	passed = 0
	is_cut = false
	rabbit = 0.0 if pace > 0 else -1.0
	_show_rabbit()
	_show_time()


func _show_time() -> void:
	if not is_inside_tree():
		return
	var line := "READY"
	var color := GymBulbs.AMBER
	if clock >= 0.0:
		line = GymClub.written(RECORD, clock)
		if _shown_for > 0.0:
			line = GymClub.written(RECORD, last_lap) if not is_nan(last_lap) else "NO LAP"
			color = GymBulbs.GREEN if not is_nan(last_lap) else GymBulbs.RED
	elif not is_nan(last_lap):
		line = GymClub.written(RECORD, last_lap)
	for board: GymBulbs in _boards:
		board.say([line], color)
	if clock < 0.0:
		for i: int in 4:
			_splits[i].say(["-"], GymBulbs.DIM)


func _run_rabbit(delta: float) -> void:
	if pace == 0 or clock < 0.0:
		return
	rabbit = fposmod(rabbit + delta * GymTrackPath.LAP / PACES[pace], GymTrackPath.LAP)
	_show_rabbit()


func _show_rabbit() -> void:
	_lenses.set_shader_parameter(&"now", rabbit)
	_glow.visible = rabbit >= 0.0
	if rabbit >= 0.0:
		_glow.position = GymTrackPath.at(rabbit, 0.3) + Vector3.UP * 0.22


## Once in a while there is a second runner, always half a lap behind. They stop
## when the player stops, one step late.
func _follow(player: Player, now: Vector2, delta: float) -> void:
	var pace_now := Vector2(player.velocity.x, player.velocity.z).length()
	var is_running := pace_now > 2.0 and GymTrackPath.holds(now, 0.3) and player.station == null
	if is_running:
		_run += pace_now * delta
		_stopping = false
		if not followed and _run > _next_follow:
			followed = true
			_steps = 0
	if not followed:
		return
	if not is_running and not _stopping:
		_stopping = true
		_step_in = LEG * 1.15
	_step_in -= delta
	if _step_in > 0.0:
		return
	_step_in = LEG * _dice.randf_range(0.96, 1.05) * clampf(Player.SPRINT_SPEED / maxf(pace_now, 2.0), 1.0, 1.7)
	_steps += 1
	var there := GymTrackPath.at(GymTrackPath.along_of(now) + GymTrackPath.LAP / 2.0, 0.4)
	sound("step_hard_%d" % _dice.randi_range(0, 7), there, 7.0, 0.9)
	if _stopping or _steps > 90:
		followed = false
		_run = 0.0
		_next_follow = _dice.randf_range(190.0, 420.0)
