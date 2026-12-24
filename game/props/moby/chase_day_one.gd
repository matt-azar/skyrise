class_name MobyChaseDayOne
extends MobyChaseDay
## "A gentle joyousness—a mighty mildness of repose in swiftness, invested the gliding
## whale." Blue and calm. The player comes up beside him, he sounds, and he rises
## with his mouth open under the boat. No iron is darted, as in the book.

const ROW := ["starbuck_pull", "starbuck_strong", "starbuck_seethe", "starbuck_spring", "starbuck_give_way", "starbuck_duty"]

var _touched := false
var _side := -1.0
var _whirled := 0.0
var _gone := Vector3.ZERO


func beats() -> Array[StringName]:
	return [&"row", &"hush", &"beside", &"sounds", &"wait", &"rises", &"jaw", &"looks", &"night"]


func stroke_seconds() -> float:
	return 2.35


func peaks() -> bool:
	return h.beat in [&"hush", &"beside", &"sounds", &"wait"]


func tossing() -> float:
	return 0.8 if h.beat == &"jaw" else 0.4


func begin() -> void:
	_touched = false
	_whirled = 0.0
	h.world.set_weather(&"mist")
	h.world.set_weather(&"first", 9.0)
	h.him = Vector3(14, MobyChaseHunt.RISE, -175)
	h.him_yaw = -0.1
	h.ship_at = Vector3(-70, 0, 330)
	h.ship_yaw = 0.35
	h.world.birds.mind = MobyChaseFlock.Mind.WHEEL
	h.world.birds.middle = h.him
	h.go(&"row")


func enter_row() -> void:
	h.hint("Space as the blades drop: pull.   A and D: steer for his spout.")


func run_row(delta: float) -> void:
	var gap := h.him.distance_to(h.at)
	h.swim(delta, 0.9, -0.1 + 0.32 * sin(h.t * 0.06), 0.05)
	h.level_him(delta)
	_birds_with_him()
	rows(h.him - h.his_right() * 8.0, 4.4, delta)
	if h.t > 2.5:
		h.patter(ROW, 3.2)
	if gap < 40.0 or h.t > 100.0:
		h.go(&"hush")


func enter_hush() -> void:
	h.rowing = false
	h.say("starbuck_look_out", true)
	h.hint("Ship oars. Hush.   Space, slowly: paddle.")


func run_hush(delta: float) -> void:
	h.swim(delta, 1.3, h.him_yaw)
	h.level_him(delta)
	_birds_with_him()
	if h.pressed:
		h.sound("paddle", Vector3.INF, -8.0)
		h.speed = minf(h.speed + 0.8, 3.0)
	h.speed = move_toward(h.speed, 1.9, delta * 0.35)
	var place := h.him + h.his_right() * 7.5 * _side + h.his_ahead() * 1.0
	h.turn = move_toward(h.turn, clampf(-h.off_course(place + h.his_ahead() * 8.0), -0.3, 0.3), delta * 0.3)
	if h.at.distance_to(place) < 13.0 or h.t > 26.0:
		h.go(&"beside")


func enter_beside() -> void:
	h.hint("Look at him.")


func run_beside(delta: float) -> void:
	h.swim(delta, 1.5, h.him_yaw)
	_birds_with_him()
	# "Softly feathering the sea": first by his hump, then forward to his eye.
	var along := lerpf(-2.0, 5.2, smoothstep(6.0, 20.0, h.t))
	var near := lerpf(6.4, 3.9, smoothstep(4.0, 16.0, h.t))
	h.keep_by(h.him + h.his_right() * near * _side + h.his_ahead() * along, h.him_yaw, lerpf(0.35, 1.2, smoothstep(0.0, 8.0, h.t)), delta)
	h.world.birds.perch = h.whale.point(MobyChaseWhale.POLE) if h.t > 3.0 else Vector3.INF
	if h.t > 15.0 and h.t - delta <= 15.0:
		h.hint("Space: put out a hand.")
	if not _touched and h.t > 13.0 and (h.pressed or h.t > 27.0):
		_touched = true
		h.t = maxf(h.t, 20.0)
		h.sound("touch")
		h.hint("")
	var rolls := 0.0
	if _touched:
		var s := h.t - 20.0
		rolls = smoothstep(0.8, 4.5, s) * (1.0 - smoothstep(11.0, 14.0, s))
		h.sway = Vector3(0.42, -0.42, 0.0) * smoothstep(0.0, 1.2, s) * (1.0 - smoothstep(2.0, 4.0, s))
		h.him_breathes = false
		if s > 5.0 and s - delta <= 5.0:
			h.sound("clicks", h.whale.point(Vector3.ZERO), -2.0)
		if s > 15.0:
			h.sway = Vector3.ZERO
			h.go(&"sounds")
			return
	h.him_roll = 1.22 * _side * rolls
	h.him.y = lerpf(MobyChaseHunt.RISE, -0.45, rolls)
	h.him_pitch = 0.02 * sin(h.world.clock * 0.7)


func enter_sounds() -> void:
	_gone = h.him
	h.world.birds.perch = Vector3.INF
	h.world.birds.mind = MobyChaseFlock.Mind.HOVER
	h.him_breathes = false
	h.spout(1.1)


