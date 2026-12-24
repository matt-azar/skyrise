extends Prop
## The sauna's working parts: the stove and its ladle, the thermometer, the
## hourglass, and a clock that times whoever is inside.

const STOVE := Vector3(1.28, 0, 1.12)
const BUCKET := Vector3(0.62, 0, 1.36)
const DIAL := Vector3(1.872, 1.62, 0.1)
const GLASS := Vector3(1.8, 1.5, -0.55)
const CLOCK := Vector3(-1.86, 1.72, 0.0)
const HALF := Vector2(1.9, 1.775)
const SAND_SECONDS := 300.0
const COOL := 172.0
const HOTTEST := 214.0
const SHORT := 20.0 # Seconds that do not count as a visit.

var heat := COOL
var stayed := 0.0
var inside := false

var _needle: Node3D
var _hand: Node3D
var _total: Label3D
var _ladle: Node3D
var _burst: MultiMeshInstance3D
var _stones: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _glass: Node3D
var _upper: MeshInstance3D
var _lower: MeshInstance3D
var _stream: MeshInstance3D
var _sand := 0.0 # Seconds left to run.
var _turned := false
var _busy := false
var _said := 0


func _ready() -> void:
	_add_stove()
	_add_dial()
	_add_glass()
	_add_clock()
	var watch := Timer.new()
	watch.wait_time = 0.25
	watch.timeout.connect(_tick)
	add_child(watch)
	watch.start()


func _add_stove() -> void:
	var stones := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i: int in 34:
		var big := dice.randf_range(0.08, 0.13)
		var at := Vector3(dice.randf_range(-0.2, 0.2), 0.74 + dice.randf_range(0.0, 0.07) + (0.05 if i > 22 else 0.0), dice.randf_range(-0.2, 0.2) * (0.6 if i > 22 else 1.0))
		stones.ball(Vector3(big, big * 0.72, big * 0.9), at, ["#5c5a58 r0.95", "#6b6660 r0.95", "#4a4a4c r0.95"][i % 3], Vector3(dice.randf() * 40.0, dice.randf() * 180.0, 0), 8)
	part(stones.build(), STOVE)
	_stones = box(Vector3(0.42, 0.01, 0.42), STOVE + Vector3(0, 0.735, 0), "#ff6a24 r0.6 g2.2")
	box(Vector3(0.3, 0.012, 0.004), STOVE + Vector3(0, 0.2, -0.257), "#ff7a2c g3")
	lamp(STOVE + Vector3(0, 1.0, -0.2), Color(1.0, 0.5, 0.22), 0.35, 2.4)
	_hiss = loop("loop_warmer", STOVE + Vector3(0, 0.6, 0), -16.0, 5.0)
	FloorManager.when_complete(_hiss.play)
	_burst = GymBaths.steam(self, STOVE + Vector3(0, 0.75, 0), Vector3(1.3, 1.6, 1.3), 12, {"strength": 0.45, "card": 1.2, "speed": 0.45, "tint": Color(0.86, 0.72, 0.56)})
	GymBaths.set_steam(_burst, 0.0)
	_ladle = pivot(BUCKET + Vector3(0, 0.34, 0))
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, -0.028), Vector2(0.03, -0.026), Vector2(0.045, 0.004), Vector2(0.042, 0.004), Vector2(0.028, -0.02), Vector2(0, -0.022)], Vector3.ZERO, "chrome")
	made.tube([Vector3(0.04, 0, 0), Vector3(0.1, 0.05, 0), Vector3(0.24, 0.3, 0)], 0.009, "maple")
	part(made.build(), Vector3.ZERO, _ladle)
	_ladle.rotation.y = 2.4
	handle("Ladle water on the stones", Vector3(0.4, 0.55, 0.4), BUCKET + Vector3(0, 0.32, 0), func(_player: Player) -> void: pour())
	handle("Ladle water on the stones", Vector3(0.56, 0.4, 0.56), STOVE + Vector3(0, 0.8, 0), func(_player: Player) -> void: pour())


