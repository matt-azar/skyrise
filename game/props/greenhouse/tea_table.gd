class_name GreenhouseTeaTable
extends GreenhouseLiving
## A cart with everything for tea: fill the kettle, light the burner, put leaves
## in the pot, pour, wait, and drink. There are two cups. One is yours.

const TOP := 0.82
const BOIL := 14.0
const STEEP := 12.0
const SERVES := 3
const CAN := &"greenhouse_can"
const KETTLE := Vector3(-0.3, TOP + 0.155, -0.06)
const POT := Vector3(0.02, TOP, -0.06)
const JUG := Vector3(-0.41, TOP, 0.16)
const YOURS := Vector3(0.22, TOP, 0.12)
const OTHER := Vector3(0.38, TOP, -0.12)
const WARM: Array[String] = ["It is warm.", "Still warm. Nobody has come for it.", "Warm. A little has been drunk since last time.", "Warm, as if someone just set it down."]

var water := false
## 0 is cold and 1 is boiling.
var heat := 0.0
var lit := false
var leaves := ""
## How many cups the pot still holds.
var brewed := 0
var steeped := 0.0
## The cup on the table: is it there, and what is in it.
var has_cup := true
var cup_kind := ""
var cup_sips := 0
var cup_weak := false

var _busy := false
var _kettle: Node3D
var _pot: Node3D
var _jug: Node3D
var _cup: Node3D
var _flame: Node3D
var _light: OmniLight3D
var _stream: MeshInstance3D
var _boiling: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _spout: GPUParticles3D
var _on_kettle: Interactable
var _on_burner: Interactable
var _on_pot: Interactable
var _on_jug: Interactable
var _on_cup: Interactable


func _ready() -> void:
	remember()
	_make_burner()
	_make_kettle()
	_make_pot()
	_make_jug()
	for at: Vector3 in [YOURS, OTHER]:
		lathe([Vector2(0, 0.004), Vector2(0.03, 0.004), Vector2(0.066, 0.012), Vector2(0.067, 0.015), Vector2(0.032, 0.008), Vector2(0, 0.008)], at, "#f1ece0 r0.2")
		box(Vector3(0.085, 0.002, 0.012), at + Vector3(0.0, 0.0165, 0.05), "#c9ccc8 r0.25 m0.9").rotation.y = 0.25
	_cup = pivot(YOURS + Vector3(0, 0.008, 0))
	_on_cup = handle("", Vector3(0.14, 0.12, 0.14), YOURS + Vector3(0, 0.05, 0), _use_cup)
	var visits := Garden.of(self).visits
	var other := GreenhouseTea.cup_model("black", 5 - visits % 3)
	other.position = OTHER + Vector3(0, 0.008, 0)
	other.rotation.y = 2.4
	add_child(other)
	handle("Touch the other cup", Vector3(0.14, 0.12, 0.14), OTHER + Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("greenhouse_tea_clink", OTHER, -16.0, 1.1)
		Captions.say(self, WARM[(Garden.of(self).visits - 1) % WARM.size()]))
	sign_words(Vector3(0.2, TOP + 0.0615, -0.208), 14.0, [["Tea at any hour", 0.027, 0.016], ["Pick your own. Leave the second cup.", 0.0155, -0.019]], Color("1f3d30"))
	_stream = cylinder(0.0035, 0.1, Vector3.ZERO, "#cfe0e4 r0.05 a0.6")
	_stream.visible = false
	_boiling = loop("loop_greenhouse_kettle", KETTLE, -16.0, 9.0)
	_whistle = loop("loop_greenhouse_whistle", KETTLE + Vector3(0, 0.1, 0), -18.0, 18.0)
	every(0.25, _refresh)
	_show_cup()
	_refresh(true)
	set_process(false)


func capture() -> Variant:
	return {"kind": cup_kind if has_cup else "", "sips": cup_sips, "weak": cup_weak}


