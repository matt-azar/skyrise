class_name MobyChaseDayTwo
extends MobyChaseDay
## "There she breaches!" Wind and a following sea. He comes at the boat head on, is
## darted at, takes the line in the old ropes he tows, and runs. The player wets the line,
## leans against his turns, bails, cuts the snarl away, and is thrown into the air.

const ROW := ["stubb_pull", "stubb_babes", "stubb_easy", "stubb_so_so", "stubb_gudgeons", "stubb_merrily", "stubb_cucumbers"]
const RIDE := 40.0 # Seconds that he tows them

var _from := Vector3.ZERO
var _passes := 0
var _wetted := 0
var _heat := 0.0
var _lean := 0.0
var _pull_way := 0.0
var _last_wet := 0.0
var _cut := false
var _landed := false
var _crest := 9.0
var _dodge := 0.0
var _met := false
var _heading := 0.0


func beats() -> Array[StringName]:
	return [&"breaches", &"row", &"head_on", &"stand", &"dart", &"line", &"ride", &"snarl", &"quiet", &"thrown", &"swim", &"night"]


func stroke_seconds() -> float:
	return 1.95


func peaks() -> bool:
	return h.beat not in [&"row", &"breaches"]


func tossing() -> float:
	return {&"thrown": 0.62, &"ride": 0.55}.get(h.beat, 0.42)


func sea_loudness() -> float:
	return 0.35 if h.beat == &"quiet" else 1.0


func begin() -> void:
	_passes = 0
	_wetted = 0
	_heat = 0.0
	_cut = false
	h.world.set_weather(&"mist")
	h.world.set_weather(&"second", 5.0)
	h.world.birds.visible = false
	h.ship_at = Vector3(90, 0, 260)
	h.ship_yaw = -0.3
	h.him_breathes = false
	h.him = Vector3(-16, -30, -62)
	h.him_yaw = -1.2
	h.go(&"breaches")


func enter_breaches() -> void:
	h.rowing = true
	_from = h.him


func run_breaches(delta: float) -> void:
	rows(h.him, 2.6, delta)
	var s := (h.t - 6.0) / 4.6
	if h.t > 5.0 and h.t - delta <= 5.0:
		h.hint("Dead ahead!")
	if s > 0.0 and s <= 1.0:
		leap(s, _from, 9.5, 2.5, 26.0)
		h.whale.swim(delta, 0.5)
		if s - delta / 4.6 <= 0.0:
			h.sound("breach_out", _from, 8.0)
		if s > 0.12 and s - delta / 4.6 <= 0.12:
			h.burst(h.him, 3.0)
			h.say("breaches", true)
		if s < 0.7: # Water streaming off him
			h.world.spray.throw(3, h.whale.point(Vector3(0, 0, randf_range(-6.0, 11.0))), Vector3(1.6, 1.6, 1.6), Vector3.UP * 1.0, 1.4, 2.6, 2.2, 0.8, 0, 0.9)
		if s > 0.86 and s - delta / 4.6 <= 0.86:
			h.burst(h.him, 3.6)
			h.burst(h.him + h.his_ahead() * 7.0, 2.6)
			h.sound("breach_fall", h.him, 10.0)
	elif s > 1.0:
		h.him.y = lerpf(h.him.y, -20.0, delta)
	if h.t > 13.5:
		h.go(&"row")


func enter_row() -> void:
	h.him = h.at + h.ahead() * 105.0 + h.right() * 10.0
	h.him.y = -5.0
	h.him_yaw = h.yaw - 0.2
	_heading = h.him_yaw
	h.him_pitch = 0.0
	h.him_roll = 0.0
	h.whale.jaw = 0.03
	h.him_breathes = true
	h.hint("Space as the blades drop: pull, and keep his spout ahead.")


func run_row(delta: float) -> void:
	h.swim(delta, 2.0, _heading + 0.35 * sin(h.t * 0.12), 0.09)
	h.level_him(delta)
	rows(h.him, 6.0, delta)
	h.patter(ROW, 1.4)
	if (h.him.distance_to(h.at) < 58.0 and h.t > 14.0) or h.t > 40.0:
		h.go(&"head_on")


func enter_head_on() -> void:
	h.hint("He has turned. A or D: out of his way!")
	h.sound("rush_down", h.him, 2.0)
	_dodge = 0.0
	_met = false


