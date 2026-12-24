extends Prop
## The joke counter's working samples. `what` is nuts, buzzer, teeth or button.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const PLEAS: Array[String] = ["DO NOT PRESS", "WE DID ASK", "IT IS ONLY A SIGN", "BUT STILL", "PLEASE", "THIS IS BETWEEN\nYOU AND THE BUTTON", "ONE MORE AND\nWE TELL SOMEONE", "WE TOLD SOMEONE", "THEY SAID IT'S FINE", "PRESS AWAY"]

@export var what := "nuts"

var pressed := 0

var _busy := false
var _open := false
var _moving: Node3D
var _snakes: Array[Node3D] = []
var _handle: Interactable
var _sign: Label3D
var _clack: AudioStreamPlayer3D


func _ready() -> void:
	match what:
		"nuts":
			_make_nuts()
		"buzzer":
			_make_buzzer()
		"teeth":
			_make_teeth()
		"button":
			_make_button()


func _make_nuts() -> void:
	var can := Kit.Join.new()
	can.cylinder(0.05, 0.13, Vector3(0, 0.065, 0), "#d8a83c r0.35")
	can.cylinder(0.0508, 0.06, Vector3(0, 0.07, 0), "#a8282c r0.5")
	can.cylinder(0.046, 0.002, Vector3(0, 0.1305, 0), "#1d1f24 r0.8")
	part(can.done(), Vector3.ZERO)
	words("PREMIUM\nNUTS", 0.02, Vector3(0, 0.07, 0.052), Color("f6ead8"), "bold")
	_moving = pivot(Vector3(0, 0.137, 0))
	cylinder(0.052, 0.014, Vector3.ZERO, "#d8a83c r0.35", _moving)
	for i: int in 3:
		var snake := pivot(Vector3(0, 0.05, 0))
		var body := Kit.Join.new()
		var tint: String = ["#3a9a54 r0.6", "#e8662c r0.6", "#d86c9c r0.6"][i]
		var coil: Array[Vector3] = []
		for k: int in 57:
			coil.append(Vector3(sin(k * 0.8) * 0.018, k * 0.0075, cos(k * 0.8) * 0.018))
		body.tube(coil, 0.0075, tint, 6)
		body.ball(Vector3(0.044, 0.05, 0.044), Vector3(0, 0.44, 0), tint)
		for side: float in [-1.0, 1.0]:
			body.ball(Vector3.ONE * 0.014, Vector3(side * 0.014, 0.452, 0.018), "#fbf6ea r0.4")
			body.ball(Vector3.ONE * 0.007, Vector3(side * 0.014, 0.452, 0.0245), "#101014 r0.3")
		part(body.done(), Vector3.ZERO, snake)
		snake.scale = Vector3(1, 0.12, 1)
		snake.visible = false
		_snakes.append(snake)
	_handle = handle("Open the nuts", Vector3(0.16, 0.2, 0.16), Vector3(0, 0.1, 0), func(_player: Player) -> void: _spring())


