class_name GymHurdles
extends Prop
## Ten hurdles hinged on the rail of the running track. A lever swings them out
## across the lanes, one after another round the building, and folds them again.
##
## While they are out, whoever runs there can jump. A hurdle that is hit swings
## away, holds the runner up and springs back. Its origin is in the middle of the
## building, on level 20's floor, and the lever stands beside the pace light.

## Where they stand, in meters from the start line. None is at a corner or a seat.
const PLACES: Array[float] = [11.0, 25.8, 32.8, 39.8, 58.4, 70.4, 91.6, 98.6, 105.6, 120.0]
const HINGE := 0.1 # `out` of the posts.
const LONG := 1.32
const TOP := 0.5 ## Of the board that has to be cleared.
const LEAP := 4.3 ## Meters a second, for a jump of about 0.75 m.
const FOLDED := PI / 2.0
const SPRING := 16.0
const DRAG := 3.0
const WAVE := 0.16 ## Seconds from one hurdle to the next.
const TOUCH := 0.24 ## How near a runner's middle comes to a hurdle they hit.
const STUMBLE := 0.3 ## What is left of their speed.
const LEVER := Vector3(3.72, 0, 12.75)
const HEAD := Vector3(3.72, 1.12, 12.75)
## The bells at the hurdles play a scale to a runner who clears them all.
const SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]

var is_out := false
## How many were cleared, and how many are behind the runner, on this lap.
var cleared := 0
var met := 0
## The fastest lap over the hurdles in seconds, or NAN, and what was cleared on it.
var best := NAN
var best_cleared := 0

var _arms: Array[Node3D] = []
var _angles := PackedFloat32Array()
var _speeds := PackedFloat32Array()
var _waits := PackedFloat32Array() # Until each one follows the lever.
var _goes_out := PackedByteArray()
var _hit := PackedByteArray() # Not to be hit twice in one pass.
var _was := -1.0 # The runner's place along the lap.
var _is_lap := false # The hurdles were out when this lap began.
var _gave_leap := false
var _has_told := false
var _handle: Node3D
var _board: GymBulbs
var _offer: GymOffer


func _ready() -> void:
	remember()
	add_to_group(GymClub.LISTENERS)
	var arm := _arm_mesh()
	var posts := BowlingAssembly.new()
	var post := _post_mesh()
	for i: int in PLACES.size():
		var at := GymTrackPath.at(PLACES[i], HINGE)
		var out := (GymTrackPath.at(PLACES[i], 1.0) - at).normalized()
		var hinge := pivot(at)
		hinge.basis = Basis(out, Vector3.UP, out.cross(Vector3.UP))
		posts.whole(post, hinge.transform)
		var swing := pivot(Vector3.ZERO, hinge)
		part(arm, Vector3.ZERO, swing)
		_arms.append(swing)
	part(posts.build(), Vector3.ZERO)
	_angles.resize(PLACES.size())
	_speeds.resize(PLACES.size())
	_waits.resize(PLACES.size())
	_goes_out.resize(PLACES.size())
	_hit.resize(PLACES.size())
	_build_lever()
	_set_at_once()
	set_physics_process(false)
	var guard := Timer.new() # Nothing here runs until somebody is on this level.
	guard.wait_time = 0.3
	guard.timeout.connect(func() -> void:
		if is_out and not is_physics_processing() and _runner() != null:
			set_physics_process(true))
	add_child(guard)
	guard.start()


func _exit_tree() -> void:
	_give_leap(null)


func capture() -> Dictionary:
	return {"out": is_out, "best": -1.0 if is_nan(best) else best, "cleared": best_cleared}


func restore(state: Dictionary) -> void:
	is_out = bool(state.get("out", false))
	var kept := float(state.get("best", -1.0))
	best = kept if kept > 0.0 else NAN
	best_cleared = int(state.get("cleared", 0))
	_set_at_once()


## The track tells everybody about each lap.
func heard(what: StringName, details: Dictionary) -> void:
	if what != &"lap":
		return
	if _is_lap and is_out and met >= PLACES.size():
		var seconds := float(details.seconds)
		var is_best := is_nan(best) or seconds < best
		if is_best:
			best = seconds
			best_cleared = cleared
		Captions.say(self, "Hurdles: %s. %d of %d cleared.%s" % [_time(seconds), cleared, PLACES.size(), " Your best." if is_best else ""])
		_show_board()


