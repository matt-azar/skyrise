class_name MobyChaseHunt
extends Node3D
## The three days of the chase, played on a MobyChaseWorld. It moves the boat, the whale
## and the player's eyes, and each MobyChaseDay says what happens, one beat after another.
##
## Whoever owns it calls `tick`, `pull` when the player presses, and sets `held`, `tiller`
## and `gaze`. Nothing can be lost here: what the player leaves undone happens by itself,
## only later or less well.

signal hinted(text: String)
## A day is over. The night after it is another beat, from which the next day starts.
signal day_done(day: int)
## The player should be put back aboard.
signal over

const RISE := -1.35 ## How deep the middle of his body lies while he swims along
const GOOD := 0.36 # Seconds a pull may miss the stroke by

var world: MobyChaseWorld
var rig := MobyChaseRig.new()
var whale: MobyChaseWhale
## Where the player's eyes are. Put the station's view in it.
var mount := Node3D.new()
var voice: Voice
var days: Array[MobyChaseDay] = []

# What the player does
var held := false
var tiller := 0.0
var gaze := Basis.IDENTITY ## Where the player looks
## Plays by itself, for tests and pictures.
var pilot := false
var muted := false

var day := 0
var beat := &""
var t := 0.0 ## Seconds since the beat began
var pulls := 0 ## Presses since the beat began
var pressed := false ## Pressed since the last tick

# The boat
var at := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var turn := 0.0
var heel := 0.0
var lift := Transform3D.IDENTITY ## Where she is thrown, from where she floats
var rowing := false
var zeal := 0.0 ## How well the player pulls, from 0 to 1
var good_pulls := 0
var forward := 0.0 ## Where the player stands: 0 astern, 1 in the bow
var forward_wanted := 0.0
var sway := Vector3.ZERO ## Moves the player's eyes, in the boat's space
var jolt := 0.0
## Eyes on the water instead of in the boat, or infinity.
var adrift := Vector3.INF
var adrift_yaw := 0.0

# The whale. His y counts from the sea's surface.
var him := Vector3(0, RISE, -200)
var him_yaw := 0.0
var him_pitch := 0.0
var him_roll := 0.0
var him_speed := 0.0
var him_wake := true
var him_breathes := true
var fast := false ## The line is fast to him
var fast_to := Vector3(0.4, 2.1, 3.2) ## Where on him

# The dart
var iron: MeshInstance3D
var iron_way := Vector3.ZERO
var iron_flies := false
var raised := 0.0 ## How far back the arm is
var irons_left := 2

var ship: MeshInstance3D
var flag: MeshInstance3D
var flag_look: ShaderMaterial
var hawk: MultiMeshInstance3D
var ship_at := Vector3(-60, 0, 420)
var ship_yaw := 0.0
var ship_tilt := Vector3.ZERO
var ship_down := 0.0
var sharks: Array[MeshInstance3D] = []
var drift: Array[Node3D] = [] ## Wreckage that floats
var loops: Dictionary[StringName, AudioStreamPlayer3D] = {}
var loudness: Dictionary[StringName, float] = {}

var _stroke := 0.6
var _knocked := false
var _judged := false
var _missed := 0 # Pulls out of time, one after another.
var _sent := false # To port or starboard, and not yet on course.
var _smooth := Transform3D.IDENTITY
var _breath := 3.0
var _wake_gap := 0.0
var _lines_said: Dictionary[String, int] = {}
var _next_line := 0.0
var _hint := ""
var _ship_look: ShaderMaterial
var _dice := RandomNumberGenerator.new()
var _used: Dictionary[StringName, bool] = {}
var _waif_up := 0.0
var _waif_wanted := 0.0
var _compass := 0.0


