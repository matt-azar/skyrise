extends Prop
## The Great Perhaps, a mechanical head in a glass box. It mumbles, moves its
## jaw and prints a card. It knows the date and the time, and little else.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const FORTUNES: Array[String] = [
	"You will ride an elevator.", "Someone is thinking of you. They have the wrong number.", "A door you opened is still open.",
	"You will find what you lost, and then lose it properly.", "Avoid soup on level fourteen. Or don't.", "You are about to finish reading this card.",
	"A tall dark stranger is a coat rack.", "Your lucky number is 57. It has been called.", "The next hat will be smaller.",
	"Great wealth awaits. It is good at waiting.", "You will be asked to pick a card. It will be that one.", "Count the floors again.",
	"Ask the rabbit.", "Nothing is behind you. It has been there for a while."]

var told := 0

var _head: Node3D
var _jaw: Node3D
var _brows: Node3D
var _gloves: Array[MeshInstance3D] = []
var _orb: MeshInstance3D
var _glow: OmniLight3D
var _card: Node3D
var _take: Interactable
var _voice: Voice
var _busy := false
var _words := ""


func _ready() -> void:
	remember()
	_glow = lamp(Vector3(0, 1.32, 0.12), Color("ffb070"), 0.35, 1.4)
	_head = pivot(Vector3(0, 1.38, -0.04))
	var face := Kit.Join.new()
	var skin := "#e8cfa6 r0.45"
	face.ball(Vector3(0.19, 0.24, 0.2), Vector3(0, 0.05, 0), skin)
	face.ball(Vector3(0.034, 0.055, 0.05), Vector3(0, 0.035, 0.1), "#dcb890 r0.45")
	for side: float in [-1.0, 1.0]:
		face.ball(Vector3.ONE * 0.046, Vector3(side * 0.042, 0.07, 0.077), "#fbf6ea r0.15")
		face.ball(Vector3.ONE * 0.022, Vector3(side * 0.042, 0.07, 0.092), "#0c3a38 r0.1")
		face.ball(Vector3(0.03, 0.05, 0.03), Vector3(side * 0.095, 0.04, 0), skin)
		face.ball(Vector3.ONE * 0.036, Vector3(side * 0.06, 0.02, 0.075), "#e09a80 r0.5")
		for i: int in 5: # The mustache.
			face.ball(Vector3(0.028, 0.024 - i * 0.003, 0.02), Vector3(side * (0.008 + i * 0.015), 0.004 - 0.005 * sin(i * 0.9) + (0.014 if i == 4 else 0.0), 0.102 - i * 0.006), "#241a16 r0.8")
	face.tube([Vector3(-0.1, -0.06, 0), Vector3(-0.09, -0.06, 0.06), Vector3(0, -0.06, 0.09), Vector3(0.09, -0.06, 0.06), Vector3(0.1, -0.06, 0)], 0.004, "#a08050 r0.4 m0.6", 5)
	part(face.done(), Vector3.ZERO, _head)
	var silk := part(Kit.hat("#d86c9c r0.6"), Vector3(0, 0.13, -0.005), _head)
	silk.scale = Vector3.ONE * 1.25
	silk.rotation.x = -0.08
	_brows = pivot(Vector3(0, 0.105, 0.09), _head)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.05, 0.011, 0.012), Vector3(side * 0.042, 0, 0), "#241a16 r0.8", _brows).rotation.z = side * 0.2
	_jaw = pivot(Vector3(0, -0.02, 0.0), _head)
	var chin := Kit.Join.new()
	chin.ball(Vector3(0.12, 0.075, 0.14), Vector3(0, -0.035, 0.03), skin)
	chin.box(Vector3(0.05, 0.012, 0.01), Vector3(0, -0.008, 0.098), "#8a2c30 r0.5")
	part(chin.done(), Vector3.ZERO, _jaw)
	var body := Kit.Join.new()
	body.lathe([Vector2(0.19, 0.0), Vector2(0.2, 0.08), Vector2(0.17, 0.19), Vector2(0.06, 0.25), Vector2(0.045, 0.3), Vector2(0.0, 0.3)], Vector3(0, 1.0, -0.06), "#4a2246 r0.8")
	for side: float in [-1.0, 1.0]:
		body.ball(Vector3(0.07, 0.045, 0.03), Vector3(side * 0.036, 1.235, 0.075), "#a8282c r0.6")
	body.ball(Vector3.ONE * 0.026, Vector3(0, 1.235, 0.085), "#c8383c r0.6")
	part(body.done(), Vector3.ZERO)
	_orb = ball(0.075, Vector3(0, 1.09, 0.17), "#9ff2e6 r0.05 g0.5 a0.75")
	cylinder(0.055, 0.035, Vector3(0, 1.015, 0.17), "brass")
	for side: float in [-1.0, 1.0]:
		var glove := part(Kit.glove(), Vector3(side * 0.13, 1.12, 0.16))
		glove.scale = Vector3(side, 1, 1)
		glove.rotation = Vector3(-0.3, PI + side * 0.7, side * 0.5)
		_gloves.append(glove)
	box(Vector3(0.13, 0.014, 0.012), Vector3(0.2, 0.8, 0.405), "#0c0c10 r0.6")
	_card = pivot(Vector3(0.2, 0.795, 0.4))
	box(Vector3(0.105, 0.0014, 0.075), Vector3(0, 0, 0.02), "#f6ead0 r0.8", _card)
	_card.visible = false
	cylinder(0.034, 0.02, Vector3(-0.2, 0.8, 0.41), "#e8b040 r0.3 g0.35").rotation.x = PI / 2.0
	words("PRESS", 0.018, Vector3(-0.2, 0.8, 0.422), Color("3a1c3c"), "bold")
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0.1), -2.0)
	handle("Ask the Great Perhaps", Vector3(0.5, 0.3, 0.12), Vector3(-0.16, 0.8, 0.42), func(_player: Player) -> void: _tell())
	_take = handle("Take the card", Vector3(0.24, 0.16, 0.18), Vector3(0.2, 0.8, 0.46), func(player: Player) -> void: _give(player))
	_take.enabled = false


