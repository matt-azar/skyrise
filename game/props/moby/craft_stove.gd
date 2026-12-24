class_name MobyCraftStove
extends Prop
## The cook's caboose: a fire to feed, a kettle that boils, coffee, pea soup, and biscuit
## that has to be knocked on first. The origin is the stove's, facing into the galley.

const DOOR := Vector3(-0.62, 0.47, 0.415)
const KETTLE := Vector3(-0.52, 0.91, 0.02)
const POT := Vector3(-0.22, 0.91, 0.24)
const SOUP := Vector3(0.02, 1.09, -0.02)
const DUFF := Vector3(0.5, 1.09, -0.02)
const BISCUIT := Vector3(1.5, 0.98, 2.83) ## The bowl on the dresser.
const BOILS := 9.0

var cups := 3
var boil := 0.0
var fed := 0.0
var door_open := false
var soup_open := false
var duff_open := false

var _door: Node3D
var _door_handle: Interactable
var _embers: ShaderMaterial
var _embers_mesh: MeshInstance3D
var _kettle: Node3D
var _kettle_handle: Interactable
var _pot: Node3D
var _pot_handle: Interactable
var _lids: Array[Node3D] = []
var _ladle: Interactable
var _lid_handles: Array[Interactable] = []
var _steams: Array[MeshInstance3D] = []
var _on_fire := false
var _sing: AudioStreamPlayer3D
var _fire: AudioStreamPlayer3D
var _bubble: AudioStreamPlayer3D
var _rock := 0.0


func _ready() -> void:
	remember()
	_embers = ShaderMaterial.new()
	_embers.shader = preload("res://game/props/moby/craft_coals.gdshader")
	var bed := BowlingAssembly.new()
	for i: int in 56: # A bank of coals behind the opening, higher in the middle
		var x := fposmod(i * 0.377, 1.0) * 0.27 - 0.135
		bed.ball(Vector3(0.055, 0.045, 0.05), Vector3(x, (0.17 - 4.0 * x * x) * fposmod(i * 0.618, 1.0), 0.052), "#ffffff", Vector3(i * 20, i * 50, 0), 6)
	_embers_mesh = part(bed.build(), Vector3(-0.45, 0.36, 0.36))
	_embers_mesh.material_override = _embers
	_door = pivot(DOOR)
	var iron := BowlingAssembly.new()
	iron.rounded(Vector3(0.36, 0.28, 0.02), 0.006, Vector3(0.17, 0, 0.01), "#33363a r0.5 m0.65")
	iron.text("PEQUOD", 0.034, Vector3(0.17, 0.06, 0.0215), "#8b8d8a r0.5 m0.6", "serif_bold")
	for i: int in 4:
		iron.box(Vector3(0.05, 0.008, 0.004), Vector3(0.08 + 0.06 * i, -0.06, 0.021), "#ff7a2a g1.2")
	iron.cylinder(0.012, 0.05, Vector3(0.31, 0, 0.035), MobyCraft.BRASS, Vector3(90, 0, 0), 10)
	part(iron.build(), Vector3.ZERO, _door)
	_door_handle = handle("", Vector3(0.36, 0.3, 0.12), Vector3(-0.45, 0.47, 0.43), _use_door)
	_build_kettle()
	_build_pot()
	_build_coppers()
	handle("Take a biscuit", Vector3(0.36, 0.22, 0.36), BISCUIT, _take_biscuit)
	handle("Warm your hands", Vector3(0.6, 0.3, 0.15), Vector3(0.35, 0.5, 0.45), func(_player: Player) -> void:
		sound("moby_craft_dull", Vector3(0.35, 0.5, 0.4), -14.0, 1.4)
		Captions.say(self, "Black iron, warm as a horse. The whole ship leans this way in cold weather."))
	_steams = [MobyCraft.steam(self, KETTLE + Vector3(0.17, 0.2, 0), 0.35, 0.8, 0.3), MobyCraft.steam(self, SOUP + Vector3(0, 0.02, 0), 0.4, 0.7, 0.16), MobyCraft.steam(self, POT + Vector3(0, 0.24, 0), 0.16, 0.4, 0.09)]
	_sing = loop("loop_moby_craft_kettle", KETTLE, -12.0, 10.0)
	_fire = loop("loop_moby_craft_fire", Vector3(-0.4, 0.5, 0.2), -17.0, 9.0)
	_bubble = loop("loop_moby_craft_simmer", SOUP, -16.0, 7.0)
	MobyCraft.only_near(self, 11.0, func(near: bool) -> void:
		_fire.playing = near
		_bubble.playing = near)
	_show()