func _spring() -> void:
	if _busy:
		return
	_busy = true
	_open = not _open
	if _open:
		sound("mall_magic_sproing", Vector3.ZERO, -4.0)
		var lid := create_tween().set_parallel()
		lid.tween_property(_moving, "position", Vector3(0.17, 0.007, 0.06), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		lid.tween_property(_moving, "rotation:x", TAU, 0.5)
		for i: int in 3:
			var snake := _snakes[i]
			snake.visible = true
			snake.position = Vector3(0, 0.1, 0)
			snake.rotation = Vector3.ZERO
			var land := Vector3(-0.3 + i * 0.12, 0.025, -0.12 + i * 0.1)
			var jump := create_tween()
			jump.tween_property(snake, "scale", Vector3.ONE, 0.1)
			jump.parallel().tween_property(snake, "position", Vector3(land.x * 0.4, 0.75 + i * 0.12, land.z * 0.5), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			jump.tween_property(snake, "position", land, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			jump.parallel().tween_property(snake, "rotation", Vector3(0, i * 0.9 + 0.6, PI / 2.0), 0.4)
			jump.parallel().tween_property(snake, "scale", Vector3(1, 0.6, 1), 0.4)
		_handle.prompt = "Stuff the snakes back in"
	else:
		sound("mall_magic_squeak", Vector3.ZERO, -10.0, 0.7)
		for snake: Node3D in _snakes:
			var back := create_tween()
			back.tween_property(snake, "position", Vector3(0, 0.02, 0), 0.4)
			back.parallel().tween_property(snake, "rotation", Vector3.ZERO, 0.3)
			back.parallel().tween_property(snake, "scale", Vector3(1, 0.12, 1), 0.4)
			back.tween_callback(snake.hide)
		create_tween().tween_property(_moving, "position", Vector3(0, 0.137, 0), 0.5)
		_handle.prompt = "Open the nuts"
	await get_tree().create_timer(0.8, false).timeout
	_busy = false


func _make_buzzer() -> void:
	var stand := Kit.Join.new()
	stand.box(Vector3(0.16, 0.02, 0.16), Vector3(0, 0.01, 0), "walnut")
	stand.cylinder(0.034, 0.1, Vector3(0, 0.07, 0), "#1d1f24 r0.8")
	stand.cylinder(0.037, 0.02, Vector3(0, 0.12, 0), "#f6f2ea r0.8")
	part(stand.done(), Vector3.ZERO)
	_moving = pivot(Vector3(0, 0.15, 0))
	var hand := part(Kit.glove(), Vector3(0, 0.045, 0), _moving)
	hand.rotation = Vector3(PI / 2.0 - 0.35, 0, 0)
	hand.scale = Vector3.ONE * 1.15
	cylinder(0.02, 0.008, Vector3(0, 0.06, 0.03), "chrome", _moving).rotation.x = PI / 2.0 - 0.35
	handle("Shake hands", Vector3(0.18, 0.32, 0.18), Vector3(0, 0.16, 0), func(player: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("mall_magic_buzz", Vector3(0, 0.2, 0), -4.0)
		player.rumble = 0.014
		var tween := create_tween()
		for i: int in 14:
			tween.tween_property(_moving, "rotation:z", 0.13 if i % 2 == 0 else -0.13, 0.045)
		tween.tween_property(_moving, "rotation:z", 0.0, 0.045)
		await tween.finished
		player.rumble = 0.0
		_busy = false
		if randi() % 3 == 0:
			Captions.say(self, "It doesn't let go right away."))


func _make_teeth() -> void:
	_moving = pivot(Vector3.ZERO)
	var base := Kit.Join.new()
	base.rounded(Vector3(0.075, 0.022, 0.06), 0.01, Vector3(0, 0.026, 0), "#d8485a r0.3")
	for side: float in [-1.0, 1.0]:
		base.rounded(Vector3(0.024, 0.014, 0.05), 0.006, Vector3(side * 0.022, 0.007, 0.012), "#f0b040 r0.5")
	for i: int in 6:
		base.rounded(Vector3(0.011, 0.016, 0.008), 0.003, Vector3(-0.029 + i * 0.0116, 0.043, 0.026), "#fbf8f0 r0.2")
	part(base.done(), Vector3.ZERO, _moving)
	var jaw := pivot(Vector3(0, 0.04, -0.028), _moving)
	jaw.name = "Jaw"
	var top := Kit.Join.new()
	top.rounded(Vector3(0.075, 0.02, 0.06), 0.009, Vector3(0, 0.028, 0.028), "#d8485a r0.3")
	for i: int in 6:
		top.rounded(Vector3(0.0112, 0.015, 0.008), 0.003, Vector3(-0.029 + i * 0.0116, 0.013, 0.054), "#fbf8f0 r0.2")
	part(top.done(), Vector3.ZERO, jaw)
	box(Vector3(0.012, 0.02, 0.003), Vector3(0.046, 0.026, 0), "chrome", _moving)
	_clack = loop("loop_mall_magic_teeth", Vector3.ZERO, -10.0, 10.0, _moving)
	handle("Wind up the teeth", Vector3(0.14, 0.12, 0.14), Vector3(0, 0.05, 0), func(_player: Player) -> void: _chatter(jaw), _moving)


func _chatter(jaw: Node3D) -> void:
	if _busy:
		return
	_busy = true
	sound("mall_magic_wind", Vector3.ZERO, -8.0)
	await get_tree().create_timer(0.9, false).timeout
	_clack.play()
	var way := 1.0 if _moving.position.x < 0.1 else -1.0
	var start := _moving.position.x
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		jaw.rotation.x = -absf(sin(t * 37.7)) * 0.5
		_moving.position.x = start + way * t * 0.05
		_moving.position.y = absf(sin(t * 18.8)) * 0.006
		_moving.rotation.y = sin(t * 9.0) * 0.25, 0.0, 5.0, 5.0)
	await tween.finished
	_clack.stop()
	jaw.rotation.x = 0.0
	_moving.position.y = 0.0
	_busy = false


func _make_button() -> void:
	remember()
	box(Vector3(0.2, 0.07, 0.17), Vector3(0, 0.035, 0), "#f0b040 r0.4")
	cylinder(0.055, 0.012, Vector3(0, 0.074, 0.02), "chrome")
	_moving = pivot(Vector3(0, 0.09, 0.02))
	lathe([Vector2(0.045, -0.015), Vector2(0.045, 0.004), Vector2(0.035, 0.014), Vector2(0.0, 0.018)], Vector3.ZERO, "#d02c2c r0.25 g0.25", _moving)
	box(Vector3(0.24, 0.12, 0.008), Vector3(0, 0.17, -0.08), "#1d1f24 r0.6")
	_sign = words(PLEAS[0], 0.026, Vector3(0, 0.17, -0.075), Color("ffe0a0"), "bold")
	handle("Press", Vector3(0.2, 0.14, 0.18), Vector3(0, 0.07, 0.01), func(_player: Player) -> void:
		pressed += 1
		sound("button", Vector3.ZERO, -6.0)
		var tween := create_tween()
		tween.tween_property(_moving, "position:y", 0.08, 0.06)
		tween.tween_property(_moving, "position:y", 0.09, 0.12)
		_sign.text = PLEAS[mini(pressed, PLEAS.size() - 1)] if pressed < 13 else "THANK YOU, THAT'S\n%d" % pressed
		if pressed == PLEAS.size() - 1:
			sound("mall_magic_tada", Vector3.ZERO, -8.0)
			Kit.sparkle(self, Vector3(0, 0.15, 0), Color("ffd27a"), 40, 1.6))


func capture() -> Variant:
	return pressed


func restore(state: Variant) -> void:
	pressed = int(state)
	if _sign != null and pressed > 0:
		_sign.text = PLEAS[mini(pressed, PLEAS.size() - 1)]