func _init(sea: MobyChaseWorld) -> void:
	name = "Hunt"
	world = sea
	whale = world.whale
	_dice.seed = 54
	add_child(rig)
	add_child(mount)
	voice = Voice.add_to(mount, Vector3(-0.3, 0.1, 1.2), 2.0)
	voice.earshot = 1.0e6 # The player's body stays aboard, far away.
	voice.unit_size = 8.0
	_ship_look = MobyChaseWorld.wood(0.0, 0.0)
	ship = MobyChaseWorld.piece("Pequod", self, _ship_look)
	ship.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag_look = MobyChaseWorld.wood(0.0, 0.0)
	flag_look.set_shader_parameter(&"tint", Color(0.95, 0.72, 0.70))
	flag = MobyChaseWorld.piece("Flag", ship, flag_look, Vector3(0, 30.6, 1.5))
	flag.scale = Vector3(5, 2.6, 5)
	hawk = MultiMeshInstance3D.new()
	hawk.multimesh = MultiMesh.new()
	hawk.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	hawk.multimesh.use_custom_data = true
	hawk.multimesh.mesh = MobyChaseWorld.shape("Hawk")
	hawk.multimesh.instance_count = 1
	hawk.material_override = MobyChaseWorld.wood(0.0, 0.0)
	(hawk.material_override as ShaderMaterial).set_shader_parameter(&"beats", true)
	hawk.visible = false
	add_child(hawk)
	for i: int in 7:
		var shark := MobyChaseWorld.piece("Shark", self, MobyChaseWorld.wood(0.6, 0.0))
		shark.visible = false
		sharks.append(shark)
	iron = MobyChaseWorld.piece("Harpoon", self, rig.look)
	iron.visible = false
	for id: String in ["sea", "gale", "wind", "line", "rush", "vortex"]:
		var speaker := AudioStreamPlayer3D.new()
		Sounds.set_up()
		speaker.stream = Sounds.stream("loop_moby_chase_" + id)
		speaker.bus = Sounds.ROOM_BUS
		speaker.unit_size = 10.0
		speaker.volume_linear = 0.0
		mount.add_child(speaker)
		loops[StringName(id)] = speaker
		loudness[StringName(id)] = 0.0
	days = [null, MobyChaseDayOne.new(self), MobyChaseDayTwo.new(self), MobyChaseDayThree.new(self)]


# The days

func start(which: int) -> void:
	day = clampi(which, 1, 3)
	_reset()
	days[day].begin()
	_settle()


func go(next: StringName) -> void:
	beat = next
	t = 0.0
	pulls = 0
	pressed = false
	if days[day].has_method("enter_" + next):
		days[day].call("enter_" + next)


## Goes to a moment of a day by letting the pilot play up to it at once, and then
## `after` seconds more. For tests and pictures.
func jump(which: int, to: StringName, after := 0.0) -> bool:
	muted = true
	var was := pilot
	pilot = true
	start(which)
	var spent := 0.0
	while beat != to and spent < 400.0 and day == which:
		tick(1.0 / 20.0)
		spent += 1.0 / 20.0
	var found := beat == to
	while t < after and beat == to:
		tick(1.0 / 30.0)
	pilot = was
	muted = false
	return found


## The names of a day's beats, in order.
func beats(which: int) -> Array[StringName]:
	return days[which].beats()


func pull() -> void:
	pulls += 1
	pressed = true
	if rowing:
		_judge_pull()


func tick(delta: float) -> void:
	delta = minf(delta, 0.1)
	t += delta
	if pilot:
		_fly_pilot()
	_row(delta)
	days[day].call("run_" + beat, delta)
	pressed = false
	_move_boat(delta)
	_move_him(delta)
	_move_iron(delta)
	_move_rest(delta)
	world.hull_speed = speed
	world.tick(delta)
	_place_eyes(delta)
	world.birds.eyes = mount.position
	_sound(delta)


func hint(text: String) -> void:
	_hint = text
	if not muted:
		hinted.emit(text)


func say(id: String, force := false) -> void:
	if muted or (voice.is_speaking() and not force):
		return
	voice.speak("moby_chase/" + id)


func sound(id: String, where: Vector3 = Vector3.INF, volume := 0.0, pitch := 1.0) -> void:
	if muted:
		return
	if where.is_finite():
		# Far things are still heard: near the player, toward where they are.
		var to := where - mount.position
		var far := to.length()
		var place := mount.position + to.normalized() * minf(far, 9.0)
		Sounds.play(self, "moby_chase_" + id, place, volume - clampf(far - 9.0, 0.0, 300.0) * 0.045, pitch)
	else:
		Sounds.play(mount, "moby_chase_" + id, Vector3.ZERO, volume, pitch)


## Says the next of some lines when the last has been quiet for `gap` seconds.
func patter(ids: Array, gap: float) -> void:
	if voice.is_speaking() or world.clock < _next_line or muted:
		return
	var key: String = ids[0]
	var n: int = _lines_said.get(key, 0)
	if n >= ids.size():
		return
	_lines_said[key] = n + 1
	say(ids[n])
	_next_line = world.clock + Voice.text_of("moby_chase/" + String(ids[n])).length() * 0.065 + gap