func pour() -> void:
	if _busy:
		return
	_busy = true
	var rest := _ladle.position
	var over := STOVE + Vector3(-0.1, 1.02, 0.02)
	sound("glug", BUCKET, -14.0, 1.4)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_ladle, "position", rest + Vector3(0, -0.06, 0), 0.2)
	tween.tween_property(_ladle, "position", rest + Vector3(0, 0.45, 0), 0.35)
	tween.tween_property(_ladle, "position", over, 0.4)
	tween.tween_property(_ladle, "rotation:z", -1.3, 0.25)
	tween.tween_callback(_flash)
	tween.tween_interval(0.35)
	tween.tween_property(_ladle, "rotation:z", 0.0, 0.2)
	tween.tween_property(_ladle, "position", rest + Vector3(0, 0.45, 0), 0.4)
	tween.tween_property(_ladle, "position", rest, 0.3)
	tween.tween_callback(func() -> void: _busy = false)


func _flash() -> void:
	sound("gym_baths_hiss", STOVE + Vector3(0, 0.8, 0), -2.0, randf_range(0.94, 1.06))
	heat = minf(heat + 8.0, HOTTEST)
	var lines: Array = GymBaths.data().says.ladle
	Captions.say(self, lines[clampi(roundi((heat - COOL) / 8.0) - 1, 0, lines.size() - 1)])
	var cloud := create_tween()
	cloud.tween_method(func(value: float) -> void: GymBaths.set_steam(_burst, value), 0.2, 1.0, 0.5)
	cloud.tween_interval(3.0)
	cloud.tween_method(func(value: float) -> void: GymBaths.set_steam(_burst, value), 1.0, 0.0, 6.0)


func _add_dial() -> void:
	var face := BowlingAssembly.new()
	var root := pivot(DIAL)
	root.rotation.y = -PI / 2.0
	face.cylinder(0.13, 0.03, Vector3(0, 0, 0.012), "maple", Vector3(90, 0, 0), 32)
	face.cylinder(0.108, 0.004, Vector3(0, 0, 0.028), GymClub.WHITE, Vector3(90, 0, 0), 32)
	for i: int in 11:
		var turn := _degrees(100.0 + i * 14.0)
		face.box(Vector3(0.003, 0.016, 0.001), Vector3(-sin(turn), cos(turn), 0) * 0.094 + Vector3(0, 0, 0.0308), GymClub.INK, Vector3(0, 0, rad_to_deg(turn)))
	for degrees: int in [100, 140, 180, 220]:
		var turn := _degrees(degrees)
		face.text(str(degrees), 0.024, Vector3(-sin(turn), cos(turn), 0) * 0.068 + Vector3(0, 0, 0.0308), GymClub.INK, "round")
	face.text("°F", 0.022, Vector3(0, -0.055, 0.0308), GymClub.ORANGE, "round")
	part(face.build(), Vector3.ZERO, root)
	_needle = pivot(Vector3(0, 0, 0.033), root)
	box(Vector3(0.004, 0.085, 0.001), Vector3(0, 0.036, 0), GymClub.ORANGE, _needle)
	_needle.rotation.z = _degrees(heat)
	handle("Read the thermometer", Vector3(0.05, 0.28, 0.28), DIAL + Vector3(-0.03, 0, 0), func(_player: Player) -> void:
		Captions.say(self, "%d degrees. %s" % [roundi(heat), "The wood is ticking." if heat > 190.0 else "Dry heat, they say."]))


func _degrees(value: float) -> float:
	return deg_to_rad(110.0 - (value - 100.0) * 220.0 / 140.0)


