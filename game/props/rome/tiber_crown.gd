class_name RomeTiberCrown
extends Prop
## The dais on the feast of Lupercal. The player is Antony, and offers the coronet three
## times to a gilded chair with nobody in it. It is put by three times, "every time
## gentler than other", and the crowd goes up. Afterwards the coronet is anybody's.

const REST := Vector3(0, 1.335, 0.55) # On its cushion.
const HAND := Vector3(0.10, 1.62, 0.52)
const OFFERED := Vector3(0, 1.72, -0.42)
const BROW := Vector3(0, 1.66, -0.78)
const HINT := "[Space]  Offer it      [Esc]  Keep it to yourself"
const CAPS := 16

var offer: PropStation
var throne: Seat
## Times it has been put by, ever.
var refusals := 0
var busy := false

var _crown: Node3D
var _take: Interactable
var _voice: Voice
var _stool: Node3D
var _mantle: Node3D
var _tween: Tween
var _caps: Array[Dictionary] = []
var _taken := false
var _attempt := 0


func _ready() -> void:
	offer = station("Offer Caesar the crown", HINT, Vector3(0.6, 0.85, 0.45), Vector3(0, 0.80, 0.55), Vector3(0, 2.03, 1.45), Vector3(0, 1.42, -0.9))
	offer.field_of_view = 62.0
	offer.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			give())
	offer.began.connect(_begin)
	offer.finished.connect(_put_back)
	_crown = pivot(REST)
	var leaves := RomeTiberWreath.leaves(true)
	_crown.add_child(leaves)
	Blocks.light_from_probes(leaves)
	_take = handle("Take the coronet", Vector3(0.34, 0.16, 0.34), REST + Vector3(0, 0.06, 0), _on_take)
	_voice = Voice.add_to(self, Vector3(1.9, 1.6, 1.2))
	throne = Seat.new()
	throne.name = "Throne"
	throne.position = Vector3(0, 0.94, -0.98)
	throne.size = Vector3(0.7, 1.4, 0.6)
	throne.prompt = "Sit in the empty chair"
	add_child(throne)
	throne.used.connect(_on_sat)
	_stool = pivot(Vector3(0, 0.36, -0.42))
	rounded(Vector3(0.44, 0.05, 0.26), 0.02, Vector3(0, 0.14, 0), "#7c1a20 r1", _stool)
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.09, 0.09]:
			cylinder(0.016, 0.12, Vector3(x, 0.06, z), "#b8923f r0.35 m0.9", _stool)
	_mantle = _drape()
	_mantle.visible = false
	for i: int in CAPS:
		var cap := lathe([Vector2(0.095, 0.0), Vector2(0.105, 0.02), Vector2(0.085, 0.09), Vector2(0.03, 0.15), Vector2(0.0, 0.155)], Vector3.ZERO, ["#cfc6b0 r1", "#a89a78 r1", "#8d8f86 r1"][i % 3])
		cap.visible = false
		_caps.append({"cap": cap, "speed": Vector3.ZERO, "wait": 0.0, "down": true})
	set_physics_process(false)
	remember()
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(_on_news)
		rome.restored.connect(func() -> void: _mantle.visible = int(rome.memory.get("day", 14)) == 15)
	_ready_to_take()


func _begin() -> void:
	_taken = false
	_crown.visible = true
	busy = false
	_move(HAND, 0.4)
	var player := offer.player
	if RomeTiberWreath.worn_by(player) != null and RomeTiberWreath.worn_by(player).gilt:
		RomeTiberWreath.worn_by(player).take_off()
	if Hands.has(self, "rome_tiber_crown"):
		Hands.of(player).discard()


func _put_back() -> void:
	if _tween != null:
		_tween.kill()
	busy = false
	_crown.position = REST
	_crown.rotation = Vector3.ZERO
	_ready_to_take()


func _move(to: Vector3, seconds: float, lean := 0.0) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	_tween.tween_property(_crown, ^"position", to, seconds)
	_tween.tween_property(_crown, ^"rotation:x", lean, seconds)


