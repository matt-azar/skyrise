class_name D93Climb
extends FinaleAct
## The golden ladder, and the climb. Forward goes up it hand over hand, each rung a small effort.
## Higher up every rung costs less: they stand farther apart, the hands let go, and in the end
## forward does nothing any more. Then looking up is enough, and it lifts the player into the light.
##
## Nothing can go wrong. Whoever lets go hangs there. Back goes down again, and from the crown
## one can float down through the middle. Heights are counted from the floor of the garth.

enum {AWAY, ON, LANDING}

const FOOT := 0.12 ## Where the feet are on the first rung.
const EVEN := 8.0 ## Up to here the rungs are as far apart as on any ladder.
const SPACING := 0.42
const WIDENS := 33.0
const FLOATS := 86.0 ## Where forward stops helping.
const LOOK_FROM := 74.0
const TOP := D93Hall.TOP
const OFF := 0.64 ## Of the climber from the rungs.
const LOOK_UP := 0.36 ## Radians.
const LIFT := 17.0 ## Meters a second, at most.
const BEAMS := 0.925
const LAST_RUNG := 150.0
const HANDS_UP := 30.0 ## The hands are gone here.
const HINT := "[W]  Climb     [S]  Climb down"
const RISE := preload("res://game/props/finale/paradiso/d93_rise.gdshader")
const HAND := preload("res://game/props/finale/paradiso/d93_hand.gdshader")
const SHAFT := preload("res://game/props/finale/paradiso/d93_shaft.gdshader")

var state := AWAY
var height := 0.0
var speed := 0.0

var _hall: D93Hall
var _side := 1.0 # Which side of the ladder they are on: 1 is the south.
var _effort := 0.0 # How hard they climb just now, from -1 to 1.
var _wanted := 0.0 # Seconds since forward began to do nothing.
var _still := 0.0
var _sinking := false # They came down from the crown, and float on without a key.
var _sank := 0.0
var _leaning := 0.0 # Seconds of walking against the ladder.
var _rungs: PackedFloat32Array = []
var _hands: Array[MeshInstance3D] = []
var _hand_paint: ShaderMaterial
var _holds: Array[float] = [0.0, 0.0] # The height of each hand.
var _last_rung := 0
var _land_from: Vector3
var _landed := 0.0
var _rush: ShaderMaterial
var _rushed := -1.0
var _shaft: ShaderMaterial
var _upright_view: Transform3D
var _leaned: Transform3D
var _told := ""
var _feet: Array[Interactable] = []


## How many rungs there are up to a height, and the other way round.
static func rungs_to(up: float) -> float:
	if up <= EVEN:
		return up / SPACING
	return EVEN / SPACING + WIDENS / SPACING * (1.0 - exp(-(up - EVEN) / WIDENS))


static func gap_at(up: float) -> float:
	return SPACING * exp(maxf(up - EVEN, 0.0) / WIDENS)


## 0 with the whole weight of the body, 1 with none of it.
static func lightness(up: float) -> float:
	return smoothstep(3.0, 58.0, up)


func focus() -> Vector3:
	if state == AWAY and player_at().y < 4.0 and player_at().length() > 4.0:
		return to_global(Vector3(0, 3.0, 0))
	return to_global(Vector3(0, TOP + 20.0, 0))


func _build() -> void:
	process_priority = 50 # After the player's camera.
	_hall = D93Hall.of(self)
	_build_ladder()
	_build_hands()
	_feet.append(handle("Climb", Vector3(1.7, 2.0, 0.24), Vector3(0, 1.45, 0), _take_hold))
	for i: int in 12: # All round the opening in the crown.
		var a := i * 30.0
		var edge := handle("Go down", Vector3(2.5, 0.62, 0.5), D93Hall.on(a, 4.78, TOP + 0.25), _step_off)
		edge.rotation.y = deg_to_rad(a)
		_feet.append(edge)