func run_head_on(delta: float) -> void:
	# "Rushing among the boats with open jaws, and a lashing tail"
	h.rowing = h.t < 4.0
	var to := h.at - h.him
	if h.t < 7.0 and to.length() > 15.0:
		var meet := atan2(-to.x, -to.z)
		h.swim(delta, lerpf(3.0, 10.5, smoothstep(2.0, 4.0, h.t)), meet, 1.1)
	else:
		h.swim(delta, 9.5, h.him_yaw, 0.2)
	h.level_him(delta, -0.75)
	h.whale.jaw = 0.5 * smoothstep(3.0, 4.5, h.t)
	if absf(h.tiller) > 0.2:
		_dodge = clampf(_dodge + h.tiller * delta * 1.4, -1.0, 1.0)
	elif absf(_dodge) < 0.3 and h.t > 3.0:
		_dodge = move_toward(_dodge, 1.0 if _dodge >= 0.0 else -1.0, delta * 0.7)
	h.speed = move_toward(h.speed, 3.6, delta * 2.0)
	# She faces him first, then slides out of his way.
	var faces := 1.0 - smoothstep(3.0, 4.2, h.t)
	h.turn = lerpf(h.turn, -clampf(h.off_course(h.him) * 1.2, -0.7, 0.7) * faces - _dodge * 0.20 * (1.0 - faces), 1.0 - exp(-4.0 * delta))
	h.at += h.right() * _dodge * delta * 1.5 * (1.0 - faces)
	# The water he pushes before him carries the boat aside: "but by a plank's breadth".
	var gap := to.dot(h.his_right())
	if to.length() < 17.0 and absf(gap) < 5.2:
		var side := signf(gap) if absf(gap) > 0.4 else signf(_dodge)
		h.at += h.his_right() * side * (5.2 - absf(gap)) * minf(delta * 3.2, 1.0)
		h.heel = lerpf(h.heel, -side * 0.10, delta * 3.0)
		if h.jolt < 0.2:
			h.jolt = 0.9
			h.sound("splash", h.at, 2.0)
			h.world.spray.throw(16, h.at - h.his_right() * side * 1.4, Vector3(1.0, 0.3, 2.5), Vector3.UP * 3.0, 1.2, 1.2, 1.5, 0.8, 2)
	h.world.foam(h.whale.point(Vector3(0, 0, -9.0)), 2.6, 0.8, 5.0)
	_met = _met or to.length() < 18.0
	var passed := (h.him - h.at).dot(h.his_ahead()) > 16.0
	if (_met and passed) or h.t > 13.0:
		h.go(&"stand")


func enter_stand() -> void:
	h.rowing = false
	h.heel = 0.0
	h.turn = 0.0
	h.whale.jaw = 0.04
	h.forward_wanted = 1.0
	h.take_iron()
	h.say("stubb_stand_up", true)
	h.hint("Stand up in the bow.")


func run_stand(delta: float) -> void:
	h.speed = move_toward(h.speed, 1.2, delta)
	h.swim(delta, 6.0, h.him_yaw + 0.6, 0.6)
	h.level_him(delta, -1.0)
	if h.forward > 0.96 and h.t > 2.4:
		h.go(&"dart")


func enter_dart() -> void:
	_passes += 1
	# He crosses slantwise before her bow, a long dart away, and nearer each time.
	var side := 1.0 if _passes % 2 == 1 else -1.0
	h.him = h.at + h.ahead() * (27.5 - 1.8 * _passes) + h.right() * 16.0 * side
	h.him.y = -1.2
	var way := h.right() * -0.76 * side - h.ahead() * 0.65
	h.him_yaw = atan2(-way.x, -way.z)
	h.him_speed = 4.2
	h.hint("He comes from the %s. Hold Space to raise the iron, let go to dart it." % ("right" if side > 0.0 else "left"))


func run_dart(delta: float) -> void:
	h.speed = move_toward(h.speed, 0.6, delta)
	h.swim(delta, 4.2, h.him_yaw)
	h.level_him(delta, -0.95)
	h.aim_iron(delta)
	if h.iron_flies and h.iron_meets_him(0.55 + 0.25 * _passes):
		_he_takes_it()
		return
	var beyond := (h.him - h.at).dot(h.his_ahead()) > 26.0
	if beyond and not h.iron_flies:
		if _passes >= 3:
			_he_takes_it()
		else:
			_again()


