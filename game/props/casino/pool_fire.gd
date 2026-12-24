extends Prop
## The fire pit, with a tin of marshmallows on its rim. Toast one for as long as you dare.

const STAGES: Array[Array] = [["Marshmallow", "#fbf6ea r0.8", "Cold and sweet. It wanted fire."], ["Golden marshmallow", "#e0a45a r0.7", "Crisp outside, and a cloud within."], ["Brown marshmallow", "#8a5228 r0.8", "On the edge of ruin, which is where they're best."], ["Burnt marshmallow", "#1c1512 r0.95", "Charcoal. You eat it anyway."]]

var lit := true

var _flames: Node3D
var _crackle: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	_flames = pivot(Vector3(0, 0.3, 0))
	for i: int in 3:
		var turned := pivot(Vector3.ZERO, _flames)
		turned.rotation.y = PI * i / 3.0
		HotelFlames.lay(turned, Vector3.ZERO, Vector2(0.8, 0.75))
	_crackle = loop("loop_penthouse_terrace_fire", Vector3(0, 0.4, 0), -10.0, 12.0)
	_handle = handle("Put the fire out", Vector3(0.95, 0.5, 0.95), Vector3(0, 0.6, 0), _on_used)
	cylinder(0.075, 0.11, Vector3(0.5, 0.475, 0.28), "#c8452f r0.4")
	cylinder(0.077, 0.012, Vector3(0.5, 0.535, 0.28), "pent_brass")
	words("MALLOWS", 0.024, Vector3(0.5, 0.475, 0.357), Color("ecdcb6"), "round")
	for i: int in 5:
		rounded(Vector3(0.03, 0.026, 0.03), 0.01, Vector3(0.5 + cos(i * 1.3) * 0.04, 0.55, 0.28 + sin(i * 1.3) * 0.04), "#fbf6ea r0.8")
	handle("Take a marshmallow", Vector3(0.24, 0.26, 0.24), Vector3(0.52, 0.56, 0.32), _give)
	remember()
	_show(lit)
	CasinoPoolWet.only_near(self, 14.0)


func _process(_delta: float) -> void:
	if lit and not _crackle.playing:
		_crackle.play()
	set_process(false)


func _show(now: bool) -> void:
	lit = now
	_flames.visible = now
	_handle.prompt = "Use the fire" if now else "Light the fire"
	if not now:
		_crackle.stop()
	set_process(now)


func _on_used(_player: Player) -> void:
	if Hands.has(self, "casino_pool_mallow") and lit:
		_toast(Hands.carried(self))
		return
	_show(not lit)
	sound("casino_pool_gas" if lit else "hotel_snuff", Vector3(0, 0.4, 0), -6.0)


func _give(player: Player) -> void:
	var held := Held.new(&"casino_pool_mallow", STAGES[0][0], Vector3(0.05, 0.05, 0.4))
	held.verb = "Eat"
	held.data = {"stage": 0}
	tube([Vector3(0, 0, 0.25), Vector3(0, 0.02, -0.25)] as Array[Vector3], 0.005, "#c79a52 r0.8", held)
	var sweet := rounded(Vector3(0.045, 0.045, 0.05), 0.016, Vector3(0, 0.02, -0.25), STAGES[0][1], held)
	sweet.name = "Sweet"
	held.on_use = func(by: Player) -> void:
		Captions.say(by, STAGES[int(held.data.stage)][2], 3.5)
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.3), -8.0)
		Hands.of(by).discard()
	Hands.of(player).take(held)
	sound("casino_pool_mug", Vector3(0.5, 0.5, 0.3), -14.0, 1.4)
	if lit:
		player.hint_changed.emit("Hold it over the fire")


func _toast(held: Held) -> void:
	var stage := mini(int(held.data.stage) + 1, STAGES.size() - 1)
	if stage == int(held.data.stage):
		Captions.say(self, "It can't get any more burnt.", 2.5)
		return
	held.data.stage = stage
	held.title = STAGES[stage][0]
	(held.get_node(^"Sweet") as MeshInstance3D).material_override = Blocks.material(STAGES[stage][1])
	sound("casino_pool_sizzle", Vector3(0, 0.6, 0), -8.0, 0.9 + stage * 0.08)
	Captions.say(self, ["", "Golden.", "Brown. Stop there.", "It's on fire. It was on fire."][stage], 2.5)
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).describe()


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("lit", lit)))
