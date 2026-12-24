extends Prop
## The date stamp and a pad of guest passes. Bring it down and take the pass.

var passes := 0

var _stamp: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_stamp = pivot(Vector3(0.1, 0.014, 0))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.05, 0.026, 0.036), 0.004, Vector3(0, 0.016, 0), GymReception.CHROME)
	made.lathe([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.008, 0.02), Vector2(0.017, 0.034), Vector2(0.019, 0.052), Vector2(0.012, 0.066), Vector2(0, 0.07)], Vector3(0, 0.028, 0), GymClub.ORANGE)
	part(made.build(), Vector3.ZERO, _stamp)
	var pad := BowlingAssembly.new()
	pad.text("GUEST PASS", 0.017, Vector3(-0.07, 0.0316, -0.024), GymClub.COBALT, "round", Vector3(-90, 0, 0))
	pad.text("one evening only", 0.011, Vector3(-0.07, 0.0316, -0.008), GymClub.INK, "bold", Vector3(-90, 0, 0))
	part(pad.build(), Vector3.ZERO)
	handle("Stamp a guest pass", Vector3(0.28, 0.12, 0.12), Vector3(0, 0.06, 0), _use)


func capture() -> Variant:
	return passes


func restore(state: Variant) -> void:
	passes = int(state)


func _use(player: Player) -> void:
	if _busy:
		return
	_busy = true
	passes += 1
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_stamp, "position", Vector3(-0.07, 0.11, 0.02), 0.22)
	tween.tween_property(_stamp, "position", Vector3(-0.07, 0.032, 0.02), 0.07)
	tween.tween_callback(func() -> void: sound("rubber_stamp", Vector3(-0.07, 0.04, 0), -4.0))
	tween.tween_property(_stamp, "position", Vector3(-0.07, 0.1, 0.02), 0.16).set_delay(0.08)
	tween.tween_property(_stamp, "position", Vector3(0.1, 0.014, 0), 0.22)
	await get_tree().create_timer(0.5, false).timeout
	var number := "%03d" % (passes + 211)
	var pass_ := GymReception.paper(&"gym_guest_pass", "Guest pass", Vector2(0.13, 0.09), "#f7f3e8 r0.9", [
		["GUEST PASS", 0.0165, 0.0, 0.026, GymClub.COBALT, "round"], ["Lapwing Athletic Club", 0.0095, 0.0, 0.011, GymClub.INK, "bold"], ["No. " + number, 0.0125, -0.036, -0.005, GymClub.INK, "bold"],
		["DEC 5 1974", 0.0165, 0.012, -0.022, "#c03020 r0.9", "bold"], ["one evening only", 0.0085, 0.0, -0.037, GymClub.INK, "bold"]], "Good for one evening. It does not say how long an evening is.")
	Hands.of(player).take(pass_)
	_busy = false
