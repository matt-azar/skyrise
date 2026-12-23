extends Prop
## Your weight and fortune, one cent. It has not needed the cent for years.

const FORTUNES: Array[String] = [
	"You will be early for something that has already begun.",
	"The next pin you miss was going to fall anyway.",
	"Someone is keeping your place.",
	"A small debt will be forgiven, but not mentioned.",
	"You are two pounds lighter than your worries.",
	"Beware of a man with his own ball.",
	"An old friend has been standing behind you in line.",
	"You will find it in the other coat.",
	"Your best score is known to at least one other person.",
	"Do not go back for the umbrella.",
	"You will be asked to make a fourth.",
	"Good news is on its way by stairs.",
	"What you are humming has words. Do not look them up.",
	"The lane is longer on the way back.",
	"You have been mistaken for someone punctual.",
	"A stranger remembers you kindly and is wrong about your name.",
	"You will win an argument by leaving the room.",
	"Tuesday.",
	"Save the last one. It keeps.",
	"There is still time, though less than the clock says.",
	"You have already met the person who left this card.",
	"Your lucky number is taken. Try nine.",
	"The lights were left on for you.",
	"Step off gently. Somebody else is waiting.",
]
const DIAL := Vector3(0, 1.436, -0.09)
const FULL := 300.0
const OWN_WEIGHT := 151.0
const HERS := 118.0

var visits := 0

var _station: PropStation
var _needle: Node3D
var _shown := 0.0
var _speed := 0.0
var _load := 0.0
var _card: Node3D
var _slot: Interactable
var _dropped := false


func _ready() -> void:
	remember()
	var face := BowlingAssembly.new()
	face.cylinder(0.192, 0.006, DIAL + Vector3(0, 0, -0.012), "#f4ead0 r0.5", Vector3(90, 0, 0), 40)
	for pounds: int in range(0, 301, 5):
		var turn := _angle(pounds)
		var long := 0.024 if pounds % 25 == 0 else 0.011
		face.box(Vector3(0.0032 if pounds % 25 == 0 else 0.0014, long, 0.001), DIAL + Vector3(-sin(turn), cos(turn), 0) * (0.176 - long / 2.0) + Vector3(0, 0, -0.0085), "#23211f r0.7", Vector3(0, 0, rad_to_deg(turn)))
		if pounds % 50 == 0:
			face.text(str(pounds), 0.03, DIAL + Vector3(-sin(turn), cos(turn), 0) * 0.128 + Vector3(0, 0, -0.0085), "#23211f r0.7", "bold")
	face.text("HONEST WEIGHT", 0.018, DIAL + Vector3(0, -0.05, -0.0085), "#1d6b6e r0.7", "bold")
	face.text("no springs, no flattery", 0.017, DIAL + Vector3(0, -0.072, -0.0085), "#d4622a r0.7", "script")
	face.text("Weight & Fortune", 0.042, Vector3(0, 1.76, -0.1475), "#d4622a r0.5", "script")
	face.text("1¢", 0.034, Vector3(-0.07, 1.082, -0.0785), "#efe2c6 r0.6", "bold")
	face.text("YOUR", 0.042, Vector3(0, 0.93, -0.1215), "#1d6b6e r0.6", "bold")
	face.text("FUTURE", 0.042, Vector3(0, 0.88, -0.1215), "#1d6b6e r0.6", "bold")
	face.text("TO THE POUND", 0.024, Vector3(0, 0.84, -0.1215), "#d4622a r0.6", "bold")
	part(face.build(), Vector3.ZERO)
	_needle = pivot(DIAL)
	var hand := BowlingAssembly.new()
	hand.prism(PackedVector2Array([Vector2(-0.005, -0.045), Vector2(0.005, -0.045), Vector2(0.0012, 0.158), Vector2(-0.0012, 0.158)]), 0.002, Vector3.ZERO, "#b02a22 r0.4")
	hand.cylinder(0.013, 0.008, Vector3(0, 0, 0.001), "#23211f r0.4", Vector3(90, 0, 0))
	part(hand.build(), Vector3.ZERO, _needle)
	var glass := cylinder(0.19, 0.002, DIAL + Vector3(0, 0, 0.012), "glass")
	glass.rotation.x = PI / 2.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_station = station("Step on the scale", "[Esc]  Step off", Vector3(0.42, 1.8, 0.55), Vector3(0, 0.9, 0.0), Vector3(0, 1.58, 0.48), Vector3(0, 1.4, -0.1))
	_station.began.connect(_step_on)
	_station.finished.connect(_step_off)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _card != null and _station.is_held():
			var player := _station.player
			_station.leave()
			_take(player))
	_slot = handle("Take the card", Vector3(0.16, 0.12, 0.12), Vector3(0.05, 1.1, -0.02), _take)
	_slot.enabled = false
	set_process(false)
	_turn()