func capture() -> Variant:
	return told


func restore(state: Variant) -> void:
	told = int(state)


## What the card says. Some days are easier than others.
func fortune() -> String:
	var now := Time.get_datetime_dict_from_system()
	if told % 4 == 1:
		if int(now.month) == 12 and int(now.day) in [24, 25]:
			return "Tonight someone comes in by the roof. Leave the hatch."
		if int(now.month) == 1 and int(now.day) == 1:
			return "This year will be much like a year."
		if int(now.month) == 10 and int(now.day) == 31:
			return "Somebody in this building is wearing a costume."
		if int(now.hour) < 5:
			return "It is %d:%02d in the morning. You will not go to bed." % [12 if int(now.hour) == 0 else int(now.hour), int(now.minute)]
		return "It is %s. It will be %s again." % [["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][int(now.weekday)], ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][int(now.weekday)]]
	if told % 4 == 3 and Facts.has("device_used:vanishing_cabinet"):
		return "You went into a box and came out of another. Some of you is still deciding."
	return FORTUNES[(told * 5) % FORTUNES.size()]


func _tell() -> void:
	if _busy:
		return
	_busy = true
	_card.visible = false
	_take.enabled = false
	sound("button", Vector3(0, 0.8, 0.4), -8.0)
	sound("mall_magic_fortune", Vector3(0, 1.3, 0), -10.0)
	_words = fortune()
	told += 1
	var lit := create_tween().set_parallel()
	lit.tween_property(_glow, "light_energy", 1.5, 0.5)
	lit.tween_property(_head, "rotation:y", 0.45, 0.7).set_trans(Tween.TRANS_SINE)
	var show := create_tween()
	show.tween_interval(0.8)
	show.tween_property(_head, "rotation:y", -0.4, 0.8).set_trans(Tween.TRANS_SINE)
	show.tween_property(_head, "rotation:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	show.parallel().tween_property(_head, "rotation:x", 0.22, 0.5)
	show.tween_property(_brows, "position:y", 0.125, 0.15)
	var circles := create_tween()
	circles.tween_method(func(t: float) -> void:
		for i: int in 2:
			var side := i * 2.0 - 1.0
			_gloves[i].position = Vector3(side * (0.12 + 0.025 * sin(t * 5.0)), 1.13 + 0.03 * cos(t * 5.0 + i), 0.17 + 0.03 * sin(t * 5.0 + i * 2.0)), 0.0, 5.2, 5.2)
	await get_tree().create_timer(2.2, false).timeout
	_voice.speak("mall_magic/perhaps_%d" % ((told - 1) % 5))
	var talking := create_tween()
	talking.tween_method(func(t: float) -> void: _jaw.rotation.x = absf(sin(t * 13.0)) * 0.22 * (1.0 if _voice.is_speaking() else 0.0), 0.0, 3.0, 3.0)
	await talking.finished
	_jaw.rotation.x = 0.0
	sound("printer", Vector3(0.2, 0.8, 0.4), -14.0, 1.3)
	_card.visible = true
	_card.position.z = 0.36
	create_tween().tween_property(_card, "position:z", 0.43, 0.7)
	create_tween().tween_property(_glow, "light_energy", 0.35, 1.5)
	create_tween().tween_property(_head, "rotation:x", 0.0, 1.0)
	create_tween().tween_property(_brows, "position:y", 0.105, 0.6)
	_take.enabled = true
	_busy = false


func _give(player: Player) -> void:
	_take.enabled = false
	_card.visible = false
	var held := Held.new(&"mall_fortune", "Fortune card", Vector3(0.12, 0.005, 0.08))
	held.data.words = _words
	box(Vector3(0.125, 0.0012, 0.082), Vector3(0, 0.001, 0), "#f6ead0 r0.8", held)
	box(Vector3(0.117, 0.0013, 0.074), Vector3(0, 0.0011, 0), "#a8485a r0.8", held)
	box(Vector3(0.114, 0.0014, 0.071), Vector3(0, 0.0012, 0), "#f6ead0 r0.8", held)
	var top := words("THE GREAT PERHAPS SAYS", 0.0062, Vector3(0, 0.0026, -0.026), Color("a8485a"), "deco", held)
	top.rotation.x = -PI / 2.0
	var line := words(_words, 0.0082, Vector3(0, 0.0026, 0.006), Color("2a2030"), "serif_bold", held)
	line.rotation.x = -PI / 2.0
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.width = 0.102 / line.pixel_size
	held.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0, 0.04)), Vector3(0.07, -0.085, -0.25))
	held.verb = "Read"
	held.on_use = func(_player: Player) -> void: Captions.say(held, String(held.data.words))
	sound("page", Vector3(0.2, 0.8, 0.4), -10.0)
	Hands.of(player).take(held)
	Captions.say(self, _words, 5.0)