func _add_glass() -> void:
	var frame := BowlingAssembly.new()
	frame.box(Vector3(0.02, 0.4, 0.16), GLASS + Vector3(0.07, 0, 0), "maple")
	frame.cylinder(0.02, 0.05, GLASS + Vector3(0.045, 0, 0), "chrome", Vector3(0, 0, 90))
	part(frame.build(), Vector3.ZERO)
	_glass = pivot(GLASS)
	var made := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		made.cylinder(0.05, 0.016, Vector3(0, side * 0.146, 0), "maple")
	for i: int in 3:
		var turn := TAU * i / 3.0
		made.cylinder(0.005, 0.28, Vector3(cos(turn), 0, sin(turn)) * 0.042, "maple", Vector3.ZERO, 8)
	part(made.build(), Vector3.ZERO, _glass)
	var bulb: Array[Vector2] = [Vector2(0.012, -0.138), Vector2(0.036, -0.12), Vector2(0.036, -0.075), Vector2(0.004, -0.004), Vector2(0.004, 0.004), Vector2(0.036, 0.075), Vector2(0.036, 0.12), Vector2(0.012, 0.138)]
	lathe(bulb, Vector3.ZERO, "glass", _glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sand := "#e4572e r0.9"
	_upper = lathe([Vector2(0.003, 0), Vector2(0.031, 0.07), Vector2(0, 0.071)], GLASS + Vector3(0, 0.006, 0), sand)
	_lower = lathe([Vector2(0.032, 0), Vector2(0.032, 0.03), Vector2(0, 0.075)], GLASS + Vector3(0, -0.134, 0), sand)
	_stream = cylinder(0.0014, 0.12, GLASS + Vector3(0, -0.062, 0), sand)
	_show_sand()
	handle("Turn the hourglass", Vector3(0.16, 0.36, 0.18), GLASS, func(_player: Player) -> void:
		_turned = not _turned
		_sand = SAND_SECONDS - _sand
		_stream.hide()
		sound("click", GLASS, -14.0, 0.7)
		_upper.hide()
		_lower.hide()
		var tween := create_tween()
		tween.tween_property(_glass, "rotation:x", PI if _turned else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			_upper.show()
			_lower.show()
			_show_sand()))


func _show_sand() -> void:
	var part_left := _sand / SAND_SECONDS
	_upper.scale = Vector3.ONE * maxf(pow(part_left, 0.4), 0.02)
	_lower.scale = Vector3(1, maxf(1.0 - part_left, 0.02), 1)
	_stream.visible = _sand > 0.0


func _add_clock() -> void:
	var face := BowlingAssembly.new()
	var root := pivot(CLOCK)
	root.rotation.y = PI / 2.0
	face.lathe([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.02), Vector2(0.185, 0.032), Vector2(0.18, 0.022), Vector2(0, 0.022)], Vector3.ZERO, GymClub.WHITE, Vector3(90, 0, 0), 40)
	for i: int in 60:
		var turn := -TAU * i / 60.0
		var long := 0.03 if i % 5 == 0 else 0.012
		face.box(Vector3(0.005 if i % 5 == 0 else 0.002, long, 0.001), Vector3(-sin(turn), cos(turn), 0) * (0.17 - long / 2.0) + Vector3(0, 0, 0.0228), GymClub.INK if i % 15 else GymClub.GREEN, Vector3(0, 0, rad_to_deg(turn)))
	for i: int in 4:
		var turn := -TAU * i / 4.0
		face.text(str(60 if i == 0 else i * 15), 0.04, Vector3(-sin(turn), cos(turn), 0) * 0.113 + Vector3(0, 0, 0.0228), GymClub.INK, "round")
	part(face.build(), Vector3.ZERO, root)
	_total = words("0:00", 0.05, Vector3(0, -0.052, 0.024), Color("3f8f5f"), "round", root)
	_hand = pivot(Vector3(0, 0, 0.0255), root)
	box(Vector3(0.005, 0.17, 0.001), Vector3(0, 0.06, 0), GymClub.ORANGE, _hand)
	cylinder(0.011, 0.004, Vector3.ZERO, GymClub.ORANGE, _hand).rotation.x = PI / 2.0


func _tick() -> void:
	var player := GymBaths.player_of(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var now := absf(at.x) < HALF.x and absf(at.z) < HALF.y and absf(at.y) < 2.0
	if now and not inside:
		stayed = 0.0
		_said = 0
	elif inside and not now:
		_come_out()
	inside = now
	if inside:
		stayed += 0.25
		_hand.rotation.z = -TAU * fmod(stayed, 60.0) / 60.0
		if is_equal_approx(fmod(stayed, 1.0), 0.0):
			_total.text = "%d:%02d" % [floori(stayed / 60.0), int(stayed) % 60]
			_encourage()
	if _sand > 0.0:
		_sand = maxf(_sand - 0.25, 0.0)
		_show_sand()
		if _sand <= 0.0 and inside:
			Captions.say(self, "The sand is through. Five minutes.")
	if heat > COOL:
		heat = maxf(heat - 0.05, COOL)
	_needle.rotation.z = lerpf(_needle.rotation.z, _degrees(heat), 0.15)


func _encourage() -> void:
	var lines: Array = GymBaths.data().says.sauna
	if _said < lines.size() and stayed >= float(lines[_said][0]):
		Captions.say(self, lines[_said][1])
		_said += 1


func _come_out() -> void:
	if stayed < SHORT:
		return
	var best := GymClub.post(self, "sauna", stayed)
	Captions.say(self, "%s in the heat%s" % ["%d:%02d" % [floori(stayed / 60.0), int(stayed) % 60], ". Your longest yet." if best else "."])