func _build_kettle() -> void:
	_kettle = pivot(KETTLE)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.13, 0.02), Vector2(0.125, 0.09), Vector2(0.08, 0.15), Vector2(0.055, 0.16), Vector2(0.055, 0.166), Vector2(0.02, 0.18), Vector2(0.012, 0.195), Vector2(0.016, 0.205), Vector2(0, 0.21)], Vector3.ZERO, MobyCraft.COPPER, Vector3.ZERO, 26)
	made.tube([Vector3(0.11, 0.06, 0), Vector3(0.155, 0.09, 0), Vector3(0.175, 0.15, 0), Vector3(0.2, 0.17, 0)], 0.014, MobyCraft.COPPER, 9)
	made.tube([Vector3(-0.075, 0.14, 0), Vector3(-0.085, 0.24, 0), Vector3(0, 0.285, 0), Vector3(0.085, 0.24, 0), Vector3(0.075, 0.14, 0)], 0.007, MobyCraft.IRON, 7)
	part(made.build(), Vector3.ZERO, _kettle)
	_kettle_handle = handle("", Vector3(0.36, 0.3, 0.28), KETTLE + Vector3(0.02, 0.15, 0), _use_kettle)


func _build_pot() -> void:
	_pot = pivot(POT)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.01), Vector2(0.055, 0.19), Vector2(0.058, 0.195), Vector2(0.03, 0.215), Vector2(0.008, 0.225), Vector2(0.011, 0.24), Vector2(0, 0.244)], Vector3.ZERO, "#2f4a5c r0.35", Vector3.ZERO, 22)
	made.tube([Vector3(0, 0.05, 0.07), Vector3(0, 0.1, 0.105), Vector3(0, 0.17, 0.125)], 0.011, "#2f4a5c r0.35", 8)
	made.tube([Vector3(0, 0.18, -0.055), Vector3(0, 0.18, -0.11), Vector3(0, 0.1, -0.115), Vector3(0, 0.05, -0.072)], 0.007, "#2f4a5c r0.35", 7)
	for i: int in 5: # Chips in the enamel
		made.ball(Vector3(0.014, 0.011, 0.004), Vector3(sin(i * 1.9) * 0.0745, 0.02 + 0.008 * i, cos(i * 1.9) * 0.0745), "#1a1b1c r0.7", Vector3(0, rad_to_deg(i * 1.9), 0), 6)
	part(made.build(), Vector3.ZERO, _pot)
	_pot.rotation.y = 0.5
	_pot_handle = handle("", Vector3(0.22, 0.28, 0.26), POT + Vector3(0, 0.13, 0), _use_pot)


func _build_coppers() -> void:
	for i: int in 2:
		var at := SOUP if i == 0 else DUFF
		part(Shapes.lathe(PackedVector2Array([Vector2(0.174, 0), Vector2(0, 0.0001)]), Blocks.material("#66702c r0.45" if i == 0 else "#5d3f28 r0.4"), 24), at + Vector3(0, -0.055, 0))
		var lid := pivot(at + Vector3(0, 0.002, -0.19))
		var made := BowlingAssembly.new()
		made.lathe([Vector2(0.196, 0), Vector2(0.2, 0.008), Vector2(0.06, 0.03), Vector2(0, 0.034)], Vector3(0, 0, 0.19), MobyCraft.COPPER, Vector3.ZERO, 26)
		made.tube([Vector3(-0.04, 0.025, 0.19), Vector3(-0.03, 0.065, 0.19), Vector3(0.03, 0.065, 0.19), Vector3(0.04, 0.025, 0.19)], 0.006, MobyCraft.IRON, 6)
		part(made.build(), Vector3.ZERO, lid)
		_lids.append(lid)
		_lid_handles.append(handle("", Vector3(0.38, 0.14, 0.26), at + Vector3(0, 0.08, -0.12), _use_lid.bind(i)))
	var duff := BowlingAssembly.new() # A pudding in its cloth, tied at the neck
	duff.lathe([Vector2(0, 0), Vector2(0.09, 0.02), Vector2(0.125, 0.08), Vector2(0.09, 0.14), Vector2(0.02, 0.16), Vector2(0.03, 0.19), Vector2(0, 0.17)], DUFF + Vector3(0, -0.17, 0), "#a4947a r0.9", Vector3.ZERO, 16)
	part(duff.build(), Vector3.ZERO)
	_ladle = handle("Ladle out some soup", Vector3(0.36, 0.12, 0.22), SOUP + Vector3(0, 0.02, 0.12), _take_soup)