func _build_ladder() -> void:
	var up := DOME_FOOT + SPACING
	while up < LAST_RUNG:
		_rungs.append(up)
		up += gap_at(up)
	var held := _hall.metal(1.0, Color("#eadcc0"), 0.75)
	held.set_shader_parameter(&"worn_at", Vector3(0.36, 0, 0))
	held.set_shader_parameter(&"leaf_size", 0.045)
	var fades := ShaderMaterial.new()
	fades.shader = RISE
	var climbing: Array[ShaderMaterial] = [_hall.metal(1.0, Color("#eadcc0"), 0.4), ShaderMaterial.new()]
	climbing[0].set_shader_parameter(&"leaf_size", 0.075)
	climbing[1].shader = RISE
	for paint: ShaderMaterial in climbing: # The same vine, drawn.
		paint.set_shader_parameter(&"strips", _hall.strips)
		paint.set_shader_parameter(&"frieze", float(D93Hall.VENUS))
	var plain := _upright()
	# The uprights, which fade into the light above.
	var beams: Dictionary[String, Array] = {"mid": [], "far": []}
	for i: int in 60:
		var kind := "mid" if i < 11 else "far"
		for side: float in [-1.0, 1.0]:
			beams[kind].append(Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), Vector3(side * BEAMS, DOME_FOOT - 0.12 + i * 2.52, 0)))
	_hall.many(plain, beams.mid, climbing[0])
	_hall.many(plain, beams.far, climbing[1]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rungs: Array[Array] = [[]]
	var far: Array[Transform3D] = []
	for at: float in _rungs:
		if at > 32.0:
			far.append(Transform3D(Basis.IDENTITY, Vector3(0, at, 0)))
			continue
		if rungs[-1].size() == 6: # A few at a time. Only those near the hands are drawn in full.
			rungs.append([])
		rungs[-1].append(Transform3D(Basis.IDENTITY, Vector3(0, at, 0)))
	for some: Array in rungs:
		_hall.many(D93Hall.model("rung"), some, held).visibility_range_end = 7.0
		_hall.many(D93Hall.model("rung_far"), some, held).visibility_range_begin = 7.0
	_hall.many(D93Hall.model("rung_far"), far, fades).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.3, 4.0, 0.24)
		solid.shape = shape
		solid.position = Vector3(side * BEAMS, 2.2, 0)
		add_child(solid)
	var middle := CollisionShape3D.new()
	var plank := BoxShape3D.new()
	plank.size = Vector3(1.6, 4.0, 0.09)
	middle.shape = plank
	middle.position = Vector3(0, 2.2, 0)
	add_child(middle)
	# The light that stands round it.
	_shaft = ShaderMaterial.new()
	_shaft.shader = SHAFT
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var light := part(quad, Vector3.ZERO)
	light.visibility_range_end = 0.0
	light.material_override = _shaft
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.custom_aabb = AABB(Vector3(-12, -5, -12), Vector3(24, 300, 24))