func missed() -> void:
	if h.beat == &"dart":
		if h.irons_left > 0:
			h.take_iron()
			h.say("stubb_second")
		else:
			h.irons_left = 1
			h.take_iron()


func _again() -> void:
	h.say("stubb_second")
	h.go(&"dart")


func _he_takes_it() -> void:
	# The iron goes no deeper than the tangle of old lines he already tows.
	h.iron_flies = false
	h.iron.visible = false
	h.fast = true
	h.sound("thud", h.him, 4.0)
	h.world.spray.throw(12, h.whale.point(h.fast_to), Vector3(1, 1, 1), Vector3.UP * 3.0, 1.2, 0.9, 1.2, 0.8, 2)
	h.go(&"line")


func enter_line() -> void:
	h.forward_wanted = 0.0
	h.jolt = 1.0
	h.hint("He is fast to us! The line runs hot.   Space: wet it.")
	h.say("stubb_stern_all", true)
	h.sound("line_out")
	_wetted = 0
	_heat = 0.5
	_last_wet = -1.0


func run_line(delta: float) -> void:
	_run_away(delta, 9.0)
	h.speed = move_toward(h.speed, 6.0, delta * 1.1)
	_heat = minf(_heat + delta * 0.11, 1.0)
	_line_runs(delta, 11.0)
	if h.forward < 0.1 and h.t > 2.6 and h.t - delta <= 2.6:
		h.say("stubb_wet_line", true)
	if h.pressed and h.t - _last_wet > 0.5:
		_wet()
	if _wetted >= 4 or h.t > 17.0:
		h.go(&"ride")


func _wet() -> void:
	_last_wet = h.t
	_wetted += 1
	_heat = maxf(_heat - 0.34, 0.0)
	h.sound("hiss", Vector3.INF, -1.0)
	var post := h.rig.transform * MobyChaseRig.LOGGERHEAD
	h.world.spray.throw(8, post, Vector3.ONE * 0.08, Vector3.UP * 1.3, 0.35, 0.4, 1.4, 0.7, 0, -0.05, 2.6)
	h.world.spray.throw(8, post + Vector3.UP * 0.1, Vector3.ONE * 0.12, Vector3.UP * 0.8, 0.7, 0.25, 0.6, 0.8, 2)


func _line_runs(delta: float, how_fast: float) -> void:
	h.rig.run_line(delta, how_fast, 1.0)
	h.loudness[&"line"] = clampf(how_fast / 10.0, 0.0, 1.0)
	if _heat > 0.15 and fmod(h.world.clock, 0.09) < delta:
		# "A hempen blue smoke"
		h.world.spray.throw(1, h.rig.transform * MobyChaseRig.LOGGERHEAD, Vector3.ONE * 0.05, Vector3(0, 0.9, 0), 0.15, 0.22, 1.6, 0.55 * _heat, 0, -0.12, 3.4)


## He runs before her, turning now and then.
func _run_away(delta: float, how_fast: float) -> void:
	var before := h.at + h.ahead() * 30.0
	var gap := (h.him - h.at).length()
	h.him.y = lerpf(h.him.y, -0.55, delta)
	h.swim(delta, how_fast + clampf(30.0 - gap, -4.0, 8.0), h.him_yaw + _pull_way, 0.8)
	h.level_him(delta, -0.7)
	if h.beat == &"line" and gap > 60.0:
		h.him = h.him.lerp(before, delta * 0.4)
	var off := h.off_course(h.him)
	h.turn = lerpf(h.turn, -clampf(off, -1.0, 1.0) * 1.1, 1.0 - exp(-2.2 * delta))
	if fmod(h.world.clock, 0.16) < delta:
		h.world.foam(h.whale.point(Vector3(0, 0, 11)), 2.4, 0.9, 7.0)


func enter_ride() -> void:
	_heat = 0.0
	_crest = 8.0
	_lean = 0.0
	h.hint("A Nantucket sleigh ride.   A and D: lean against his turns.")


