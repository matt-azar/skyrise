extends Prop
## Madame Zora, in her glass case. She breathes when somebody is near, and for a
## visitor she wakes, looks into the ball and drops a card. She notices things.

const NECK := Vector3(0, 1.5, -0.07)
const SLOT := Vector3(-0.24, 0.68, 0.375)
const TURN_SECONDS := 4.6

var asked := 0
var given: Array = []

var _head: Node3D
var _body: Node3D
var _arms: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _ball: MeshInstance3D
var _glow := StandardMaterial3D.new()
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _card: Node3D
var _slot: Interactable
var _text := ""
var _busy := false
var _time := 0.0
var _awake := 0.0
var _blink := 2.0
var _look := Vector2.ZERO

static var _fortunes: Array = []


func _ready() -> void:
	remember()
	_body = pivot(NECK)
	PierStoryModels.add(self, "teller_body", Vector3.ZERO, _body)
	_head = pivot(Vector3.ZERO, _body)
	PierStoryModels.add(self, "teller_face", Vector3.ZERO, _head)
	PierStoryModels.add(self, "teller_scarf", Vector3.ZERO, _head)
	for side: float in [-1.0, 1.0]:
		var eye := pivot(Vector3(side * 0.029, 0.124, 0.074), _head)
		var white := BowlingAssembly.new()
		white.ball(Vector3.ONE * 0.027, Vector3.ZERO, "#e6ddc8 r0.12")
		white.ball(Vector3(0.0125, 0.0125, 0.004), Vector3(0, 0, 0.0122), "#2f5a50 r0.1", Vector3.ZERO, 12)
		white.ball(Vector3(0.006, 0.006, 0.003), Vector3(0, 0, 0.0136), "#0a0a0a r0.05", Vector3.ZERO, 10)
		part(white.build(), Vector3.ZERO, eye)
		_eyes.append(eye)
		var lid := pivot(eye.position, _head)
		var skin := BowlingAssembly.new()
		skin.lathe([Vector2(0.0146, 0), Vector2(0.0132, 0.0062), Vector2(0.0092, 0.0113), Vector2(0.0, 0.0146)], Vector3.ZERO, "#a08a86 r0.5", Vector3.ZERO, 14)
		part(skin.build(), Vector3.ZERO, lid)
		_lids.append(lid)
		var arm := pivot(Vector3(side * 0.215, -0.295, 0.05), _body)
		PierStoryModels.add(self, "teller_arm", Vector3.ZERO, arm).scale.x = -side
		_arms.append(arm)
	_glow.albedo_color = Color("9fc4c0", 0.55)
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.roughness = 0.04
	_glow.emission_enabled = true
	_glow.emission = Color("7fd6c8")
	_glow.emission_energy_multiplier = 0.15
	_ball = part(Shapes.sphere(Vector3.ONE * 0.13, _glow), Vector3(0, 1.082, 0.2))
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = lamp(Vector3(0, 1.62, 0.24), Color("ffd9a0"), 0.3, 1.5)
	var art := BowlingAssembly.new()
	art.text("MADAME ZORA", 0.08, Vector3(0, 2.056, 0.317), "#e2d2aa r0.7", "deco")
	art.text("SHE SEES WHAT YOU DID", 0.044, Vector3(0, 1.91, 0.3825), "#c49a45 r0.5", "sign")
	art.text("PRESS FOR A FORTUNE", 0.03, Vector3(0, 0.79, 0.373), "#e2d2aa r0.7", "sign")
	art.text("CARD", 0.018, SLOT + Vector3(0, 0.055, 0.001), "#2a1c12 r0.6", "sign")
	art.box(Vector3(0.082, 0.01, 0.004), SLOT + Vector3(0, 0.02, 0.0), "#17130f r0.7")
	art.box(Vector3(0.09, 0.006, 0.05), SLOT + Vector3(0, -0.045, 0.02), "#a8874a r0.35 m0.85")
	art.cylinder(0.022, 0.012, Vector3(0.0, 0.69, 0.374), "#a8503f r0.4", Vector3(90, 0, 0), 18)
	art.cylinder(0.03, 0.006, Vector3(0.0, 0.69, 0.372), "#a8874a r0.35 m0.85", Vector3(90, 0, 0), 18)
	part(art.build(), Vector3.ZERO)
	PierStoryModels.fade(_body, 13.0)
	PierBulbs.along(self, PackedVector3Array([Vector3(-0.41, 1.99, 0.33), Vector3(-0.41, 2.13, 0.33), Vector3(0.41, 2.13, 0.33), Vector3(0.41, 1.99, 0.33)]), 0.075, Color("ffbe6e"), 2.0, 0.011)
	_hum = loop("loop_pier_story_teller", Vector3(0, 1.4, 0.1), -12.0, 8.0)
	handle("Ask Madame Zora", Vector3(0.8, 1.2, 0.1), Vector3(0, 1.36, 0.36), _ask).name = "Ask"
	_card = pivot(SLOT + Vector3(0, -0.044, 0.02))
	_card.rotation.x = -0.25
	_slot = handle("Take the card", Vector3(0.18, 0.18, 0.12), SLOT, _take)
	PierStoryModels.allow(_slot, false)
	_pose(0.0)


