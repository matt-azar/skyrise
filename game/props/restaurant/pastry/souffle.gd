class_name RestPastrySouffle
extends RestPastryWork
## Egg whites, a copper bowl and an arm. Whisk in circles until they stand, fold in the
## yellow base slowly, fill the dish and run a thumb round its rim. Then it is for the oven.
## Nothing can go wrong for good: whites that were beaten too long only make it heavier.

enum Step {WHISK, FOLD, FILL, RIM, READY}

const TOP := 0.9
const BOWL := Vector3(0, TOP + 0.024, 0.06)
const BOWL_REACH := 0.3
const BASE := Vector3(-0.47, TOP, 0.02)
const DISH := Vector3(0.4, TOP, 0.12)
const WHISK_TURNS := 42.0 # Radians to 1, where the peaks stand.
const FOLD_TURNS := 26.0
const TOO_FAST := 8.5 # Radians a second that knock the air out of a fold.
const HINTS: Array[String] = [
	"Whisk in circles, or hold Space.   Click when the peaks stand",
	"Fold slowly in circles, or hold Space.   Click when it is one color",
	"Hold to fill the dish",
	"Run your thumb around the rim, or hold Space, so that it rises straight",
	"Click to pick it up.   The oven is on the left",
]

var step := Step.WHISK
## 0 is raw, 0.35 bubbles, 0.6 soft peaks, 0.9 stiff, and past 1.1 it is overdone.
var foam := 0.0
var mixed := 0.0
var air := 1.0
var fill := 0.0
var rim := 0.0

var _whisk: Node3D
var _spatula: Node3D
var _body: Node3D
var _paint: StandardMaterial3D
var _peaks: Array[Node3D] = []
var _bubbles: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _streak_paint: StandardMaterial3D
var _dish: Node3D
var _batter: Node3D
var _groove: Array[MeshInstance3D] = []
var _bowl: Node3D
var _whisking: AudioStreamPlayer3D
var _angle := 0.0
var _speed := 0.0 # Of the hand, in radians a second, smoothed.
var _turned_now := 0.0
var _said := ""
var _held_for := 0.0
var _worked := 0.0


func _ready() -> void:
	remember()
	_bowl = pivot(BOWL)
	lathe([Vector2(0, 0), Vector2(0.05, 0.002), Vector2(0.105, 0.03), Vector2(0.14, 0.08), Vector2(0.15, 0.125), Vector2(0.155, 0.128), Vector2(0.147, 0.127), Vector2(0.136, 0.082), Vector2(0.1, 0.034), Vector2(0.05, 0.007), Vector2(0, 0.005)], Vector3.ZERO, "#b8663c r0.28 m0.85", _bowl)
	tube([Vector3(0.148, 0.11, -0.025), Vector3(0.185, 0.115, -0.02), Vector3(0.185, 0.115, 0.02), Vector3(0.148, 0.11, 0.025)], 0.005, "#b8924a r0.3 m0.85", _bowl)
	_body = pivot(Vector3(0, 0.03, 0), _bowl)
	_paint = fresh("#f1ecd6 r0.45")
	var mound := lathe([Vector2(0.1, 0), Vector2(0.124, 0.03), Vector2(0.118, 0.045), Vector2(0.08, 0.055), Vector2(0.03, 0.06), Vector2(0, 0.06)], Vector3.ZERO, "#ffffff", _body)
	mound.material_override = _paint
	await FloorManager.breathe(self)
	for i: int in 11:
		var peak := pivot(Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.0085 * float(i + 1), _body)
		var tip := lathe([Vector2(0.026, 0), Vector2(0.02, 0.014), Vector2(0.009, 0.034), Vector2(0.003, 0.05), Vector2(0, 0.056)], Vector3.ZERO, "#ffffff", peak)
		tip.material_override = _paint
		peak.position.y = 0.05
		_peaks.append(peak)
	for i: int in 16:
		_bubbles.append(ball(0.006 + 0.004 * (i % 3), Vector3(cos(i * 2.4) * 0.027 * sqrt(i), 0.056, sin(i * 2.4) * 0.027 * sqrt(i)), "#fbf8ec r0.05 a0.5", _body))
	_streak_paint = fresh("#e9b93e r0.4")
	for i: int in 5:
		var path: Array[Vector3] = []
		for k: int in 13:
			var way := i * TAU / 5.0 + k * 0.22
			path.append(Vector3(cos(way), 0, sin(way)) * (0.012 + 0.0075 * k) + Vector3.UP * (0.062 - 0.0011 * k))
		var streak := tube(path, 0.008, "#ffffff", _body)
		streak.material_override = _streak_paint
		_streaks.append(streak)
	_whisk = _make_whisk()
	_spatula = pivot(BOWL + Vector3(0.2, 0, 0))
	rounded(Vector3(0.05, 0.075, 0.006), 0.003, Vector3(0, 0.035, 0), "#c39a66 r0.7", _spatula)
	cylinder(0.007, 0.2, Vector3(0, 0.17, 0), "#c39a66 r0.7", _spatula)
	await FloorManager.breathe(self)
	_dish = pivot(DISH)
	RestPastrySouffleDish.draw_dish(_dish, 0.0, 0.0).get_node(^"Top").free()
	_batter = pivot(Vector3.ZERO, _dish)
	cylinder(0.066, 0.004, Vector3.ZERO, "#f3dc9a r0.8", _batter)
	for i: int in 20:
		var way := TAU * i / 20.0
		var mark := cylinder(0.0055, 0.003, Vector3(sin(way) * 0.0605, 0.066, cos(way) * 0.0605), "#d8b765 r0.9", _dish)
		mark.hide()
		_groove.append(mark)
	_whisking = loop("loop_restaurant_pastry_whisk", BOWL, -10.0, 9.0)
	open_work("Make a soufflé", Vector3(1.2, 0.4, 0.3), Vector3(0, 1.1, 0.22), Vector3(0, 1.56, 0.78), Vector3(0, 0.93, 0.03))
	Blocks.light_from_probes(self)
	_show()
	restore({"step": 0, "foam": 0.95}) # SAMPLE