func run_sounds(delta: float) -> void:
	# "For an instant his whole marbleized body formed a high arch"
	var s := h.t
	h.speed = move_toward(h.speed, 0.5, delta)
	h.turn = 0.0
	h.whale.arch = 0.058 * smoothstep(0.3, 3.2, s) * (1.0 - smoothstep(4.4, 7.5, s))
	h.him_pitch = -1.38 * smoothstep(1.6, 6.0, s)
	h.him.y = MobyChaseHunt.RISE + 0.7 * smoothstep(0.0, 2.0, s) - 6.5 * smoothstep(2.4, 6.6, s) - 26.0 * pow(maxf(s - 6.6, 0.0) / 5.0, 1.5)
	h.him += h.his_ahead() * 2.6 * delta * (1.0 - smoothstep(4.0, 7.0, s))
	h.whale.beat_size = 0.9
	h.whale.swim(delta, 0.22)
	if s > 5.0 and s - delta <= 5.0:
		h.sound("rush_down", h.him, 0.0)
	if s > 7.6 and s - delta <= 7.6:
		h.say("starbuck_flukes")
		_gone = h.whale.point(Vector3(0, 0, 11))
		h.world.foam(_gone, 5.0, 1.2, 14.0)
		h.world.foam(_gone, 8.5, 0.6, 20.0)
	if s > 11.0:
		h.go(&"wait")


func enter_wait() -> void:
	h.him = h.at + Vector3(0, -70, 0)
	h.whale.arch = 0.0
	h.say("ahab_hour")
	h.world.birds.middle = _gone
	h.hint("Look about the boat.   Space uses what you look at.")


func run_wait(delta: float) -> void:
	h.speed = move_toward(h.speed, 0.0, delta * 0.3)
	h.idle_hands(delta)
	if h.t > 17.0 and h.t - delta <= 17.0:
		h.say("birds", true)
		h.sound("gulls", h.world.birds.middle, 3.0)
		h.world.birds.mind = MobyChaseFlock.Mind.FILE
	if h.t > 17.0:
		h.world.birds.middle = h.at + Vector3(0, 2, 0)
		h.world.birds.height = 5.0
	if h.t > 22.0:
		h.world.birds.mind = MobyChaseFlock.Mind.WHEEL
		h.world.birds.reach = 7.0
	if h.t > 25.0:
		h.go(&"rises")


func enter_rises() -> void:
	h.sound("clicks_deep")
	h.hint("Something white. Look down, to starboard.")
	_whirled = 0.0


func run_rises(delta: float) -> void:
	# "A white living spot no bigger than a white weasel, with wonderful celerity uprising"
	h.idle_hands(delta)
	var s := h.t / 9.0
	var place := h.at + h.right() * 4.6 - h.ahead() * lerpf(0.0, -2.0, s)
	h.him.y = lerpf(-52.0, -11.5, 1.0 - pow(1.0 - minf(s, 1.0), 1.5))
	# Water bends the sight of deep things toward the boat, so he comes up at a slant to be seen over her side.
	place += h.right() * maxf(-h.him.y - 11.5, 0.0) * 0.9
	h.him.x = place.x
	h.him.z = place.z
	h.him_yaw = h.yaw + PI * 0.5
	h.him_pitch = lerpf(0.85, 1.42, smoothstep(0.4, 1.0, s))
	h.him_roll = 0.35 + 0.5 * s
	h.whale.jaw = 1.15 * smoothstep(0.45, 0.85, s)
	h.world.ghost_clear = lerpf(55.0, 17.0, minf(s * 1.3, 1.0))
	h.whale.swim(delta, 0.2)
	var up := h.at + h.right() * 4.6
	h.world.swells[0] = Vector4(up.x, up.z, 7.0, 0.55 * smoothstep(0.6, 1.0, s))
	if h.t > 5.4 and h.t - delta <= 5.4:
		h.hint("Whirl the boat!   Hold A or D.")
	_whirled += absf(h.tiller) * delta
	var by := signf(h.tiller) if absf(h.tiller) > 0.2 else 0.0
	if h.t > 7.6 and by == 0.0:
		by = -1.0
	h.turn = move_toward(h.turn, -by * 0.75 if h.t > 4.0 else 0.0, delta * 1.4)
	if h.t > 9.0:
		h.go(&"jaw")


func enter_jaw() -> void:
	h.turn = 0.0
	h.hint("Hold on!")
	h.forward_wanted = 0.55
	h.sound("breach_out", h.him, 4.0)
	h.burst(h.him, 0.8)
	h.world.birds.mind = MobyChaseFlock.Mind.HOVER
	h.world.birds.height = 9.0