## An upright without its carving: a bar with a roll at each corner.
func _upright() -> ArrayMesh:
	var outline := PackedVector2Array()
	var normals := PackedVector2Array()
	for corner: int in 4:
		var x := 1.0 if corner in [0, 3] else -1.0
		var z := 1.0 if corner < 2 else -1.0
		for i: int in 7:
			var a := lerpf(-0.9, PI * 0.5 + 0.9, i / 6.0) + corner * PI * 0.5
			var way := Vector2(cos(a), sin(a))
			outline.append(Vector2(x * 0.126, z * 0.096) + way * 0.026)
			normals.append(way)
		# The field to the next corner lies a little deeper.
		var flat_ := Vector2.from_angle((corner + 1) * PI * 0.5)
		var next := Vector2(-flat_.y, flat_.x)
		var half_ := Vector2(0.133, 0.103).dot(flat_.abs())
		var wide := Vector2(0.126, 0.096).dot(next.abs()) - 0.022
		for end: float in [-1.0, 1.0]:
			outline.append(flat_ * half_ + next * wide * end)
			normals.append(flat_)
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var faces := PackedInt32Array()
	var count := outline.size()
	for i: int in count:
		for up: float in [0.0, 2.52]:
			points.append(Vector3(outline[i].x, up, outline[i].y))
			ways.append(Vector3(normals[i].x, 0, normals[i].y))
		var a := i * 2
		var b := (i + 1) % count * 2
		faces.append_array(PackedInt32Array([a, b + 1, a + 1, a, b, b + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


const DOME_FOOT := D93Hall.DOME - 0.02


func _build_hands() -> void:
	_hand_paint = ShaderMaterial.new()
	_hand_paint.shader = HAND
	for i: int in 2:
		var hand := FinaleFigures.one("d93_hand", _hand_paint)
		hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hand.custom_aabb = AABB(Vector3.ONE * -0.6, Vector3.ONE * 1.2)
		hand.hide()
		add_child(hand)
		_hands.append(hand)


func _show_done() -> void:
	pass # The gate stands open by itself. The ladder is there to climb again, or to float up at once.


func _exit_tree() -> void:
	if state != AWAY and player() != null:
		_let_go()


func _tell(text: String) -> void:
	if text != _told:
		_told = text
		say(text)


func _take_hold(who: Player) -> void:
	if state != AWAY or who.frozen:
		return
	_side = -1.0 if player_at().z < 0.0 else 1.0
	_begin(who)
	height = maxf(player_at().y, FOOT)
	_tell(HINT)
	sound("d93_grip", Vector3(0, 1.3, _side * 0.1), -14.0)


## From the crown, over its edge.
func _step_off(who: Player) -> void:
	if state != AWAY or who.frozen:
		return
	_side = -1.0 if player_at().z < 0.0 else 1.0
	_begin(who)
	_sinking = true
	_sank = 0.0
	_land_from = player_at()
	height = _land_from.y


func _begin(who: Player) -> void:
	state = ON
	who.frozen = true
	who.gravity = 0.0
	who.velocity = Vector3.ZERO
	speed = 0.0
	_effort = 0.0
	_wanted = 0.0
	_still = 0.0
	_sinking = false
	_land_from = player_at()
	_landed = 0.0
	_last_rung = int(rungs_to(player_at().y))
	for i: int in 2:
		_holds[i] = player_at().y + 1.2 + 0.2 * i


func _let_go() -> void:
	state = AWAY
	var who := player()
	who.frozen = false
	who.gravity = Player.GRAVITY
	who.velocity = Vector3.ZERO
	_tell("")
	for hand: MeshInstance3D in _hands:
		hand.hide()


func _physics_process(delta: float) -> void:
	var who := player()
	if who == null or Finale.of(self).crossing:
		return
	match state:
		AWAY:
			_watch(who, delta)
		ON:
			_climb(who, delta)
		LANDING:
			_land(who, delta)


## Walking against the ladder takes hold of it, and falling into the middle of the crown is a way down.
func _watch(who: Player, delta: float) -> void:
	var at := player_at()
	var flat := Vector2(at.x, at.z).length()
	if flat < 1.3 and at.y > 2.0 and at.y < TOP - 40.0: # In the air beside it.
		_side = -1.0 if at.z < 0.0 else 1.0
		_begin(who)
		height = at.y
		return
	if who.frozen or who.station != null:
		return
	if at.y > TOP - 40.0 and flat < 5.4 and at.y < TOP - 0.5:
		_step_off(who)
		return
	if at.y < -9.0 or at.y > TOP + 30.0 or (at.y > 12.0 and at.y < TOP - 3.0): # Out of the place, somehow.
		who.place(to_global(Vector3(0, TOP + 0.1, -8.0) if at.y > 40.0 else D93Hall.on(0.0, 19.0, 0.1)))
		return
	var way := Input.get_vector(&"left", &"right", &"forward", &"back")
	var facing := Vector3(way.x, 0, way.y).rotated(Vector3.UP, who.yaw - global_rotation.y)
	var against := way.y < -0.5 and absf(at.x) < 0.75 and absf(at.z) < 0.75 and at.y < 2.0 and facing.z * at.z < -0.5 * absf(at.z)
	_leaning = _leaning + delta if against else 0.0
	if _leaning > 0.22:
		_leaning = 0.0
		_take_hold(who)


func _climb(who: Player, delta: float) -> void:
	who.velocity = Vector3.ZERO
	var free := who.station == null and not get_tree().paused
	var press := -Input.get_axis(&"forward", &"back") if free else 0.0
	var light := lightness(height)
	var done := is_done()
	var up_there := height >= LOOK_FROM or (done and height > 1.6)
	var looks := up_there and who.pitch > LOOK_UP and press > -0.1 and not (_sinking and press < 0.1)
	if press > 0.1 or (looks and who.pitch > 0.7):
		_sinking = false
	var goal := 0.0
	# Hand over hand, in pulses while there is weight to pull.
	_effort = move_toward(_effort, press, delta * lerpf(5.0, 1.4, light))
	var rate := lerpf(1.55, 2.25, smoothstep(2.0, 40.0, height))
	if _effort > 0.0 and height < FLOATS:
		var beat := 1.0 - lerpf(0.86, 0.0, smoothstep(4.0, 34.0, height)) * cos(TAU * rungs_to(height))
		goal = gap_at(height) * rate * _effort * beat * smoothstep(FLOATS, FLOATS - 13.0, height)
	elif _effort < 0.0:
		goal = -minf(gap_at(height) * rate * 1.25, 9.0) * -_effort
		if height > LOOK_FROM:
			goal = 12.0 * _effort
	if looks:
		goal = maxf(goal, lerpf(3.0, LIFT, smoothstep(LOOK_UP, 1.1, who.pitch)))
	if _sinking:
		goal = -15.0
	# Softly at both ends.
	if goal > 0.0:
		goal = minf(goal, sqrt(2.0 * 3.2 * maxf(TOP + 1.6 - height, 0.0)) + 0.7)
	elif goal < 0.0:
		goal = maxf(goal, -sqrt(2.0 * 3.0 * maxf(height - FOOT, 0.0)) - 0.35)
	if height < 34.0 and not _sinking and absf(speed) < 6.0:
		speed = lerpf(speed, goal, 1.0 - exp(-lerpf(14.0, 2.0, light) * delta))
	else:
		speed = move_toward(speed, goal, delta * (3.4 if goal > speed else 4.5))
	height += speed * delta
	# Whoever lets go up there sinks a little, and then hangs in the air.
	_still = 0.0 if absf(press) > 0.1 or looks or _sinking else _still + delta
	if _still > 0.0 and _still < 4.0:
		height -= 0.22 * light * sin(_still / 4.0 * PI) * delta
	height = maxf(height, FOOT - 0.05)
	_guide(who, press, looks, delta)
	_place(who, delta, light)
	_move_hands(light)
	var rung := int(rungs_to(height))
	if rung != _last_rung:
		if rung > _last_rung and height < 40.0:
			sound("d93_rung_%d" % (absi(rung) % 4), Vector3(0, height + 1.2, 0), lerpf(-15.0, -46.0, smoothstep(0.0, 34.0, height)), randf_range(0.95, 1.05))
		_last_rung = rung
	if not done and height > TOP - 52.0:
		_be_lifted()
	if height >= TOP + 1.0 and speed >= 0.0:
		state = LANDING
		_land_from = player_at()
		_landed = 0.0
		_tell("")
	elif height <= FOOT and (press < -0.1 or _sinking):
		who.place(to_global(Vector3(player_at().x, D93Hall.DOME, _side * 0.72)))
		_let_go()


## The prompts, which say what the keys do.
func _guide(who: Player, press: float, looks: bool, delta: float) -> void:
	if height > FLOATS - 9.0 and height < TOP - 30.0 and not looks and not _sinking:
		_wanted += delta
		if _wanted > (1.6 if press > 0.1 else 3.0):
			_tell("Look up     [S]  Climb down")
	elif looks:
		_wanted = 0.0
		if height > LOOK_FROM + 4.0:
			_tell("")
	elif height > 5.0 and height < FLOATS - 9.0 and _told == HINT:
		_tell("")
	if is_done() and height > 1.6 and height < 6.0 and not looks and not _sinking:
		_tell("Look up     [S]  Climb down")


func _place(who: Player, delta: float, light: float) -> void:
	_sank = minf(_sank + delta / (2.4 if _sinking or height > 40.0 else 0.45), 1.0)
	var beat := sin(PI * rungs_to(height)) * (1.0 - light)
	var at := Vector3(beat * 0.055, height, _side * OFF)
	if _sank < 1.0: # Over to the ladder.
		var t := smoothstep(0.0, 1.0, _sank)
		at.x = lerpf(_land_from.x, at.x, t)
		at.z = lerpf(_land_from.z, at.z, t)
		if _sinking and height > TOP - 1.0: # First up and over the edge.
			height = maxf(height, _land_from.y + sin(minf(t * 1.6, 1.0) * PI) * 0.7)
			at.y = height
			speed = maxf(speed, -0.6)
	# Hanging in the air, one breathes.
	at.y += sin(Time.get_ticks_msec() * 0.0011) * 0.05 * smoothstep(40.0, 80.0, height)
	who.global_position = to_global(at)


## Over the edge of the crown and down on its floor, before the gate.
func _land(who: Player, delta: float) -> void:
	who.velocity = Vector3.ZERO
	_landed = minf(_landed + delta / 3.4, 1.0)
	var t := smoothstep(0.0, 1.0, _landed)
	var goal := Vector3(0, TOP + 0.03, -6.6)
	var at := _land_from.lerp(goal, t)
	at.y = lerpf(_land_from.y, goal.y, t * t) + sin(t * PI) * 0.45
	who.global_position = to_global(at)
	if _landed >= 1.0:
		_let_go()


## "Then like a whirlwind all was upward rapt": the lights rush up past the player, and the way on opens.
func _be_lifted() -> void:
	_rushed = 0.0
	var node := _hall.flock(420, 2, Vector2(0.05, 0.16), 1.3)
	_rush = node.material_override as ShaderMaterial
	_rush.set_shader_parameter(&"base", height)
	finish()


## Where each hand holds on, and how it goes from one rung to the next but one.
func _move_hands(light: float) -> void:
	var shown := 1.0 - smoothstep(HANDS_UP - 13.0, HANDS_UP, height)
	_hand_paint.set_shader_parameter(&"shown", shown)
	_hand_paint.set_shader_parameter(&"light_through", smoothstep(4.0, HANDS_UP - 4.0, height))
	var step_ := rungs_to(height + 1.32 - DOME_FOOT) # The rung in front of the chest.
	for i: int in 2:
		var hand := _hands[i]
		hand.visible = shown > 0.01 and not _sinking
		if not hand.visible:
			continue
		var turn := (step_ + i) / 2.0
		var low := floorf(turn) * 2.0 - i
		var t := smoothstep(0.52, 1.0, turn - floorf(turn)) # It holds, and then it reaches.
		var a := _rung_at(low + 1.0)
		var b := _rung_at(low + 3.0)
		var up := lerpf(a, b, t)
		var side := -1.0 if i == 0 else 1.0
		var loose := smoothstep(HANDS_UP - 18.0, HANDS_UP, height) # In the end they only pass over the gold.
		var off := sin(t * PI) * 0.11 + loose * 0.09
		hand.position = Vector3(side * _side * (0.21 + loose * 0.05), up + sin(t * PI) * 0.03 + loose * 0.05, _side * (off + 0.004))
		# The arm hangs from the hand to the shoulder.
		var drop := clampf((up - (height + 1.38)) / 0.55, -0.35, 1.0)
		var lean := lerpf(-0.75, 0.42, (drop + 0.35) / 1.35)
		hand.basis = Basis(Vector3.UP, 0.0 if _side > 0.0 else PI) * Basis(Vector3.UP, side * 0.10) * Basis(Vector3.RIGHT, lean)
		hand.scale = Vector3(-side, 1, 1) * 0.94


## The height of a rung by its number, which need not be whole.
func _rung_at(number: float) -> float:
	var i := clampi(int(number) - 1, 0, _rungs.size() - 1)
	return _rungs[i]


func _process(delta: float) -> void:
	if _rushed >= 0.0:
		_rushed += delta / 9.0
		_rush.set_shader_parameter(&"went", clampf(_rushed, 0.0, 1.0))
		if _rushed > 1.0:
			_rushed = -1.0
			_hall.flocks.erase(_rush)
			for node: Node in _hall.get_children():
				if node is MultiMeshInstance3D and (node as MultiMeshInstance3D).material_override == _rush:
					node.queue_free()
	if state == ON: # The frame leans a little with each pull.
		var light := lightness(height)
		var pull := sin(PI * rungs_to(height)) * (1.0 - light)
		var camera := player().camera
		if camera.transform.is_equal_approx(_leaned): # The player's script hasn't set it anew.
			camera.transform = _upright_view
		_upright_view = camera.transform
		camera.rotate_object_local(Vector3.BACK, pull * 0.022)
		camera.rotate_object_local(Vector3.RIGHT, -absf(cos(PI * rungs_to(height))) * 0.012 * (1.0 - light) * clampf(absf(speed), 0.0, 1.0))
		_leaned = camera.transform