func _make_whisk() -> Node3D:
	var made := pivot(BOWL + Vector3(0, 0.02, 0))
	for i: int in 4:
		var turn := i * PI / 4.0
		var side := Vector3(cos(turn), 0, sin(turn))
		tube([side * 0.006 + Vector3.UP * 0.15, side * 0.026 + Vector3.UP * 0.08, side * 0.027 + Vector3.UP * 0.035, side * 0.012 + Vector3.UP * 0.006, Vector3.ZERO,
				-side * 0.012 + Vector3.UP * 0.006, -side * 0.027 + Vector3.UP * 0.035, -side * 0.026 + Vector3.UP * 0.08, -side * 0.006 + Vector3.UP * 0.15], 0.0011, "#c9c8c2 r0.2 m0.9", made)
	cylinder(0.009, 0.13, Vector3(0, 0.21, 0), "#8a5a34 r0.6", made)
	return made


func capture() -> Variant:
	return {"step": step, "foam": foam, "mixed": mixed, "air": air, "fill": fill, "rim": rim}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	step = clampi(int(was.get("step", 0)), 0, Step.READY) as Step
	foam = float(was.get("foam", 0.0))
	mixed = float(was.get("mixed", 0.0))
	air = float(was.get("air", 1.0))
	fill = float(was.get("fill", 0.0))
	rim = float(was.get("rim", 0.0))
	_show()


## What the hands have made of it so far, before the oven has its say.
func quality() -> float:
	return clampf(0.1 + 0.34 * _stiffness() + 0.32 * air + 0.12 * mixed + 0.12 * rim, 0.0, 1.0)


func _stiffness() -> float:
	return clampf(1.0 - maxf(absf(foam - 0.95) - 0.12, 0.0) * 1.7, 0.0, 1.0)


# --- The hands


func _begun() -> void:
	_said = _stage()
	work.say_hint(HINTS[step])


func _ended() -> void:
	_whisking.stop()
	_rest_tools()


func _moved(from: Vector3, to: Vector3) -> void:
	if step == Step.WHISK or step == Step.FOLD:
		_turned_now += turned(from, to, BOWL, BOWL_REACH)
	elif step == Step.RIM:
		thumb(turned(from, to, DISH, 0.2))


func _pressed() -> void:
	_held_for = 0.0
	_worked = 0.0
	if step == Step.READY:
		_take()


## A quick click goes on to the next step. A long one was only somebody whisking.
func _released() -> void:
	if step < Step.FILL and _held_for < 0.3 and _worked < 0.5 and work.in_use():
		go_on()


func _process(delta: float) -> void:
	if is_down:
		_held_for += delta
	if is_down and by_key:
		if step == Step.WHISK and _held_for > 0.3:
			_turned_now += 9.0 * delta
		elif step == Step.FOLD and _held_for > 0.3:
			_turned_now += 4.0 * delta
		elif step == Step.RIM:
			thumb(4.0 * delta)
	if step == Step.WHISK or step == Step.FOLD:
		var turn := minf(_turned_now, 0.9) # A hand can only go so fast.
		_turned_now = 0.0
		_worked += turn
		_speed = lerpf(_speed, turn / maxf(delta, 0.001), 1.0 - exp(-7.0 * delta))
		if step == Step.WHISK:
			whisk(turn)
		else:
			fold(turn, _speed)
		_swing(delta)
	elif step == Step.FILL and is_down:
		pour(delta)
	play_while(_whisking, step == Step.WHISK and _speed > 1.5)
	_whisking.pitch_scale = clampf(0.7 + _speed * 0.03, 0.7, 1.3)