## Everything is washed and put back between visits. Tea in the cup stays.
func restore(state: Variant) -> void:
	cup_kind = String((state as Dictionary).get("kind", ""))
	cup_sips = int((state as Dictionary).get("sips", 0))
	cup_weak = bool((state as Dictionary).get("weak", false))
	has_cup = true
	_show_cup()
	_refresh(true)


func boils() -> bool:
	return water and heat >= 1.0


func _process(delta: float) -> void:
	if lit and water:
		heat = minf(heat + delta / BOIL, 1.0)
	elif not lit:
		heat = maxf(heat - delta / 90.0, 0.0)
	if brewed > 0:
		steeped += delta
	var bubbling := water and lit and heat > 0.45
	if bubbling != _boiling.playing:
		_boiling.playing = bubbling
	_boiling.volume_db = lerpf(-34.0, -14.0, clampf(heat * 1.8 - 0.8, 0.0, 1.0))
	var whistling := lit and boils()
	if whistling != _whistle.playing:
		_whistle.playing = whistling
		_whistle.volume_db = -30.0
	_whistle.volume_db = move_toward(_whistle.volume_db, -13.0, delta * 9.0)
	_spout.emitting = water and heat > 0.8
	_flame.scale.y = 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.013) + 0.07 * sin(Time.get_ticks_msec() * 0.031)
	if not lit and heat <= 0.0 and (brewed == 0 or steeped > STEEP):
		set_process(false)


## Prompts follow what is in the pot and in the player's hand.
func _refresh(always := false) -> void:
	if not always and away() > 3.5:
		return
	var held := Hands.carried(self)
	var can := _full_can(held)
	if not water:
		_on_kettle.prompt = "Fill the kettle from the can" if can else "Fill the kettle"
	elif heat > 0.8 and not leaves.is_empty() and brewed == 0:
		_on_kettle.prompt = "Pour over the leaves"
	else:
		_on_kettle.prompt = "Feel the kettle"
	_on_jug.prompt = "Fill the kettle" if not water else "Look in the jug"
	_on_burner.prompt = "Put out the burner" if lit else "Light the burner"
	if brewed > 0:
		_on_pot.prompt = "Pour a cup" if steeped >= STEEP else "Pour a cup early"
	elif GreenhouseTea.is_tea(held):
		_on_pot.prompt = ("Put in the " if leaves.is_empty() else "Use the ") + held.title.to_lower() + ("" if leaves.is_empty() else " instead")
	else:
		_on_pot.prompt = "Look in the pot"
	if not has_cup:
		_on_cup.prompt = "Put down the cup"
		_on_cup.enabled = GreenhouseTea.is_cup(held)
	else:
		_on_cup.enabled = true
		_on_cup.prompt = "Take the cup" if cup_kind.is_empty() else "Take the cup of " + String(GreenhouseTea.KINDS[cup_kind].tea).trim_prefix("the ")


func _use_kettle(_player: Player) -> void:
	if _busy:
		return
	var held := Hands.carried(self)
	if not water:
		if _full_can(held):
			held.data["water"] = maxf(float(held.data.water) - 0.15, 0.0)
			sound("greenhouse_tea_pour", KETTLE, -8.0)
			_fill()
		else:
			_use_jug(null)
	elif heat > 0.8 and not leaves.is_empty() and brewed == 0:
		lit = false
		_show_flame()
		_pour(_kettle, KETTLE, Vector3(-0.165, TOP + 0.285, -0.06), -0.75, Vector3(0.02, TOP + 0.25, -0.06), 0.12, func() -> void:
			water = false
			heat = 0.0
			brewed = SERVES
			steeped = 0.0
			set_process(true))
	elif heat > 0.8:
		Captions.say(self, "Boiling. The pot has no leaves in it yet." if brewed == 0 else "Boiling. There is still tea in the pot.")
	elif lit:
		Captions.say(self, "It is getting there.")
	else:
		Captions.say(self, "Cold. It could use a flame.")


func _full_can(held: Held) -> bool:
	return held != null and held.id == CAN and float(held.data.get("water", 0.0)) > 0.01