func _process(delta: float) -> void:
	fed = maxf(fed - delta / 40.0, 0.0)
	_rock += delta
	_embers.set_shader_parameter(&"blast", 0.25 + 0.5 * fed + 0.06 * sin(_rock * 5.0))
	if _on_fire:
		boil = minf(boil + delta / BOILS * (1.0 + fed * 0.7), 1.0)
		_sing.volume_db = linear_to_db(clampf(boil * boil, 0.001, 1.0)) - 10.0
		_sing.pitch_scale = 0.75 + 0.3 * boil
		if boil >= 1.0:
			_kettle.position = KETTLE + Vector3(0, absf(sin(_rock * 31.0)) * 0.002, 0)
			if not _steams[0].visible:
				_show()
	elif boil > 0.0:
		boil = maxf(boil - delta / 90.0, 0.0)


func _use_door(_player: Player) -> void:
	door_open = not door_open
	sound("moby_craft_door", DOOR, -7.0, 1.1 if door_open else 0.9)
	if door_open:
		fed = 1.0
		sound("moby_craft_coal", DOOR, -8.0)
	_embers_mesh.show()
	var swing := create_tween()
	swing.tween_property(_door, "rotation:y", -1.9 if door_open else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	swing.tween_callback(func() -> void: _embers_mesh.visible = door_open)
	_show(false)


func _use_kettle(_player: Player) -> void:
	if not _on_fire:
		_on_fire = true
		sound("moby_craft_door", KETTLE, -14.0, 1.6)
		_sing.play()
		Captions.say(self, "On the hot side. It won't be long.", 2.5)
	elif boil < 1.0:
		Captions.say(self, "Not yet. It is only singing.", 2.0)
	else:
		_on_fire = false
		boil = 0.4
		cups = 4
		_sing.stop()
		sound("moby_craft_pour", POT, -5.0, 1.1)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_kettle, "position", POT + Vector3(-0.2, 0.22, -0.02), 0.35)
		tween.parallel().tween_property(_kettle, "rotation:z", -0.55, 0.35)
		tween.tween_interval(1.1)
		tween.tween_property(_kettle, "position", KETTLE, 0.4)
		tween.parallel().tween_property(_kettle, "rotation:z", 0.0, 0.3)
		Captions.say(self, "Poured on the grounds. Four mugs, if nobody is greedy.", 3.0)
	_show()


func _use_pot(player: Player) -> void:
	if cups <= 0:
		Captions.say(self, "Nothing but grounds. Boil the kettle.")
		return
	cups -= 1
	sound("moby_craft_pour", POT, -9.0, 1.4)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pot, "rotation:x", 0.6, 0.25)
	tween.tween_property(_pot, "rotation:x", 0.0, 0.4).set_delay(0.5)
	Hands.of(player).take(coffee())
	_show()


static func coffee() -> Held:
	var made := MobyCraft.held(&"craft_coffee", "Mug of coffee", MobyCraft.mug_mesh(), Transform3D(Basis.from_euler(Vector3(0.1, -0.5, 0)), Vector3(0.17, -0.24, -0.42)))
	var drink := MeshInstance3D.new()
	drink.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.0335, 0), Vector2(0, 0.0001)]), Blocks.material("#1c0f08 r0.12"), 18)
	drink.position.y = 0.078
	made.add_child(drink)
	return MobyCraft.eaten(made, "Drink", 4, "moby_craft_sip", func(left: int) -> void:
		drink.position.y = 0.012 + 0.0165 * left
		drink.visible = left > 0, "Hot, black, and gritty at the bottom. It would hold a spoon upright.")