# The boat

func ahead() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func right() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))


## How far the boat's head is from pointing at a place, in radians. + is to starboard.
func off_course(place: Vector3) -> float:
	var to := place - at
	return wrapf(yaw - atan2(-to.x, -to.z), -PI, PI)


## Rows after a place: the player pulls and steers, and a steady hand helps when they don't.
func chase(place: Vector3, top_speed: float, delta: float, help := 0.35) -> void:
	var off := off_course(place)
	var steer := tiller
	if absf(tiller) < 0.1:
		steer = clampf(off * 1.6, -1.0, 1.0) * help
	turn = move_toward(turn, -steer * 0.34 * clampf(speed / 2.0, 0.35, 1.0), delta * 0.5)
	var wanted := lerpf(top_speed * 0.42, top_speed, zeal) * (1.0 - 0.35 * clampf(absf(off) - 0.3, 0.0, 1.0))
	speed = move_toward(speed, wanted, delta * 1.1)
	if absf(off) > 0.42 and t > 6.0 and fmod(t, 7.0) < delta:
		hint("D: starboard. He is to the right." if off > 0.0 else "A: port. He is to the left.")
		_sent = true
	elif _sent and absf(off) < 0.15:
		_sent = false
		hint("He is dead ahead. Pull!")


## Carries the boat to a place, softly.
func keep_by(place: Vector3, facing: float, rate: float, delta: float) -> void:
	var k := 1.0 - exp(-rate * delta)
	var before := at
	at.x = lerpf(at.x, place.x, k)
	at.z = lerpf(at.z, place.z, k)
	yaw = lerp_angle(yaw, facing, k)
	speed = 0.0
	turn = 0.0
	world.hull_speed = (at - before).length() / maxf(delta, 0.001)


func stroke_seconds() -> float:
	return days[day].stroke_seconds()


## The stroke's place now, 0 when the blades catch.
func stroke_phase() -> float:
	return _stroke


# The whale

func his_ahead() -> Vector3:
	return Vector3(-sin(him_yaw), 0, -cos(him_yaw))


func his_right() -> Vector3:
	return Vector3(cos(him_yaw), 0, -sin(him_yaw))


## Swims him on. `toward` is a heading he turns to, `keenly` how fast in radians a second.
func swim(delta: float, his_speed: float, toward: float, keenly := 0.2) -> void:
	him_speed = move_toward(him_speed, his_speed, delta * 2.0)
	var off := wrapf(toward - him_yaw, -PI, PI)
	var by := clampf(off, -keenly * delta, keenly * delta)
	him_yaw += by
	whale.bend = lerpf(whale.bend, clampf(-by / maxf(delta, 0.001) * 0.06, -0.02, 0.02), minf(delta * 2.0, 1.0))
	him += his_ahead() * him_speed * delta
	whale.beat_size = lerpf(whale.beat_size, 0.35 + him_speed * 0.08, minf(delta * 2.0, 1.0))
	whale.swim(delta, 0.12 + him_speed * 0.045)


## Brings him level at the surface, softly.
func level_him(delta: float, depth := RISE, rate := 1.2) -> void:
	var k := 1.0 - exp(-rate * delta)
	him.y = lerpf(him.y, depth, k)
	him_pitch = lerpf(him_pitch, 0.02 * sin(world.clock * 0.7), k)
	him_roll = lerp_angle(him_roll, 0.0, k)
	whale.arch = lerpf(whale.arch, 0.0, k)
	whale.jaw = lerpf(whale.jaw, 0.03, k)


func spout(strong := 1.0) -> void:
	var from := _him_point(MobyChaseWhale.BLOWHOLE)
	if him.y < -3.4 or from.y < -0.5:
		return
	var way := his_ahead() * 3.2 - his_right() * 2.2 + Vector3.UP * 5.6
	for i: int in 5:
		world.spray.throw(7, from + way * 0.05 * i, Vector3.ONE * (0.15 + 0.16 * i), (way * (0.7 + 0.16 * i) + his_ahead() * him_speed) * strong, 0.55, 1.1 + 0.35 * i, 2.6 + 0.35 * i, 0.55, 0, 0.42, 2.6)
	world.spray.throw(9, from, Vector3.ONE * 0.2, way * 1.05 * strong, 0.8, 0.8, 1.3, 0.6, 2, 0.9, 1.6)
	sound("spout", from, 2.0, _dice.randf_range(0.92, 1.06))