func _use_jug(_player: Player) -> void:
	if _busy:
		return
	if water:
		Captions.say(self, "Full to the brim. It was full before you poured, too.")
		return
	_pour(_jug, JUG, Vector3(-0.474, TOP + 0.4, -0.06), -1.2, Vector3(-0.3, TOP + 0.39, -0.06), 0.09, _fill)


func _fill() -> void:
	water = true
	heat = 0.0
	_refresh(true)


func _use_burner(_player: Player) -> void:
	if _busy:
		return
	if not lit and not water:
		Captions.say(self, "The kettle is empty. Water first.")
		return
	lit = not lit
	sound("greenhouse_tea_match" if lit else "click", KETTLE - Vector3(0, 0.1, 0), -10.0)
	_show_flame()
	set_process(true)
	_refresh(true)


func _use_pot(player: Player) -> void:
	if _busy:
		return
	var held := Hands.carried(self)
	if brewed > 0:
		var own := GreenhouseTea.is_cup(held) and String(held.data.kind).is_empty()
		if not own and (not has_cup or not cup_kind.is_empty()):
			Captions.say(self, "Your cup is still full." if has_cup else "There is no empty cup for it.")
			return
		var weak := steeped < STEEP
		_pour(_pot, POT, Vector3(0.057, TOP + 0.17, 0.12), -0.7, Vector3(0.22, TOP + 0.16, 0.12), 0.13, func() -> void:
			var kind := leaves
			if own and is_instance_valid(held) and Hands.carried(self) == held:
				GreenhouseTea.fill(held, kind, GreenhouseTea.SIPS, weak)
				Hands.of(player).describe()
			else:
				cup_kind = kind
				cup_sips = GreenhouseTea.SIPS
				cup_weak = weak
				_show_cup()
			brewed -= 1
			if brewed == 0:
				leaves = "")
	elif GreenhouseTea.is_tea(held):
		leaves = String(held.id).get_slice(":", 1)
		Hands.of(player).discard()
		sound("greenhouse_tea_clink", POT, -14.0, 0.8)
		var lid := _pot.get_child(1) as Node3D
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(lid, "position:y", 0.2, 0.2)
		tween.tween_property(lid, "position:y", 0.128, 0.25).set_delay(0.3)
		_refresh(true)
	elif leaves.is_empty():
		Captions.say(self, "Clean and dry. The bushes are for picking.")
	else:
		Captions.say(self, "%s, waiting for hot water." % GreenhouseTea.KINDS[leaves].leaves)


func _use_cup(player: Player) -> void:
	if _busy:
		return
	var hands := Hands.of(player)
	sound("greenhouse_tea_clink", YOURS, -12.0)
	if has_cup:
		has_cup = false
		hands.take(GreenhouseTea.cup(cup_kind, cup_sips, cup_weak))
		fact("greenhouse_tea_cup")
	elif GreenhouseTea.is_cup(hands.item):
		cup_kind = hands.item.data.kind
		cup_sips = int(hands.item.data.sips)
		cup_weak = bool(hands.item.data.weak)
		has_cup = true
		hands.discard()
	_show_cup()
	_refresh(true)


func _show_cup() -> void:
	for old: Node in _cup.get_children():
		old.queue_free()
	if has_cup:
		_cup.add_child(GreenhouseTea.cup_model(cup_kind, cup_sips))


func _show_flame() -> void:
	_flame.visible = lit
	_light.visible = lit