func run_ride(delta: float) -> void:
	# "Whole Atlantics and Pacifics seemed passed as they shot on their way"
	var s := h.t
	var ends := smoothstep(RIDE - 6.0, RIDE, s)
	_pull_way = 0.85 * sin(s * 0.42) * smoothstep(1.0, 4.0, s) * (1.0 + 0.5 * sin(s * 0.17)) * (1.0 - ends)
	_run_away(delta, 11.5 - 6.0 * ends)
	h.speed = move_toward(h.speed, 11.5 - 6.5 * ends, delta * 2.5)
	_line_runs(delta, 3.0)
	_lean = lerpf(_lean, h.tiller, 1.0 - exp(-4.0 * delta))
	# She is dragged over toward the side he turns to, and leaning the other way rights her.
	var thrown := clampf(-h.turn * 0.85, -0.5, 0.5)
	var heel := thrown - _lean * 0.26
	h.heel = lerpf(h.heel, -heel * 0.8, 1.0 - exp(-3.0 * delta))
	h.sway = Vector3(_lean * 0.34, -0.10 * absf(_lean) - 0.12, 0)
	if absf(heel) > 0.24:
		h.rig.water += delta * 0.10
		if fmod(s, 0.12) < delta:
			var low := h.rig.transform * Vector3(signf(heel) * 0.95, 0.35, -0.6)
			h.world.spray.throw(4, low, Vector3(0.1, 0.1, 1.6), Vector3.UP * 1.8 - h.right() * signf(heel) * 1.4, 0.7, 0.7, 0.8, 0.8, 2)
	# "A continual cascade played at the bows"
	if fmod(s, 0.05) < delta:
		for side: float in [-1.0, 1.0]:
			h.world.spray.throw(2, h.rig.transform * Vector3(0.45 * side, 0.15, -2.7), Vector3(0.1, 0.1, 0.4), h.right() * side * 2.8 + Vector3.UP * 2.6 + h.ahead() * h.speed * 0.72, 0.7, 0.8, 0.9, 0.8, 2, 0.9)
	_crest -= delta
	if _crest < 1.3 and _crest + delta >= 1.3:
		h.hint("A wave is coming. Hold Space: hold on.")
	if _crest < 0.0:
		_crest = 9.5
		h.sound("splash", h.at + h.ahead() * 3.0, 6.0)
		h.world.spray.throw(34, h.rig.transform * Vector3(0, 0.5, -3.2), Vector3(1.6, 0.3, 0.6), Vector3.UP * 4.6 + h.ahead() * h.speed * 0.45, 1.4, 1.5, 1.3, 0.9, 2)
		h.world.spray.throw(10, h.rig.transform * Vector3(0, 0.8, -3.0), Vector3(1.2, 0.3, 0.6), Vector3.UP * 3.0 + h.ahead() * h.speed * 0.5, 1.0, 1.7, 1.0, 0.75, 0)
		if h.held:
			h.jolt = 0.7
		else:
			h.jolt = 2.6
			h.rig.water += 0.22
			h.sound("wood_creak", Vector3.INF, 0.0)
	var over := maxf(-_crest + 1.0, 0.0) if _crest < 1.0 else maxf(0.0, _crest - 8.7) / 0.8
	h.lift = Transform3D(Basis(Vector3.RIGHT, 0.17 * sin(clampf(over, 0.0, 1.0) * PI)), Vector3(0, 0.42 * sin(clampf(over, 0.0, 1.0) * PI), 0))
	if h.rig.water > 0.22:
		if h.pressed:
			h.rig.water -= 0.13
			h.sound("bail", Vector3.INF, -3.0)
			h.world.spray.throw(9, h.rig.transform * Vector3(-1.0, 0.7, 1.6), Vector3.ONE * 0.15, -h.right() * 3.0 + Vector3.UP * 2.0 + h.ahead() * h.speed * 0.5, 0.5, 0.6, 0.9, 0.9, 2)
		if fmod(s, 8.0) < delta:
			h.hint("She is filling.   Space: bail.")
	h.patter(["stubb_haul_in", "stubb_shark"], 12.0)
	if s > RIDE:
		h.go(&"snarl")


func enter_snarl() -> void:
	h.sway = Vector3.ZERO
	h.lift = Transform3D.IDENTITY
	_cut = false
	h.sound("snarl")
	h.forward_wanted = 0.72
	for iron: MeshInstance3D in h.rig.irons:
		iron.visible = false
	h.hint("Loose irons are coming up the line.   Space: cut it!")