## Throws up water where something huge falls or rises.
func burst(where: Vector3, big: float) -> void:
	var up := Vector3(where.x, world.height(where.x, where.z), where.z)
	world.spray.throw(int(26 * big), up + Vector3.UP * 0.6 * big, Vector3(2.6, 0.5, 2.6) * big, Vector3.UP * 6.2 * sqrt(big), 2.4 * big, 2.6 * big, 2.6, 0.9, 0, 0.8, 1.9)
	world.spray.throw(int(20 * big), up, Vector3(2.2, 0.3, 2.2) * big, Vector3.UP * 7.6 * sqrt(big), 3.1 * big, 1.8 * big, 2.2, 0.9, 2, 1.0, 1.7)
	world.foam(up, 4.5 * big, 1.3, 16.0)
	world.foam(up, 7.5 * big, 0.75, 12.0)


# Things in the boat, to use while she drifts

## Lets the player look about and use what the boat carries. Returns what was used.
func idle_hands(delta: float) -> StringName:
	_waif_up = move_toward(_waif_up, _waif_wanted, delta * 1.2)
	rig.raise_waif(_waif_up)
	var best := &""
	var nearest := 0.13
	var eye := mount.position
	for id: StringName in MobyChaseRig.THINGS:
		var to := (rig.transform * MobyChaseRig.THINGS[id] - eye).normalized()
		var off := to.angle_to(-gaze.z)
		if off < nearest:
			nearest = off
			best = id
	if best != &"" and best != _looked:
		hint({&"compass": "Space: look at the compass.", &"water": "Space: drink from the water keg.", &"keg": "Space: open the lantern keg.",
				&"waif": "Space: raise the waif." if _waif_wanted == 0.0 else "Space: lay the waif down."}[best])
	_looked = best
	if pressed and best != &"":
		use_thing(best)
		return best
	return &""

var _looked := &""


func use_thing(id: StringName) -> void:
	var first := not _used.has(id)
	_used[id] = true
	match id:
		&"compass":
			sound("tap", Vector3.INF, -6.0)
			_caption("The needle doesn't point north. It follows something under the boat.")
			_compass = 1.0
		&"water":
			sound("drink", Vector3.INF, -2.0)
			_caption("The water is fresh and cool." if first else "The water tastes a little of the cask.")
		&"keg":
			sound("biscuit", Vector3.INF, -2.0)
			_caption("Biscuit, matches, candles and a lantern, all dry." if first else "You take a biscuit.")
			rig.light(true)
		&"waif":
			_waif_wanted = 1.0 - _waif_wanted
			sound("flag", Vector3.INF, -2.0)


func _caption(text: String) -> void:
	if not muted and is_inside_tree():
		Captions.say(self, text)


# The dart

## The player stands with an iron in hand. Holding raises it and letting go throws it.
func aim_iron(delta: float) -> void:
	if iron_flies:
		return
	iron.visible = true
	if held:
		raised = minf(raised + delta * 1.9, 1.0)
	elif raised > 0.25:
		_throw()
		return
	else:
		raised = move_toward(raised, 0.0, delta * 3.0)
	var back := smoothstep(0.0, 1.0, raised)
	var from := mount.position + gaze * Vector3(0.27, lerpf(-0.30, 0.02, back), lerpf(-0.42, 0.05, back))
	iron.transform = Transform3D(gaze * Basis.from_euler(Vector3(lerpf(0.10, 0.03, back), lerpf(0.10, 0.02, back), 0)), from)


## True if the flying iron has come within `reach` of his body this tick.
func iron_meets_him(reach: float) -> bool:
	var tip := iron.position - iron.basis.z * 1.3
	var local := whale.transform.affine_inverse() * tip
	var girth := lerpf(2.3, 0.7, clampf((local.z - 2.0) / 10.0, 0.0, 1.0))
	return local.z > -10.5 and local.z < 12.0 and Vector2(local.x, local.y * 0.9).length() < girth + reach


func take_iron() -> void:
	irons_left -= 1
	rig.irons[clampi(irons_left, 0, 1)].visible = false
	iron.visible = true
	iron_flies = false
	raised = 0.0
	rig.outboard.visible = false