## Holds the crown out. What comes back depends on how often it has been offered.
func give() -> void:
	if busy or not offer.in_use():
		return
	busy = true
	_attempt += 1
	var mine := _attempt
	var turn := refusals % 3
	offer.say_hint("")
	_voice.quiet()
	_move(OFFERED, [0.7, 0.9, 1.1][turn], 0.12)
	await _wait([0.95, 1.75, 1.2][turn])
	if not _still(mine):
		return
	match turn:
		0: # With the back of the hand.
			sound("rome_tiber_gilt", OFFERED, 0.0, 0.9)
			_move(HAND + Vector3(0.16, 0.05, 0.12), 0.2, -0.7)
			await _wait(0.35)
			if _still(mine):
				_move(HAND, 0.5)
		1:
			sound("rome_tiber_gilt", OFFERED, -8.0, 1.0)
			_move(HAND, 0.9, -0.12)
			await _wait(0.6)
		2: # Very loath to lay his fingers off it.
			_move(BROW, 1.6, 0.0)
			await _wait(1.9)
			for i: int in 4:
				if _still(mine):
					sound("rome_tiber_gilt", BROW, -20.0 + i, 1.1)
					_move(BROW + Vector3(randf_range(-0.012, 0.012), 0.012 * (i % 2), 0.02), 0.28, 0.05 * (1 if i % 2 else -1))
				await _wait(0.33)
			if _still(mine):
				_move(HAND, 2.1, 0.0)
			await _wait(1.7)
	if not _still(mine):
		return
	refusals += 1
	_cheer(turn)
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["refusals"] = refusals
		rome.tell(&"refused", {"times": turn + 1})
	await _wait([2.0, 2.4, 3.2][turn])
	if not _still(mine):
		return
	_voice.speak("rome_tiber/casca_%d" % (turn + 1))
	if turn == 2:
		Rome.play(self, "1.2")
		offer.say_hint("[Esc]  Set it down")
		await _voice.said
		if _still(mine):
			_voice.speak("rome_tiber/casca_fell")
			await _wait(1.0)
			_topple(true)
		await _wait(4.0)
	else:
		await _wait(1.2)
	if _still(mine):
		busy = false
		offer.say_hint(["", "[Space]  Offer it again      [Esc]  Keep it to yourself", "[Space]  Offer it a third time      [Esc]  Keep it to yourself"][refusals % 3] if refusals % 3 != 0 else "[Space]  Begin again      [Esc]  Set it down")


## False once the player has put the crown down, however soon they take it up again.
func _still(attempt: int) -> bool:
	return busy and attempt == _attempt


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout


func _cheer(turn: int) -> void:
	sound("rome_tiber_shout_%d" % (turn + 1), Vector3(-2.5, 1.5, 3.0), [-2.0, 0.0, 3.0][turn])
	sound("rome_tiber_shout_%d" % (3 - turn if turn != 1 else 3), Vector3(3.0, 1.5, 4.0), [-14.0, -8.0, -3.0][turn], 0.93)
	var many: int = [0, 5, CAPS][turn]
	for i: int in many:
		var flight := _caps[i]
		var cap := flight.cap as MeshInstance3D
		var side := -1.0 if i % 2 else 1.0
		cap.position = Vector3(side * randf_range(2.9, 3.3), randf_range(0.7, 1.0), randf_range(-0.8, 2.6))
		cap.visible = false
		flight.speed = Vector3(-side * randf_range(0.5, 2.0), randf_range(5.2, 6.4), randf_range(-0.6, 0.9))
		flight.wait = randf_range(0.0, 1.8)
		flight.down = false
	if many > 0:
		set_physics_process(true)