## Lifts something, tips it, lets it run and sets it back.
func _pour(vessel: Node3D, home: Vector3, over: Vector3, tilt: float, from: Vector3, drop: float, done: Callable) -> void:
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(vessel, "position", over + Vector3(0, 0.02, 0), 0.4)
	tween.tween_property(vessel, "rotation:z", tilt, 0.3)
	tween.parallel().tween_property(vessel, "position", over, 0.3)
	tween.tween_callback(func() -> void:
		sound("greenhouse_tea_pour", from, -8.0)
		(_stream.mesh as CylinderMesh).height = drop
		_stream.position = from - Vector3(0, drop / 2.0, 0)
		_stream.visible = true)
	tween.tween_callback(func() -> void: _stream.visible = false).set_delay(1.8)
	tween.tween_callback(done)
	tween.tween_property(vessel, "rotation:z", 0.0, 0.3)
	tween.tween_property(vessel, "position", home, 0.4)
	tween.tween_callback(func() -> void:
		_busy = false
		sound("greenhouse_tea_clink", home, -18.0, 0.6)
		_refresh(true))


func _make_burner() -> void:
	var at := Vector3(KETTLE.x, TOP, KETTLE.z)
	lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.042, 0.012), Vector2(0.036, 0.035), Vector2(0.014, 0.042), Vector2(0.012, 0.055), Vector2(0, 0.055)], at, "#b8924a r0.3 m0.9")
	for i: int in 3:
		var way := Vector3(sin(i * TAU / 3 + 0.5), 0, cos(i * TAU / 3 + 0.5))
		tube([at + way * 0.085, at + way * 0.07 + Vector3(0, 0.08, 0), at + way * 0.055 + Vector3(0, 0.15, 0)], 0.0045, "#22382f r0.5 m0.4")
	part(Shapes.lathe(PackedVector2Array([Vector2(0.066, 0.143), Vector2(0.074, 0.143), Vector2(0.074, 0.15), Vector2(0.066, 0.15), Vector2(0.066, 0.143)]), Blocks.material("#22382f r0.5 m0.4")), at)
	_flame = pivot(at + Vector3(0, 0.054, 0))
	lathe([Vector2(0, 0), Vector2(0.008, 0.008), Vector2(0.0105, 0.02), Vector2(0.006, 0.042), Vector2(0, 0.065)], Vector3.ZERO, "#5f8fff g1.6 a0.55", _flame)
	lathe([Vector2(0, 0.006), Vector2(0.0045, 0.014), Vector2(0.004, 0.028), Vector2(0, 0.045)], Vector3.ZERO, "#ffd9a0 g3", _flame)
	_light = lamp(at + Vector3(0, 0.1, 0.1), Color("ffb060"), 0.35, 1.1)
	rounded(Vector3(0.055, 0.014, 0.035), 0.002, at + Vector3(0.02, 0.007, 0.14), "#a83a2c r0.8")
	box(Vector3(0.045, 0.0005, 0.02), at + Vector3(0.02, 0.0143, 0.14), "#ece6d2 r0.8")
	_on_burner = handle("", Vector3(0.21, 0.14, 0.22), at + Vector3(0, 0.07, 0.04), _use_burner)
	_show_flame()


func _make_kettle() -> void:
	_kettle = pivot(KETTLE)
	var copper := "#b0693c r0.28 m0.9"
	lathe([Vector2(0, 0), Vector2(0.078, 0), Vector2(0.092, 0.012), Vector2(0.096, 0.035), Vector2(0.086, 0.075), Vector2(0.056, 0.102), Vector2(0.046, 0.106), Vector2(0.046, 0.111),
			Vector2(0.03, 0.12), Vector2(0.008, 0.124), Vector2(0, 0.124)], Vector3.ZERO, copper, _kettle)
	ball(0.011, Vector3(0, 0.133, 0), "#4a3120 r0.6", _kettle)
	spout([Vector3(0.07, 0.03, 0), Vector3(0.108, 0.05, 0), Vector3(0.124, 0.088, 0), Vector3(0.148, 0.11, 0)], 0.02, 0.0085, copper, _kettle)
	spout([Vector3(-0.06, 0.098, 0), Vector3(-0.068, 0.15, 0), Vector3(-0.045, 0.19, 0), Vector3(0, 0.205, 0), Vector3(0.045, 0.19, 0), Vector3(0.068, 0.15, 0), Vector3(0.06, 0.098, 0)], 0.0045, 0.0045, "#b8924a r0.3 m0.9", _kettle)
	spout([Vector3(-0.036, 0.195, 0), Vector3(0, 0.205, 0), Vector3(0.036, 0.195, 0)], 0.0085, 0.0085, "#4a3120 r0.6", _kettle)
	_spout = GreenhouseTea.steam(16, 0.1, Vector3(0.155, 0.12, 0), 0.24)
	_spout.emitting = false
	_spout.preprocess = 0.0
	_kettle.add_child(_spout)
	_on_kettle = handle("", Vector3(0.25, 0.22, 0.23), KETTLE + Vector3(0.02, 0.105, 0.0), _use_kettle)
	_on_kettle.set_meta(&"greenhouse_water", func(_player: Player) -> void: # What F does with the watering can.
		if not water and not _busy:
			_fill())