func _throw() -> void:
	iron_flies = true
	raised = 0.0
	var way := -gaze.z
	if pilot:
		way = _aim_at(whale.point(Vector3(0.0, 0.8, 1.5)))
	iron_way = (way + Vector3.UP * 0.05).normalized() * 19.0 + ahead() * speed
	rig.outboard.visible = true
	sound("dart")


func _aim_at(target: Vector3) -> Vector3:
	var to := target - iron.position
	var seconds := to.length() / 19.0
	to += his_ahead() * him_speed * seconds + Vector3.UP * 4.9 * seconds * seconds
	return to.normalized()


func _move_iron(delta: float) -> void:
	if not iron_flies:
		return
	iron_way.y -= 9.8 * delta
	iron.position += iron_way * delta
	iron.basis = Basis.looking_at(iron_way.normalized())
	if iron.position.y < world.height(iron.position.x, iron.position.z) - 0.4:
		iron_flies = false
		iron.visible = false
		sound("dip", iron.position, 2.0)
		world.foam(iron.position, 0.8, 0.9, 3.0)
		rig.outboard.visible = false
		days[day].missed()


# How it all moves

func _reset() -> void:
	for each: MobyChaseDay in days:
		if each != null:
			each.clean_up()
	world.clear()
	for piece: Node3D in drift:
		piece.queue_free()
	drift.clear()
	at = Vector3.ZERO
	yaw = 0.0
	speed = 0.0
	turn = 0.0
	heel = 0.0
	zeal = 0.0
	good_pulls = 0
	_missed = 0
	_sent = false
	forward = 0.0
	forward_wanted = 0.0
	sway = Vector3.ZERO
	jolt = 0.0
	lift = Transform3D.IDENTITY
	adrift = Vector3.INF
	rowing = false
	fast = false
	iron_flies = false
	iron.visible = false
	irons_left = 2
	rig.stow(0)
	rig.stow(1)
	rig.visible = true
	rig.hull.visible = true
	rig.broken.visible = false
	rig.water = 0.0
	rig.peaked = 0.0
	rig.laid = 0.0
	rig.light(false)
	rig.raise_waif(0.0)
	_waif_up = 0.0
	_waif_wanted = 0.0
	_compass = 0.0
	rig.needle.visible = true
	rig.waif.visible = true
	rig.piggin.visible = true
	rig.outboard.visible = false
	for rope: MobyChaseRope in rig.inboard:
		rope.visible = true
	for oar: Node3D in rig.oars:
		oar.visible = true
	rig.steering.visible = true
	him = Vector3(0, RISE, -200)
	him_yaw = 0.0
	him_pitch = 0.0
	him_roll = 0.0
	him_speed = 1.0
	him_wake = true
	him_breathes = true
	whale.visible = true
	whale.arch = 0.0
	whale.bend = 0.0
	whale.jaw = 0.03
	ship.mesh = MobyChaseWorld.shape("Pequod")
	ship.visible = true
	_ship_look.set_shader_parameter(&"glow", 0.0)
	flag.visible = true
	ship_tilt = Vector3.ZERO
	ship_down = 0.0
	hawk.visible = false
	for shark: MeshInstance3D in sharks:
		shark.visible = false
	world.birds.visible = true
	world.birds.perch = Vector3.INF
	_lines_said.clear()
	_next_line = 0.0
	_stroke = 0.6
	for id: StringName in loudness:
		loudness[id] = 0.0


func _settle() -> void:
	_smooth = world.afloat(at, yaw, MobyChaseRig.LENGTH, 0.9)
	_move_boat(0.0)
	_move_him(0.0)
	_place_eyes(1.0)
	world.birds.gather()