func _swing(delta: float) -> void:
	_angle += _speed * delta
	var out := Vector3(cos(_angle), 0, sin(_angle))
	var tool := _whisk if step == Step.WHISK else _spatula
	var follow := hand - BOWL
	follow.y = 0.0
	if not by_key and follow.length() < 0.3 and follow.length() > 0.01: # The tool is under the mouse.
		out = follow.normalized()
		_angle = atan2(out.z, out.x)
	var lift := 0.03 + 0.02 * minf(foam, 1.0) if step == Step.WHISK else 0.05 + 0.03 * sin(_angle * 2.0)
	tool.transform = Transform3D(Basis(Vector3(out.z, 0, -out.x), 0.5) * Basis(Vector3.UP, _angle), BOWL + out * 0.055 + Vector3.UP * lift)
	_body.rotation.y -= _speed * delta * (0.25 if step == Step.WHISK else 0.1)


func whisk(turn: float) -> void:
	if turn <= 0.0:
		return
	foam = minf(foam + turn / WHISK_TURNS, 1.5)
	_show()
	var now := _stage()
	if now != _said:
		_said = now
		Captions.say(self, now)


func _stage() -> String:
	return "The egg whites are still runny." if foam < 0.12 else "The egg whites are foamy." if foam < 0.4 else "The egg whites form soft peaks." if foam < 0.78 \
			else "The egg whites form stiff peaks. Stop now." if foam < 1.1 else "The egg whites are grainy. You whisked them too long."


## Slow turns mix. Fast ones mix as well, and let the air out.
func fold(turn: float, speed: float) -> void:
	if turn <= 0.0:
		return
	var before := mixed
	mixed = minf(mixed + turn / FOLD_TURNS, 1.0)
	if speed > TOO_FAST:
		air = maxf(air - turn * 0.028, 0.15)
		if _said != "sigh":
			_said = "sigh"
			sound("restaurant_pastry_sigh", BOWL, -10.0)
			Captions.say(self, "The foam is losing air. Fold more slowly.")
	elif speed < TOO_FAST * 0.7:
		_said = ""
	if floorf(before * 9.0) != floorf(mixed * 9.0):
		sound("restaurant_pastry_fold", BOWL, -14.0, randf_range(0.9, 1.1))
	if before < 1.0 and mixed >= 1.0:
		Captions.say(self, "The mixture is one color and full of air." if air > 0.75 else "The mixture is one color, but it has lost some air.")
	_show()


## Moves to the next step, if there is enough to go on with.
func go_on() -> void:
	if step == Step.WHISK:
		if foam < 0.4:
			Captions.say(self, "The egg whites are too thin. Keep whisking.")
			return
		step = Step.FOLD
		mixed = 0.0
		air = 1.0
		_said = ""
		sound("restaurant_pastry_fold", BASE, -10.0, 0.8)
	elif step == Step.FOLD:
		if mixed < 0.55:
			Captions.say(self, "There are still two colors in the mixture. Keep folding.")
			return
		step = Step.FILL
		fill = 0.0
		var tilt := create_tween()
		tilt.tween_property(_bowl, "position", DISH + Vector3(-0.19, 0.12, 0), 0.5).set_trans(Tween.TRANS_SINE)
		tilt.parallel().tween_property(_bowl, "rotation:z", -0.55, 0.5).set_trans(Tween.TRANS_SINE)
	_rest_tools()
	work.say_hint(HINTS[step])
	_show()