func _make_pot() -> void:
	_pot = pivot(POT)
	var china := "#ece6d2 r0.22"
	var green := "#3f6b5c r0.3"
	lathe([Vector2(0, 0), Vector2(0.044, 0), Vector2(0.046, 0.008), Vector2(0.074, 0.03), Vector2(0.084, 0.06), Vector2(0.074, 0.095), Vector2(0.046, 0.12), Vector2(0.042, 0.128), Vector2(0, 0.128)], Vector3.ZERO, china, _pot)
	var lid := pivot(Vector3(0, 0.128, 0), _pot)
	lathe([Vector2(0.045, 0), Vector2(0.045, 0.004), Vector2(0.03, 0.017), Vector2(0.01, 0.022), Vector2(0, 0.022)], Vector3.ZERO, china, lid)
	ball(0.0095, Vector3(0, 0.029, 0), green, lid)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0835, 0.05), Vector2(0.0852, 0.052), Vector2(0.0848, 0.069), Vector2(0.0828, 0.071)]), Blocks.material(green)), Vector3.ZERO, _pot)
	spout([Vector3(0.066, 0.04, 0), Vector3(0.1, 0.056, 0), Vector3(0.113, 0.086, 0), Vector3(0.134, 0.106, 0)], 0.019, 0.0085, china, _pot)
	spout([Vector3(-0.066, 0.1, 0), Vector3(-0.105, 0.105, 0), Vector3(-0.123, 0.077, 0), Vector3(-0.108, 0.045, 0), Vector3(-0.075, 0.036, 0)], 0.0065, 0.0055, green, _pot)
	_on_pot = handle("", Vector3(0.27, 0.19, 0.19), POT + Vector3(0, 0.09, 0), _use_pot)


func _make_jug() -> void:
	_jug = pivot(JUG)
	lathe([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.056, 0.02), Vector2(0.056, 0.07), Vector2(0.04, 0.115), Vector2(0.046, 0.16), Vector2(0.043, 0.16), Vector2(0.036, 0.115), Vector2(0.05, 0.07), Vector2(0.045, 0.03), Vector2(0, 0.03)],
			Vector3.ZERO, "#ece6d2 r0.35", _jug)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0462, 0.155), Vector2(0.0478, 0.159), Vector2(0.0455, 0.163), Vector2(0.0425, 0.16)]), Blocks.material("#1f3d30 r0.4")), Vector3.ZERO, _jug)
	spout([Vector3(0.03, 0.135, 0), Vector3(0.052, 0.155, 0), Vector3(0.069, 0.163, 0)], 0.014, 0.007, "#ece6d2 r0.35", _jug)
	spout([Vector3(-0.042, 0.145, 0), Vector3(-0.085, 0.14, 0), Vector3(-0.092, 0.09, 0), Vector3(-0.055, 0.05, 0)], 0.006, 0.005, "#1f3d30 r0.4", _jug)
	cylinder(0.044, 0.002, Vector3(0, 0.125, 0), "#9fc0c4 r0.05 a0.7", _jug)
	_on_jug = handle("", Vector3(0.17, 0.18, 0.13), JUG + Vector3(0, 0.09, 0), _use_jug)