func _row(delta: float) -> void:
	rig.laid = move_toward(rig.laid, 1.0 if beat == &"beside" or beat == &"sounds" else 0.0, delta * 0.6)
	if not rowing:
		rig.stroke(_stroke, 1.0)
		rig.peaked = move_toward(rig.peaked, 1.0 if days[day].peaks() else 0.0, delta * 1.4)
		zeal = move_toward(zeal, 0.0, delta * 0.1)
		return
	rig.peaked = move_toward(rig.peaked, 0.0, delta * 1.4)
	var before := _stroke
	_stroke = fposmod(_stroke + delta / stroke_seconds(), 1.0)
	if _stroke < before: # The catch
		if held:
			zeal = move_toward(zeal, maxf(zeal, 0.6), 0.2)
		sound("stroke", Vector3.INF, -5.0 + zeal * 3.0, _dice.randf_range(0.94, 1.05))
		jolt = maxf(jolt, 0.25 + 0.35 * zeal)
		for i: int in 5:
			var blade := rig.transform * rig.blade(i)
			world.spray.throw(1, blade, Vector3.ONE * 0.1, Vector3.UP * 1.2, 0.5, 0.5, 0.6, 0.55, 2, 1.0)
		_judged = false
	if before < MobyChaseRig.PULL and _stroke >= MobyChaseRig.PULL:
		for i: int in 5:
			world.foam(rig.transform * rig.blade(i), 0.55, 0.7, 3.5)
	if _stroke > 0.35 and before <= 0.35 and not _judged and not held:
		zeal = move_toward(zeal, 0.0, 0.10)
	rig.stroke(_stroke, 0.55 + 0.45 * zeal)


func _judge_pull() -> void:
	var off := minf(_stroke, 1.0 - _stroke) * stroke_seconds()
	if _judged and _stroke < 0.5:
		return
	_judged = true
	if off < GOOD:
		good_pulls += 1
		_missed = 0
		zeal = minf(zeal + 0.24, 1.0)
		sound("heave", Vector3.INF, -8.0 + 4.0 * zeal, _dice.randf_range(0.95, 1.05))
	else:
		zeal = move_toward(zeal, 0.0, 0.06)
		sound("crab", Vector3.INF, -9.0)
		_missed += 1
		if _missed >= 3:
			_missed = 0
			hint("You pull too early. Press Space as the blades drop." if _stroke > 0.5 else "You pull too late. Press Space as the blades drop.")


func _move_boat(delta: float) -> void:
	yaw += turn * delta
	at += ahead() * speed * delta
	var floats := world.afloat(at, yaw, MobyChaseRig.LENGTH, 0.9)
	var k := 1.0 - exp(-7.0 * delta)
	_smooth.basis = _smooth.basis.slerp(floats.basis, k).orthonormalized()
	_smooth.origin = Vector3(floats.origin.x, lerpf(_smooth.origin.y, floats.origin.y, 1.0 - exp(-10.0 * delta)) - 0.0, floats.origin.z)
	jolt = move_toward(jolt, 0.0, delta * 1.6)
	var deeper := Vector3.DOWN * 0.16 * rig.water
	rig.transform = Transform3D(_smooth.basis * Basis(Vector3.BACK, heel) * Basis(Vector3.RIGHT, 0.012 * jolt), _smooth.origin + deeper) * lift
	rig.steer(clampf(tiller - turn * 1.5, -1.0, 1.0))
	var floating := lift.origin.length() < 0.6 and rig.visible and rig.hull.visible
	world.hull = Vector4(at.x, at.z, yaw, 1.0 if floating else -1.0)


func _him_point(local: Vector3) -> Vector3:
	return whale.point(local)


func _move_him(delta: float) -> void:
	var sea := world.height(him.x, him.z) * clampf(1.0 + (him.y - RISE) * 0.1, 0.0, 0.6)
	whale.transform = Transform3D(Basis.from_euler(Vector3(him_pitch, him_yaw, him_roll)), Vector3(him.x, him.y + sea, him.z))
	var far := Vector2(him.x - at.x, him.z - at.z).length()
	world.ghost = 1.0 if far < 70.0 and him.y < 1.0 else 0.0
	if him.y > -3.0 and him_wake and delta > 0.0:
		_wake_gap -= delta * maxf(him_speed, 0.7)
		if _wake_gap <= 0.0:
			_wake_gap = 1.7
			world.foam(_him_point(Vector3(_dice.randf_range(-0.6, 0.6), 0, 8.5)), 1.5 + him_speed * 0.12, 0.55 + him_speed * 0.05, 9.0)
			world.foam(_him_point(Vector3(1.9 * signf(_dice.randf() - 0.5), 0, 4.0)), 1.4, 0.62, 2.6)
	if him_breathes and delta > 0.0:
		_breath -= delta
		if _breath <= 0.0:
			_breath = 8.5 if him_speed < 3.0 else 5.5
			spout()