## Swings them all out, or folds them all.
func swing(out: bool) -> void:
	is_out = out
	_is_lap = false
	for i: int in PLACES.size():
		_waits[i] = 0.25 + i * WAVE
	create_tween().tween_property(_handle, "rotation:x", _tilt(), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound("gym_training_lever", HEAD, -4.0, 0.9)
	_show_board()
	set_physics_process(true)


## How far a hurdle is swung: 0 across the track, and FOLDED along the rail.
func angle_of(index: int) -> float:
	return _angles[index]


func _build_lever() -> void:
	var stand := BowlingAssembly.new()
	stand.lathe([Vector2(0.17, 0), Vector2(0.17, 0.02), Vector2(0.03, 0.05), Vector2(0.026, 0.08), Vector2(0.026, 0.95), Vector2(0, 0.95)], LEVER, "#cfd2d6 r0.26 m0.5", Vector3.ZERO, 24)
	stand.rounded(Vector3(0.44, 0.4, 0.1), 0.03, HEAD, "#f1ece0 r0.35")
	stand.box(Vector3(0.442, 0.03, 0.102), HEAD - Vector3(0, 0.165, 0), "#f2b632 r0.5")
	stand.rounded(Vector3(0.37, 0.18, 0.012), 0.005, HEAD + Vector3(0, 0.055, -0.052), "#1c2b4a r0.45")
	stand.text("HURDLES", 0.04, HEAD + Vector3(0, 0.168, -0.0515), "#1c2b4a r0.6", "round", Vector3(0, 180, 0))
	for x: float in [-0.022, 0.022]: # What the lever turns in, at the side of the head.
		stand.cylinder(0.05, 0.012, HEAD + Vector3(0.25 + x, -0.05, 0), "#cfd2d6 r0.26 m0.5", Vector3(0, 0, 90))
	part(stand.build(), Vector3.ZERO)
	_board = GymBulbs.new(Vector2i(52, 18), 0.35)
	_board.position = HEAD + Vector3(0, 0.055, -0.0595)
	_board.rotation.y = PI
	add_child(_board)
	_handle = pivot(HEAD + Vector3(0.25, -0.05, 0))
	var stick := BowlingAssembly.new()
	stick.cylinder(0.011, 0.3, Vector3(0, 0.16, 0), "#cfd2d6 r0.26 m0.5")
	stick.cylinder(0.03, 0.026, Vector3.ZERO, "#1c2b4a r0.4", Vector3(0, 0, 90))
	stick.ball(Vector3.ONE * 0.062, Vector3(0, 0.325, 0), "#e4572e r0.35", Vector3.ZERO, 20)
	part(stick.build(), Vector3.ZERO, _handle)
	_offer = GymOffer.add(self, Vector3(0.62, 0.62, 0.3), HEAD + Vector3(0.06, 0.02, 0), func() -> String:
		return "Fold the hurdles" if is_out else "Swing out the hurdles", func(_player: Player) -> void: swing(not is_out))


func _set_at_once() -> void:
	for i: int in PLACES.size():
		_goes_out[i] = int(is_out)
		_angles[i] = 0.0 if is_out else FOLDED
		_speeds[i] = 0.0
		_waits[i] = 0.0
		_arms[i].rotation.y = _angles[i]
	_handle.rotation.x = _tilt()
	_show_board()


## The lever leans toward whoever pulled it while the hurdles are out.
func _tilt() -> float:
	return deg_to_rad(-52.0 if is_out else 24.0)


func _time(seconds: float) -> String:
	return GymClub.written(GymTrack.RECORD, seconds)


func _show_board() -> void:
	if is_nan(best):
		_board.say(["BEST", "-"], GymBulbs.AMBER if is_out else GymBulbs.DIM)
	else:
		_board.say([_time(best), "%d OF %d" % [best_cleared, PLACES.size()]], GymBulbs.AMBER)


## The player, if they are on this level.
func _runner() -> Player:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return null
	var height := to_local(player.global_position).y
	return player if height > -0.6 and height < 2.0 else null


func _physics_process(delta: float) -> void:
	var is_moving := _swing_arms(delta)
	var player := _runner()
	var spot := Vector2.INF
	if player != null and is_out:
		var local := to_local(player.global_position)
		spot = Vector2(local.x, local.z)
		if not GymTrackPath.holds(spot):
			spot = Vector2.INF
	_give_leap(player if spot != Vector2.INF else null)
	if spot == Vector2.INF:
		_was = -1.0
		if not is_moving and (player == null or not is_out):
			set_physics_process(false)
		return
	var now := GymTrackPath.along_of(spot)
	if _was >= 0.0:
		_run(player, _was, now, player.global_position.y - global_position.y - GymTrackPath.bank(spot))
	_was = now


## One step of the runner past the hurdles.
func _run(player: Player, from: float, to: float, height: float) -> void:
	var ahead := wrapf(to - from, -GymTrackPath.LAP / 2.0, GymTrackPath.LAP / 2.0)
	if absf(ahead) > 1.0:
		return
	if ahead > 0.0 and to < from: # Over the start line.
		_is_lap = true
		cleared = 0
		met = 0
		_hit.fill(0)
	for i: int in PLACES.size():
		var gap := to - PLACES[i]
		if absf(gap) > 1.5:
			continue
		if _goes_out[i] == 0 or absf(_angles[i]) > 0.5:
			if gap > TOUCH and from - PLACES[i] <= TOUCH and _hit[i] == 1:
				_pass(i, false)
			continue
		if absf(gap) < TOUCH and height < TOP and _hit[i] == 0 and ahead != 0.0:
			_knock(i, signf(ahead), player)
		if gap > TOUCH and from - PLACES[i] <= TOUCH:
			_pass(i, _hit[i] == 0)


func _pass(index: int, is_clear: bool) -> void:
	_hit[index] = 0
	met += 1
	if is_clear:
		sound("gym_hall_desk_bell", _arms[index].get_parent_node_3d().position + Vector3.UP, -7.0, 0.75 * pow(2.0, SCALE[mini(cleared, SCALE.size() - 1)] / 12.0))
		cleared += 1


func _knock(index: int, way: float, player: Player) -> void:
	_hit[index] = 1
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_speeds[index] = way * clampf(speed * 2.4, 3.0, 12.0)
	player.velocity.x *= STUMBLE
	player.velocity.z *= STUMBLE
	sound("gym_court_rim_%d" % (index % 3), _arms[index].get_parent_node_3d().position + Vector3.UP * 0.5, -5.0, randf_range(0.8, 0.95))


## Moves each hurdle on its spring. True while any still moves.
func _swing_arms(delta: float) -> bool:
	var is_moving := false
	for i: int in PLACES.size():
		var at := _arms[i].get_parent_node_3d().position + Vector3.UP * 0.5
		if _waits[i] > 0.0:
			_waits[i] -= delta
			is_moving = true
			if _waits[i] <= 0.0:
				_goes_out[i] = int(is_out)
				sound("gym_training_flip", at, -2.0, 0.85)
		var rest := 0.0 if _goes_out[i] == 1 else FOLDED
		var off := _angles[i] - rest
		if absf(off) < 0.002 and absf(_speeds[i]) < 0.02:
			continue
		is_moving = true
		_speeds[i] += (-off * SPRING - _speeds[i] * DRAG) * delta
		_angles[i] += _speeds[i] * delta
		if absf(_angles[i]) > FOLDED: # Against the rail.
			_angles[i] = signf(_angles[i]) * FOLDED
			if absf(_speeds[i]) > 0.8:
				sound("gym_court_rim_soft", at, linear_to_db(clampf(absf(_speeds[i]) / 9.0, 0.1, 1.0)) - 3.0, 0.8)
			_speeds[i] *= -0.35
		if absf(_angles[i] - rest) < 0.002 and absf(_speeds[i]) < 0.02:
			_angles[i] = rest
			_speeds[i] = 0.0
		_arms[i].rotation.y = _angles[i]
	return is_moving


## Lets the player jump, here only. Null takes it back.
func _give_leap(player: Player) -> void:
	if player != null:
		if not _gave_leap and player.hop == 0.0:
			_gave_leap = true
			player.hop = LEAP
			if not _has_told:
				_has_told = true
				Captions.say(self, "Press Space to jump.")
	elif _gave_leap:
		_gave_leap = false
		var last := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
		if last != null:
			last.hop = 0.0


## What stands at the rail: a post with a bell on it.
static func _post_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.055, 0), Vector2(0.055, 0.012), Vector2(0.024, 0.02), Vector2(0.02, 0.03), Vector2(0.02, 0.78), Vector2(0, 0.78)], Vector3.ZERO, "#cfd2d6 r0.26 m0.5", Vector3.ZERO, 16)
	made.lathe([Vector2(0.044, 0.79), Vector2(0.041, 0.8), Vector2(0.034, 0.828), Vector2(0.02, 0.842), Vector2(0, 0.846)], Vector3.ZERO, "#f2b632 r0.26 m0.5", Vector3.ZERO, 20)
	made.ball(Vector3.ONE * 0.014, Vector3(0, 0.85, 0), "#1c2b4a r0.26 m0.5", Vector3.ZERO, 10)
	return made.build()