func pour(delta: float) -> void:
	var before := fill
	fill = minf(fill + delta * 0.42, 1.0)
	if floorf(before * 5.0) != floorf(fill * 5.0):
		sound("restaurant_pastry_fold", DISH, -12.0, 0.85 + fill * 0.3)
	if fill >= 1.0:
		step = Step.RIM
		rim = 0.0
		work.say_hint(HINTS[step])
		var back := create_tween()
		back.tween_property(_bowl, "position", BOWL, 0.5).set_trans(Tween.TRANS_SINE)
		back.parallel().tween_property(_bowl, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	_show()


func thumb(turn: float) -> void:
	var before := rim
	rim = minf(rim + turn / TAU, 1.0)
	if floorf(before * 8.0) != floorf(rim * 8.0):
		sound("restaurant_pastry_rim", DISH, -16.0, 0.9 + rim * 0.2)
	if rim >= 1.0:
		step = Step.READY
		work.say_hint(HINTS[step])
	_show()


func _take() -> void:
	var player := work.player
	var made := raw({"quality": quality(), "baked": 0.0, "fallen": 0.0})
	step = Step.WHISK
	foam = 0.0
	mixed = 0.0
	air = 1.0
	fill = 0.0
	rim = 0.0
	_show()
	work.leave()
	sound("hotel_china", DISH, -12.0)
	Hands.of(player).take(made)
	var restaurant := Personne.of(self)
	if restaurant != null:
		var mine: Dictionary = restaurant.memory.get_or_add("pastry", {})
		mine["whisked"] = int(mine.get("whisked", 0)) + 1


## A soufflé on its way to the oven.
static func raw(data: Dictionary) -> Held:
	var made := Held.new("souffle_raw", "Soufflé, not baked yet", Vector3(0.16, 0.08, 0.16))
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.1, -0.3, -0.5))
	made.data = data.duplicate(true)
	RestPastrySouffleDish.draw_dish(made, 0.0, 0.0)
	return made


# --- How it looks


func _rest_tools() -> void:
	_whisk.transform = Transform3D(Basis(Vector3.BACK, -1.45), Vector3(0.16, TOP + 0.03, 0.27)) if step != Step.WHISK or not work.in_use() else Transform3D(Basis(Vector3.BACK, -0.5), BOWL + Vector3(0.04, 0.03, 0))
	_spatula.transform = Transform3D(Basis(Vector3.BACK, 1.5), Vector3(-0.08, TOP + 0.026, 0.29)) if step != Step.FOLD or not work.in_use() else Transform3D(Basis(Vector3.BACK, -0.5), BOWL + Vector3(0.05, 0.05, 0))


func _show() -> void:
	var stiff := clampf((foam - 0.4) / 0.5, 0.0, 1.0)
	var spoiled := clampf((foam - 1.1) / 0.35, 0.0, 1.0)
	var folded := step == Step.FOLD or step == Step.FILL
	var there := step == Step.WHISK or folded
	_body.visible = there
	var high := (0.2 + 0.95 * smoothstep(0.05, 0.9, foam) - 0.2 * spoiled) * lerpf(0.55, 1.0, air)
	var shrink := 1.0 - fill * 0.8
	_body.scale = Vector3(lerpf(0.88, 1.0, minf(foam, 1.0)) * lerpf(0.75, 1.0, shrink), maxf(high * shrink, 0.08), lerpf(0.88, 1.0, minf(foam, 1.0)) * lerpf(0.75, 1.0, shrink))
	var white := Color("d9cf9c").lerp(Color("fffdf4"), smoothstep(0.0, 0.5, foam)).lerp(Color("e8dfb8"), spoiled)
	_paint.albedo_color = white.lerp(Color("f3dc9a"), mixed) if folded else white
	_paint.roughness = lerpf(0.1, 0.6, minf(foam, 1.0))
	for i: int in _peaks.size():
		var peak := _peaks[i]
		peak.visible = stiff > 0.02 and step != Step.FILL
		peak.scale = Vector3.ONE * (lerpf(0.35, 1.0, stiff) * (1.0 - 0.75 * mixed) * (1.0 - 0.35 * spoiled * (i % 2)))
		# Soft peaks bow, and stiff ones stand.
		peak.rotation = Vector3(0, i * 2.4, lerpf(1.1, 0.12, stiff) + spoiled * 0.6 * sin(i * 5.0))
	for i: int in _bubbles.size():
		_bubbles[i].visible = foam > 0.03 + 0.012 * i and foam < 0.42 + 0.02 * i
	for streak: MeshInstance3D in _streaks:
		streak.visible = step == Step.FOLD and mixed < 0.97
		streak.scale = Vector3(1.0, 1.0, 1.0) * lerpf(1.0, 0.7, mixed)
	_streak_paint.albedo_color = Color("e9b93e").lerp(Color("f3dc9a"), mixed)
	_batter.visible = fill > 0.0
	_batter.position.y = 0.012 + 0.052 * fill
	for i: int in _groove.size():
		_groove[i].visible = step == Step.READY or (step == Step.RIM and i < int(rim * _groove.size()))
	if step == Step.FILL and not work.in_use(): # Found again after a save.
		_bowl.transform = Transform3D(Basis(Vector3.BACK, -0.55), DISH + Vector3(-0.19, 0.12, 0))
	elif step != Step.FILL and not work.in_use():
		_bowl.transform = Transform3D(Basis.IDENTITY, BOWL)
	if not work.in_use():
		_rest_tools()