func _move_rest(delta: float) -> void:
	ship.transform = Transform3D(Basis.from_euler(Vector3(ship_tilt.x + 0.02 * sin(world.clock * 0.55), ship_yaw, ship_tilt.z + 0.035 * sin(world.clock * 0.42))), ship_at + Vector3.DOWN * ship_down)
	flag_look.set_shader_parameter(&"flutter", fposmod(world.clock * 9.0, TAU * 16.0) + 0.01)
	rig.waif_flag.set_shader_parameter(&"flutter", fposmod(world.clock * 7.0, TAU * 16.0) + 0.01)
	for i: int in drift.size():
		var piece := drift[i]
		var p := piece.position
		var spin: float = piece.get_meta(&"spin", 0.05)
		var facing: float = float(piece.get_meta(&"yaw", 0.0)) + spin * delta
		piece.set_meta(&"yaw", facing)
		if piece.get_meta(&"floats", true):
			var floats := world.afloat(p, facing, float(piece.get_meta(&"length", 2.0)), 0.3)
			floats.origin.y += float(piece.get_meta(&"stands", 0.0))
			piece.transform = Transform3D(floats.basis * (piece.get_meta(&"turned", Basis.IDENTITY) as Basis), floats.origin)
	if fast:
		rig.outboard.visible = true
		rig.outboard.lay(MobyChaseRig.CHOCKS, rig.transform.affine_inverse() * _him_point(fast_to), 0.1 if speed > 4.0 else 0.8)
	elif iron_flies:
		rig.outboard.lay(MobyChaseRig.CHOCKS, rig.transform.affine_inverse() * (iron.position + iron.basis.z), 0.5)
	var his_way := atan2(-(him.x - at.x), -(him.z - at.z)) - yaw
	rig.needle.rotation.y = lerp_angle(rig.needle.rotation.y, his_way + 0.08 * sin(world.clock * 2.2), minf(delta * 1.6, 1.0))


func _place_eyes(delta: float) -> void:
	forward = move_toward(forward, forward_wanted, delta * 0.75)
	if adrift.is_finite():
		var up := world.height(adrift.x, adrift.z)
		mount.position = mount.position.lerp(Vector3(adrift.x, up + adrift.y, adrift.z), 1.0 - exp(-6.0 * delta))
		mount.basis = mount.basis.slerp(Basis(Vector3.UP, adrift_yaw) * Basis(Vector3.BACK, 0.03 * sin(world.clock * 0.8)), 1.0 - exp(-3.0 * delta)).orthonormalized()
		return
	var step := smoothstep(0.0, 1.0, forward)
	var eye := MobyChaseRig.STERN_EYE.lerp(MobyChaseRig.BOW_EYE, step) + Vector3.UP * 0.10 * absf(sin(forward * PI * 4.0)) * (1.0 - absf(forward * 2.0 - 1.0))
	eye += sway + Vector3(0, -0.02 * jolt, -0.05 * jolt)
	mount.position = rig.transform * eye
	# Heads stay steadier than boats.
	var level := Basis(Vector3.UP, yaw)
	mount.basis = level.slerp(rig.transform.basis.orthonormalized(), days[day].tossing()).orthonormalized()


func _sound(delta: float) -> void:
	var rough: float = clampf((float(world.weather.waves[0]) - 0.3) / 0.9, 0.0, 1.0)
	loudness[&"sea"] = maxf(1.0 - rough, 0.25) * days[day].sea_loudness()
	loudness[&"gale"] = rough * days[day].sea_loudness()
	loudness[&"wind"] = clampf(float(world.weather.wind) / 9.0, 0.0, 1.0) * 0.8 * days[day].sea_loudness()
	loudness[&"rush"] = clampf((speed - 1.0) / 8.0, 0.0, 1.0)
	for id: StringName in loops:
		var loop := loops[id]
		var wanted := 0.0 if muted else loudness[id]
		loop.volume_linear = lerpf(loop.volume_linear, wanted, 1.0 - exp(-2.5 * delta))
		if loop.volume_linear > 0.003 and not loop.playing and loop.is_inside_tree():
			loop.play()
		elif loop.volume_linear <= 0.003 and loop.playing and wanted == 0.0:
			loop.stop()


## What the pilot does each tick, as a fair player would.
func _fly_pilot() -> void:
	held = false
	tiller = 0.0
	if rowing and _stroke > 0.96 and not pressed and zeal < 0.95:
		pull()
	if rowing:
		tiller = clampf(off_course(him) * 2.0, -1.0, 1.0)
	days[day].pilot(t)