func _use_lid(_player: Player, which: int) -> void:
	var open := not (soup_open if which == 0 else duff_open)
	if which == 0:
		soup_open = open
	else:
		duff_open = open
		if open:
			Captions.say(self, "Plum duff, boiling in its cloth. It is for Sunday, and it is not Sunday.", 3.5)
	sound("moby_craft_lid", SOUP if which == 0 else DUFF, -6.0, 1.0 if open else 0.85)
	create_tween().tween_property(_lids[which], "rotation:x", -1.45 if open else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_show(false)


func _take_soup(player: Player) -> void:
	sound("moby_craft_pour", SOUP, -9.0, 0.8)
	var bowl := BowlingAssembly.new()
	bowl.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.075, 0.045), Vector2(0.07, 0.045), Vector2(0.042, 0.008), Vector2(0, 0.008)], Vector3.ZERO, MobyCraft.OAK, Vector3.ZERO, 20)
	var made := MobyCraft.held(&"craft_soup", "Bowl of pea soup", bowl.build(), Transform3D(Basis.from_euler(Vector3(0.15, 0, 0)), Vector3(0.15, -0.26, -0.42)))
	var soup := MeshInstance3D.new()
	soup.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0, 0.0001)]), Blocks.material("#66702c r0.45"), 20)
	soup.position.y = 0.038
	made.add_child(soup)
	Hands.of(player).take(MobyCraft.eaten(made, "Eat", 4, "moby_craft_sip", func(left: int) -> void:
		soup.position.y = 0.01 + 0.007 * left
		soup.scale = Vector3(0.68 + 0.08 * left, 1, 0.68 + 0.08 * left)
		soup.visible = left > 0, "Thick enough to caulk with. It is very good."))


func _take_biscuit(player: Player) -> void:
	sound("moby_craft_set", BISCUIT, -10.0, 1.2)
	Hands.of(player).take(biscuit())


## Hard bread. It gets knocked on before the first bite, so that whatever lives there can move out.
static func biscuit() -> Held:
	var bread := BowlingAssembly.new()
	bread.lathe([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.05, 0.006), Vector2(0.047, 0.016), Vector2(0, 0.018)], Vector3.ZERO, "#b79a68 r0.9", Vector3.ZERO, 20)
	for i: int in 13:
		var spot := Vector2.from_angle(i * 2.4) * 0.011 * sqrt(i)
		bread.cylinder(0.0014, 0.002, Vector3(spot.x, 0.0178, spot.y), "#5c4526 r0.9", Vector3.ZERO, 5)
	var made := MobyCraft.held(&"craft_biscuit", "Ship's biscuit", bread.build(), Transform3D(Basis.from_euler(Vector3(1.0, 0.2, 0)), Vector3(0.13, -0.17, -0.36)))
	made.mass = 0.08
	made.verb = "Knock"
	made.data["gone"] = true
	made.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "moby_craft_knock", Vector3(0.1, -0.15, -0.36), -8.0, 1.7)
		Captions.say(player, "Knock, knock. Whoever lived there has been asked to leave.", 3.0)
		var body := made.get_node(^"Body") as Node3D
		MobyCraft.eaten(made, "Bite", 4, "moby_craft_crunch", func(left: int) -> void: body.scale = Vector3(0.35 + 0.16 * left, 1, 1), "Baked in Nantucket, some time ago.")
		Hands.of(player).describe()
	return made


func capture() -> Dictionary:
	return {"cups": cups, "door": door_open, "soup": soup_open, "duff": duff_open}


func restore(state: Dictionary) -> void:
	cups = int(state.get("cups", cups))
	door_open = bool(state.get("door", false))
	soup_open = bool(state.get("soup", false))
	duff_open = bool(state.get("duff", false))
	_show()


func _show(pose := true) -> void:
	if pose:
		_embers_mesh.visible = door_open
		_door.rotation.y = -1.9 if door_open else 0.0
		_lids[0].rotation.x = -1.45 if soup_open else 0.0
		_lids[1].rotation.x = -1.45 if duff_open else 0.0
	_door_handle.prompt = "Close the fire door" if door_open else "Feed the fire"
	_kettle_handle.prompt = "Put the kettle on" if not _on_fire else ("Pour it on the coffee" if boil >= 1.0 else "Wait for the kettle")
	_pot_handle.prompt = "Pour a mug of coffee" if cups > 0 else "The coffee pot"
	_lid_handles[0].prompt = "Cover the soup" if soup_open else "Lift the lid"
	_lid_handles[1].prompt = "Cover the duff" if duff_open else "Lift the lid"
	_ladle.enabled = soup_open
	_ladle.collision_layer = Interactable.LAYER if soup_open else 0
	_steams[0].visible = _on_fire and boil >= 1.0
	_steams[1].visible = soup_open
	_steams[2].visible = cups > 0