func _physics_process(delta: float) -> void:
	var flying := false
	for flight: Dictionary in _caps:
		if bool(flight.down):
			continue
		flying = true
		flight.wait = float(flight.wait) - delta
		if float(flight.wait) > 0.0:
			continue
		var cap := flight.cap as MeshInstance3D
		cap.visible = true
		var speed := flight.speed as Vector3
		speed.y -= 9.0 * delta
		cap.position += speed * delta
		cap.position.y = minf(cap.position.y, 3.5)
		cap.rotation += Vector3(4.0, 2.0, 3.0) * delta
		var ground := 0.37 if absf(cap.position.x) < 2.75 and cap.position.z < 1.55 and cap.position.z > -1.6 else 0.01
		if cap.position.y < ground and speed.y < 0.0:
			cap.position.y = ground
			cap.rotation = Vector3(0, cap.rotation.y, 0)
			flight.down = true
		flight.speed = speed
	if not flying:
		set_physics_process(false)


func _topple(down: bool) -> void:
	if down:
		sound("rome_tiber_topple", _stool.position)
	var tween := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_parallel()
	tween.tween_property(_stool, ^"rotation", Vector3(1.75, 0.35, 0) if down else Vector3.ZERO, 0.7)
	tween.tween_property(_stool, ^"position", Vector3(0.14, 0.50, -0.12) if down else Vector3(0, 0.36, -0.42), 0.7)


func _ready_to_take() -> void:
	_take.enabled = refusals >= 3
	_take.prompt = "Put the coronet back" if _taken else "Take the coronet"
	_crown.visible = not _taken


func _on_take(player: Player) -> void:
	if _taken:
		var worn := RomeTiberWreath.worn_by(player)
		if worn != null and worn.gilt:
			worn.take_off()
		elif Hands.has(self, "rome_tiber_crown"):
			Hands.of(player).discard()
		_taken = false
	else:
		_taken = true
		Hands.of(player).take(RomeTiberWreath.held(true))
	sound("rome_tiber_gilt", REST, -8.0)
	_ready_to_take()


func _on_sat(player: Player) -> void:
	var worn := RomeTiberWreath.worn_by(player)
	if worn == null or not worn.gilt:
		Captions.say(self, "It is a good chair. It is not worth it.")
		return
	var rome := Rome.of(self)
	if rome != null:
		rome.strike(1.0)
		rome.memory["sat_crowned"] = true
	Captions.say(self, "Nobody shouts.")


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"ides":
		var on := bool(about.get("on", false))
		Rome.of(self).when_unseen(self, Vector3(0, 1.2, -0.9), func() -> void: _mantle.visible = on)


## Caesar's mantle, left over the arm of the chair on the Ides. There are holes in it.
func _drape() -> Node3D:
	var cloth := pivot(Vector3(0.36, 0, -0.92))
	var fold: Array[Vector2] = [Vector2(-0.10, 0.98), Vector2(-0.05, 1.215), Vector2(0.0, 1.235), Vector2(0.05, 1.215), Vector2(0.085, 1.05), Vector2(0.10, 0.72), Vector2(0.15, 0.40),
			Vector2(0.27, 0.372), Vector2(0.27, 0.362), Vector2(0.13, 0.362), Vector2(0.075, 0.72), Vector2(0.06, 1.04), Vector2(0.035, 1.19), Vector2(0.0, 1.21), Vector2(-0.035, 1.19), Vector2(-0.085, 0.97)]
	for i: int in 7: # Hanging in folds
		var strip := part(Shapes.prism(PackedVector2Array(fold), 0.075, Blocks.material("rome_crimson")), Vector3(0.012 * (i % 2), -0.02 * absf(i - 3.0) * 0.4, -0.21 + i * 0.07), cloth)
		strip.rotation.y = 0.10 * (1 if i % 2 else -1)
	for at: Vector3 in [Vector3(0.112, 0.92, -0.10), Vector3(0.117, 0.80, 0.03), Vector3(0.116, 0.86, 0.14)]:
		var hole := ball(0.022, at, "#0c0305 r1", cloth)
		hole.scale = Vector3(0.35, 1.5, 0.55)
	return cloth


func capture() -> Dictionary:
	return {"refusals": refusals}


func restore(state: Dictionary) -> void:
	refusals = int(state.get("refusals", refusals))
	if refusals >= 3:
		_stool.rotation = Vector3(1.75, 0.35, 0)
		_stool.position = Vector3(0.14, 0.50, -0.12)
	_ready_to_take()