## One hurdle, reaching out along +X from its hinge, with its face to +Z.
static func _arm_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var chrome := "#cfd2d6 r0.26 m0.5"
	for y: float in [0.2, 0.47]: # What goes round the post.
		made.cylinder(0.029, 0.06, Vector3(0, y, 0), "#1c2b4a r0.4")
	made.tube([Vector3(0.02, 0.2, 0), Vector3(LONG - 0.08, 0.2, 0), Vector3(LONG - 0.02, 0.23, 0), Vector3(LONG - 0.01, 0.29, 0), Vector3(LONG - 0.01, 0.46, 0)], 0.014, chrome, 10)
	made.tube([Vector3(LONG - 0.12, 0.2, 0), Vector3(LONG - 0.12, 0.05, 0)], 0.012, chrome, 10)
	made.cylinder(0.034, 0.022, Vector3(LONG - 0.12, 0.034, 0), "#1d1f24 r0.7", Vector3(0, 0, 90)) # A small wheel carries the end.
	made.tube([Vector3(LONG * 0.5, 0.2, 0), Vector3(LONG * 0.5, 0.45, 0)], 0.01, chrome, 8)
	made.rounded(Vector3(LONG - 0.03, 0.09, 0.022), 0.009, Vector3(LONG / 2.0 + 0.015, 0.455, 0.004), "#f1ece0 r0.4")
	for i: int in 3:
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(0.15, 0.091, 0.0012), Vector3(0.14 + i * (LONG - 0.26) / 2.0, 0.455, 0.004 + side * 0.0113), ["#1c2b4a r0.5", "#f2b632 r0.5", "#1c2b4a r0.5"][i])
	return made.build()