func run_snarl(delta: float) -> void:
	# "Corkscrewed in the mazes of the line, loose harpoons and lances ... came flashing and
	# dripping up to the chocks in the bows"
	_pull_way = 0.0
	_run_away(delta, 6.0)
	h.speed = move_toward(h.speed, 4.5, delta * 2.0)
	h.heel = lerpf(h.heel, 0.0, delta * 2.0)
	_line_runs(delta, 5.0)
	var up := smoothstep(0.4, 4.2, h.t)
	for i: int in 2:
		var loose := h.rig.irons[i]
		loose.visible = true
		var a := h.t * (2.6 + i) + i * 2.4
		loose.transform = Transform3D(Basis.from_euler(Vector3(0.7 * sin(a), a * 0.7, a)), MobyChaseRig.CHOCKS + Vector3(0.35 * cos(a), 0.10 + 0.25 * sin(a * 1.3), lerpf(-9.0, -0.75, up)))
	if fmod(h.t, 0.1) < delta:
		h.world.spray.throw(3, h.rig.transform * (MobyChaseRig.CHOCKS + Vector3(0, 0, lerpf(-9.0, -0.8, up))), Vector3.ONE * 0.4, Vector3.UP * 1.5, 1.0, 0.4, 0.7, 0.8, 2)
	if h.t > 4.4 and fmod(h.t, 1.1) < delta:
		h.jolt = 1.0
		h.sound("clink", Vector3.INF, 2.0)
	if (h.pressed and h.t > 1.2) or h.t > 11.0:
		h.fast = false
		h.sound("cut")
		h.rig.outboard.visible = false
		h.world.spray.throw(14, h.rig.transform * MobyChaseRig.CHOCKS, Vector3.ONE * 0.4, h.ahead() * 6.0 + Vector3.UP * 2.0, 1.4, 0.6, 0.9, 0.9, 2)
		h.go(&"quiet")


func enter_quiet() -> void:
	for iron: MeshInstance3D in h.rig.irons:
		iron.visible = false
	h.loudness[&"line"] = 0.0
	h.rig.run_line(0.0, 0.0, 0.0)
	h.hint("")
	h.say("ishmael_quiet")
	h.forward_wanted = 0.15
	h.him_breathes = false
	h.world.set_weather(&"second", 1.0)


func run_quiet(delta: float) -> void:
	h.speed = move_toward(h.speed, 0.4, delta * 1.4)
	h.turn = lerpf(h.turn, 0.0, delta * 2.0)
	h.heel = lerpf(h.heel, 0.0, delta * 2.0)
	var s := h.t
	if s < 3.4: # He goes under
		h.swim(delta, 5.0, h.him_yaw)
		h.him.y -= delta * 5.0
		h.him_pitch = lerpf(h.him_pitch, -0.8, delta)
	else:
		if s - delta < 3.4:
			h.sound("clicks_deep")
		# "Arrow-like, shooting perpendicularly from the sea"
		var rise := clampf((s - 3.4) / 4.6, 0.0, 1.0)
		h.him = Vector3(h.at.x, lerpf(-60.0, -11.4, pow(rise, 1.7)), h.at.z) + h.ahead() * 1.6 + h.right() * lerpf(6.0, 1.0, rise)
		h.him_yaw = h.yaw
		h.him_pitch = 1.5
		h.him_roll = PI
		h.whale.jaw = 0.02
		h.world.swells[0] = Vector4(h.at.x, h.at.z, 6.5, 1.3 * smoothstep(0.72, 1.0, rise))
	if s > 6.2 and s - delta <= 6.2:
		h.hint("Hold on!")
	if s > 8.0:
		h.go(&"thrown")


func enter_thrown() -> void:
	_from = h.at
	_landed = false
	h.sound("wood_break", Vector3.INF, 4.0)
	h.sound("breach_out", Vector3.INF, 4.0)
	h.burst(h.at, 1.3)
	h.rowing = false


func run_thrown(delta: float) -> void:
	# "Sent it, turning over and over, into the air; till it fell again—gunwale downwards"
	var s := h.t / 3.3
	h.world.swells[0].w = 1.3 * (1.0 - smoothstep(0.0, 0.7, s))
	h.speed = 0.0
	var up := 4.0 * s * (1.0 - s) * 7.6 + 0.3
	h.lift = Transform3D(Basis.from_euler(Vector3(0.5 * sin(s * PI), 0.35 * s, -PI * smoothstep(0.1, 1.0, s))), Vector3(-3.5 * s, up, 1.0 * s))
	h.him = _from + h.ahead() * 1.6 + h.right() * 1.0
	h.him.y = lerpf(-11.4, -13.0, s) + 4.0 * s * (1.0 - s) * 11.0
	h.him_pitch = 1.5 - 0.5 * s
	if fmod(h.t, 0.08) < delta:
		h.world.spray.throw(3, h.him, Vector3(2, 3, 2), Vector3.UP * 3.0, 1.6, 1.3, 1.4, 0.7, 2)
	if s >= 0.93:
		h.go(&"swim")