func capture() -> Variant:
	return visits


func restore(state: Variant) -> void:
	visits = int(state)


func _angle(pounds: float) -> float:
	return deg_to_rad(150.0 - pounds) # Twelve o'clock is 150.


func _turn() -> void:
	_needle.rotation.z = _angle(clampf(_shown, -6.0, FULL + 4.0))


func _step_on() -> void:
	visits += 1
	_dropped = _card != null
	var carried := Hands.carried(self)
	var extra := 0.0
	if carried != null:
		extra = float(String(carried.id).get_slice(":", 1).to_int()) if String(carried.id).begins_with("bowling_ball:") else carried.mass * 2.2
	_load = OWN_WEIGHT + [0, 0, 1, 0, -1][visits % 5] + extra
	sound("bowling_scale_spring", Vector3(0, 0.2, 0), -7.0)
	set_process(true)


func _step_off() -> void:
	if not is_inside_tree():
		return
	_load = 0.0
	sound("bowling_scale_spring", Vector3(0, 0.2, 0), -13.0, 1.15)
	if visits != 3:
		return
	# Once, it weighs whoever was next.
	await get_tree().create_timer(4.0, false).timeout
	if not _station.in_use():
		_load = HERS
		set_process(true)
		sound("bowling_scale_spring", Vector3(0, 0.2, 0), -12.0, 0.95)
		await get_tree().create_timer(5.0, false).timeout
		if not _station.in_use():
			_load = 0.0
			sound("bowling_scale_spring", Vector3(0, 0.2, 0), -16.0, 1.15)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_speed += ((_load - _shown) * 30.0 - _speed * 3.4) * delta
	_shown += _speed * delta
	_turn()
	if absf(_load - _shown) > 0.3 or absf(_speed) > 1.0:
		return
	_shown = _load
	_turn()
	set_process(false)
	if _station.in_use() and not _dropped:
		_dropped = true
		_drop()


func _drop() -> void:
	sound("bowling_card_drop", Vector3(0.05, 1.08, -0.05), -5.0)
	_card = pivot(Vector3(0.05, 1.105, -0.1))
	part(_card_mesh(), Vector3.ZERO, _card)
	_card.rotation.x = 0.3
	var tween := create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(_card, "position", Vector3(0.05, 1.092, -0.045), 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_slot.enabled = true
	_station.say_hint("[Space]  Take your fortune      [Esc]  Step off")


func _take(player: Player) -> void:
	if _card == null:
		return
	_card.queue_free()
	_card = null
	_slot.enabled = false
	var line := FORTUNES[(visits * 7 + 10) % FORTUNES.size()]
	var card := Held.new(&"fortune", "Fortune", Vector3(0.1, 0.004, 0.06))
	card.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.03, -0.085, -0.25))
	part(_card_mesh(), Vector3(0, 0.001, 0), card)
	var print_ := words(line, 0.0078, Vector3(0, 0.0022, -0.002), Color("23211f"), "typed", card)
	print_.rotation.x = -PI / 2.0
	print_.width = 0.084 / print_.pixel_size
	print_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	print_.line_spacing = -8.0
	var weight := words("%d LB" % roundi(OWN_WEIGHT + [0, 0, 1, 0, -1][visits % 5]), 0.0075, Vector3(0.033, 0.0022, 0.022), Color("d4622a"), "bold", card)
	weight.rotation.x = -PI / 2.0
	card.verb = "Read again"
	card.on_use = func(by: Player) -> void: Captions.say(by, line)
	sound("bowling_paper", Vector3(0.05, 1.08, 0), -14.0, 1.3)
	Hands.of(player).take(card)
	Captions.say(self, line)


func _card_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.1, 0.0012, 0.062), 0.0005, Vector3.ZERO, "#f0dfb8 r0.8")
	made.box(Vector3(0.092, 0.0002, 0.0012), Vector3(0, 0.0007, -0.026), "#1d6b6e r0.7")
	made.box(Vector3(0.092, 0.0002, 0.0012), Vector3(0, 0.0007, 0.0275), "#1d6b6e r0.7")
	return made.build()