func capture() -> Variant:
	return {"asked": asked, "given": given, "waiting": _text}


func restore(state: Variant) -> void:
	asked = int(state["asked"])
	given = (state["given"] as Array).map(func(number: float) -> int: return int(number))
	_text = String(state.get("waiting", ""))
	if not _text.is_empty():
		_offer()


func _process(delta: float) -> void:
	if not PierStoryModels.is_near(self, 9.0):
		return
	_pose(delta)


func _pose(delta: float) -> void:
	_time += delta
	_awake = move_toward(_awake, 1.0 if _busy else 0.0, delta * 1.1)
	var breath := sin(_time * 1.5)
	_body.position.y = NECK.y + breath * 0.0028
	_body.scale = Vector3(1.0, 1.0, 1.0 + breath * 0.012)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var wanted := Vector2.ZERO
	if player != null:
		var way := (to_local(player.camera.global_position) - NECK - Vector3(0, 0.12, 0)).normalized()
		wanted = Vector2(clampf(atan2(way.x, way.z), -0.9, 0.9), clampf(asin(way.y), -0.3, 0.4))
	_look = _look.lerp(wanted, 1.0 - exp(-0.9 * delta))
	var work := smoothstep(0.0, 1.0, _awake)
	_head.rotation = Vector3(lerpf(0.06 - _look.y * 0.4, 0.42 + sin(_time * 2.1) * 0.06, work), lerpf(_look.x * 0.55, sin(_time * 1.3) * 0.22, work), sin(_time * 0.6) * 0.03)
	for i: int in 2:
		_eyes[i].rotation = Vector3(-_look.y * 0.5 * (1.0 - work) + 0.25 * work, clampf(wanted.x - _head.rotation.y, -0.45, 0.45) * (1.0 - work), 0)
		var side := i * 2.0 - 1.0
		_arms[i].rotation = Vector3(0.42 + 0.09 * work * sin(_time * 3.1 + i * PI) + breath * 0.006, -side * (0.22 + 0.3 * work * (0.5 + 0.5 * sin(_time * 2.3 + i * 1.2))), 0)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 6.0)
	var shut := clampf(1.0 - absf(_blink + 0.065) / 0.065, 0.0, 1.0) if _blink < 0.0 else 0.0
	for lid: Node3D in _lids:
		lid.rotation.x = lerpf(-0.45 + 0.35 * work, 1.05, shut)
	_glow.emission_energy_multiplier = 0.15 + work * (1.6 + 0.7 * sin(_time * 7.0))
	_light.light_energy = 0.3 + 0.55 * work + 0.15 * work * sin(_time * 11.0)


func _ask(player: Player) -> void:
	if _busy:
		return
	if not _text.is_empty():
		Captions.say(self, "Your card is waiting.")
		return
	_busy = true
	sound("pier_story_coin", Vector3(0, 0.69, 0.37), -8.0)
	_hum.play()
	await get_tree().create_timer(TURN_SECONDS, false).timeout
	_busy = false
	_hum.stop()
	asked += 1
	_text = choose()
	_offer()
	sound("pier_story_card", SLOT, -3.0)
	fact("pier_fortune")
	if is_instance_valid(player):
		Captions.say(self, "She has finished. A card drops.")


func _offer() -> void:
	for old: Node in _card.get_children():
		old.queue_free()
	_card.add_child(PierStoryFortuneCard.face(_text))
	PierStoryModels.allow(_slot, true)


func _take(player: Player) -> void:
	if _text.is_empty():
		return
	Hands.of(player).take(PierStoryFortuneCard.new(_text))
	Captions.say(self, _text, 7.0)
	_text = ""
	for old: Node in _card.get_children():
		old.queue_free()
	PierStoryModels.allow(_slot, false)


## A fortune not given lately. What the player has done here comes up more often.
func choose() -> String:
	if _fortunes.is_empty():
		_fortunes = Building.read_json("res://data/pier_story.json")["fortunes"]
	var plain: Array[int] = []
	var pointed: Array[int] = []
	for i: int in _fortunes.size():
		var need := String((_fortunes[i] as Dictionary).get("if", ""))
		if need == "asked:%d" % asked:
			given.append(i)
			return _fortunes[i]["text"]
		if given.has(i):
			continue
		if need.is_empty():
			plain.append(i)
		elif is_true(need):
			pointed.append(i)
	var from := pointed if not pointed.is_empty() and (plain.is_empty() or asked % 2 == 0) else plain
	if from.is_empty():
		given.clear()
		return choose()
	var pick: int = from.pick_random()
	given.append(pick)
	return _fortunes[pick]["text"]


func is_true(need: String) -> bool:
	var pier := Pier.of(self)
	if pier == null:
		return false
	var about := need.get_slice(":", 1)
	var ridden := (pier.memory.get("rides", {}) as Dictionary).size()
	match need.get_slice(":", 0):
		"ridden":
			return pier.has_ridden(about)
		"none":
			return ridden == 0
		"all":
			return ridden >= Pier.CARD.size()
		"tickets":
			return pier.tickets() >= int(about)
		"painted":
			return bool(pier.memory.get("painted", false))
	return false