func enter_swim() -> void:
	# Over she goes, and the player comes up beside her.
	h.burst(h.at - h.right() * 3.5, 1.3)
	h.sound("plunge")
	h.lift = Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 0.34, 0))
	h.at = _from - h.right() * 3.5
	h.rig.water = 0.0
	for oar: Node3D in h.rig.oars:
		oar.visible = false
	h.rig.steering.visible = false
	h.rig.outboard.visible = false
	for rope: MobyChaseRope in h.rig.inboard:
		rope.visible = false
	h.rig.piggin.visible = false
	h.rig.needle.visible = false
	h.rig.waif.visible = false
	h.adrift = h.at + h.ahead() * 0.6 - h.right() * 3.4 + Vector3.UP * 0.62
	h.adrift_yaw = h.yaw - 0.5
	h.mount.position = h.adrift + Vector3.UP * 1.6
	_strew(h.at, 9, 6.0)
	h.him = h.at + h.ahead() * 21.0 + h.right() * 5.0
	h.him.y = -3.0
	h.him_yaw = h.yaw + 1.9
	h.him_pitch = 0.0
	h.him_roll = 0.0
	h.whale.jaw = 0.03


func _strew(around: Vector3, count: int, wide: float) -> void:
	for i: int in count:
		var id: String = ["Oar", "PlankA", "Oar", "PlankB", "Piggin", "PlankA", "Oar", "PlankB", "PlankA"][i % 9]
		var piece := MobyChaseWorld.piece(id, h, h.rig.look)
		var a := i * 2.4
		piece.position = around + Vector3(cos(a), 0, sin(a)) * wide * (0.45 + 0.08 * i)
		piece.set_meta(&"yaw", a * 1.7)
		piece.set_meta(&"spin", 0.05 * (1 if i % 2 else -1))
		piece.set_meta(&"length", 1.2 if id == "PlankB" or id == "Piggin" else 2.6)
		if id == "Piggin":
			piece.set_meta(&"stands", -0.08)
		h.drift.append(piece)


func run_swim(delta: float) -> void:
	# "He now lay for a moment slowly feeling with his flukes from side to side"
	var s := h.t
	h.speed = 0.0
	h.turn = 0.02
	if s < 8.0:
		h.level_him(delta, -1.1, 0.8)
		h.whale.beat_size = 0.8
		h.whale.swim(delta, 0.16)
		h.whale.bend = 0.022 * sin(s * 0.8)
	else:
		if s - delta < 8.0:
			h.sound("slap", h.whale.point(Vector3(0, 0, 11)), 4.0)
			h.burst(h.whale.point(Vector3(0, 0, 12)), 0.9)
			h.him_breathes = true
		h.swim(delta, 4.0, h.yaw + 0.25, 0.35)
		h.level_him(delta, -1.2)
	if s > 4.0 and s - delta <= 4.0:
		h.say("stubb_ladle")
	if s > 11.0 and s - delta <= 11.0:
		h.say("ishmael_second")
	if s > 15.0 and s - delta <= 15.0:
		h.world.set_weather(&"mist", 6.0)
	if s > 21.0:
		h.go(&"night")


func pilot(t: float) -> void:
	match h.beat:
		&"head_on":
			h.tiller = 1.0
		&"dart":
			var off := (h.him - h.at).dot(h.his_ahead())
			h.held = off < -2.5 and off > -13.0
			if off >= -2.5 and h.raised < 0.3 and not h.iron_flies:
				h.held = off < 4.0
		&"line":
			h.pressed = fmod(t, 0.9) < 0.05 and t > 2.0
		&"ride":
			h.tiller = clampf(-h.turn * 3.0, -1.0, 1.0)
			h.held = _crest < 1.0
			h.pressed = h.rig.water > 0.3 and fmod(t, 0.5) < 0.05
		&"snarl":
			h.pressed = t > 5.0