func run_jaw(delta: float) -> void:
	# First he stands out of the sea beside her. Then he takes her bow in his mouth, "as a
	# mildly cruel cat her mouse".
	var s := h.t
	var bow := h.at + h.ahead() * 3.0
	var stands := smoothstep(0.0, 1.6, s)
	var takes := smoothstep(2.4, 4.4, s)
	var slides := smoothstep(10.4, 13.0, s)
	var beside := h.at + h.right() * 4.9 + h.ahead() * 2.0
	# Then on his back, "his long, narrow, scrolled lower jaw curled high up into the open air".
	var way := h.ahead().rotated(Vector3.UP, -0.30)
	var over := bow + way * 5.9
	var place := beside.lerp(over, takes)
	h.him = Vector3(place.x, lerpf(lerpf(-11.5, -3.4, stands), -1.75, takes) - 16.0 * slides, place.z)
	var upright := Basis.from_euler(Vector3(1.42, h.yaw + PI * 0.5, 0.85))
	var on_his_back := Basis.from_euler(Vector3(0.05 * sin(s * 1.7), h.yaw + PI - 0.30, PI + 0.10 * sin(s * 2.1)))
	var pose := upright.slerp(on_his_back, takes).get_euler()
	h.him_pitch = pose.x - 0.5 * slides
	h.him_yaw = pose.y
	h.him_roll = pose.z
	h.whale.jaw = lerpf(1.15, 0.78, takes) + 0.07 * sin(s * 2.3)
	h.whale.swim(delta, 0.2)
	h.world.swells[0].w = 0.55 * (1.0 - smoothstep(0.0, 3.0, s))
	var grip := takes * (1.0 - smoothstep(9.6, 10.4, s))
	var steady := 0.45 if h.held else 1.0
	var shake := grip * steady
	h.lift = Transform3D(Basis.from_euler(Vector3(0.13 * grip + 0.05 * shake * sin(s * 5.1), 0.10 * shake * sin(s * 3.4), 0.16 * shake * sin(s * 4.2))), Vector3(0.12 * shake * sin(s * 4.0), 0.30 * grip, 0))
	if s > 4.4 and s - delta <= 4.4:
		h.sound("wood_creak", bow, 4.0)
		h.sound("clicks", h.him, 2.0)
		h.hint("Hold Space: lay hold of the jaw, and wrench it from its grip!")
	if s > 7.2 and s - delta <= 7.2:
		h.sound("wood_creak", bow, 4.0, 0.8)
		h.world.spray.throw(12, bow, Vector3(1.4, 0.4, 1.4), Vector3.UP * 2.0, 1.2, 1.0, 1.4, 0.7, 2)
	if s > 10.2 and s - delta <= 10.2:
		h.sound("wood_break", bow, 0.0, 1.3)
		h.jolt = 1.0
		h.burst(bow + h.right() * 3.0, 0.45)
	if s > 13.4:
		h.lift = Transform3D.IDENTITY
		h.forward_wanted = 0.0
		h.go(&"looks")


func enter_looks() -> void:
	h.him = h.at + h.ahead() * 24.0 + h.right() * 7.0
	h.him.y = -26.0
	h.whale.jaw = 0.02
	h.hint("")
	h.world.ghost_clear = 14.0


func run_looks(delta: float) -> void:
	# "Vertically thrusting his oblong white head up and down in the billows"
	h.speed = move_toward(h.speed, 0.0, delta)
	var s := h.t
	var up := smoothstep(0.5, 4.0, s) * (1.0 - smoothstep(13.0, 17.0, s))
	h.him.y = lerpf(-22.0, -2.6, up) + 0.8 * sin(s * 1.1) * up
	h.him_pitch = PI / 2.0 - 0.06
	h.him_roll = 0.9 + s * 0.24 # "Slowly revolving his whole spindled body"
	h.whale.arch = 0.0
	h.whale.beat_size = 0.3
	h.whale.swim(delta, 0.1)
	if up > 0.4 and fmod(s, 0.55) < delta:
		var place := Vector3(h.him.x, h.world.height(h.him.x, h.him.z), h.him.z)
		h.world.spray.throw(4, place, Vector3(2.0, 0.3, 2.0), Vector3.UP * 2.6, 1.0, 1.5, 1.5, 0.6, 2)
		h.world.foam(place, 3.4, 0.7, 4.0)
	if s > 1.6 and s - delta <= 1.6:
		h.sound("breach_out", h.him, 0.0, 0.85)
	if s > 7.0 and s - delta <= 7.0:
		h.say("ishmael_first")
	h.world.birds.middle = h.him + Vector3(0, 9, 0)
	h.world.birds.mind = MobyChaseFlock.Mind.WHEEL
	h.world.birds.reach = 12.0
	if s > 15.0 and s - delta <= 15.0:
		h.world.set_weather(&"mist", 6.0)
	if s > 21.5:
		h.go(&"night")


func pilot(t: float) -> void:
	match h.beat:
		&"hush":
			h.pressed = fmod(t, 1.6) < 0.05
		&"beside":
			h.pressed = t > 17.0
		&"rises":
			h.tiller = 1.0 if t > 6.0 else 0.0
		&"jaw":
			h.held = true


func _birds_with_him() -> void:
	h.world.birds.middle = h.whale.point(Vector3(0, 0, 2))
	h.world.birds.reach = 11.0
	h.world.birds.height = 5.0
	h.world.birds.mind = MobyChaseFlock.Mind.WHEEL
