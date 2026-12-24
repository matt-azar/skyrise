extends Prop
## The galley's counter: the pantry, the water gun, the sink, the coffee and the oven.
## Along it from the right: pantry, water, sink, drinks, oven. The counters are in the data.

const FOOD := preload("res://game/props/moon/living_food.gd")
const TOP := 0.92
const GUN := Vector3(1.45, 1.3, -0.05)
const SPOUT := Vector3(-1.5, 1.285, 0.02)
const TAP := Vector3(0.0, 1.21, -0.03)
const OVEN := Vector3(-2.42, 1.26, 0.1)
const ORANGE_AT := Vector3(-0.86, TOP, -0.02)
const COFFEE: Array[String] = ["Coffee. It leans up the side of the cup to meet you.", "Strong. Mr. Pokorny's hand on the scoop.", "The last of it won't come down. You drink it like a cat."]
const JUICE: Array[String] = ["It tastes orange. Not of oranges. Orange.", "The powder never did dissolve all the way.", "Sunup! Breakfast of people who are up."]
const COOK_SECONDS := 7.0

var washed := 0
var dirty := 4

var _gun_drops: Array[MoonLivingDrops] = []
var _coffee_drops: MoonLivingDrops
var _tap_drops: MoonLivingDrops
var _coffee_cup: Node3D
var _coffee_level: MeshInstance3D
var _pot: Interactable
var _pour: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _filling := false
var _glow: MeshInstance3D
var _oven_door: Node3D
var _oven_handle: Interactable
var _oven_dial: Interactable
var _knob: Node3D
var _dinner: MeshInstance3D
var _dinner_take: Interactable
var _dinner_cooked := false
var _oven_open := false
var _cooking := false
var _plates: Array[Node3D] = []
var _rack: Array[Node3D] = []
var _sink: Interactable


func _ready() -> void:
	remember()
	_make_pantry()
	_make_gun()
	_make_sink()
	_make_drinks()
	_make_oven()
	_make_doors()
	MoonLivingKit.Squash.parts(self)
	_show_dishes()


func capture() -> Variant:
	return {"dirty": dirty, "washed": washed}


func restore(state: Variant) -> void:
	dirty = clampi(int(state.get("dirty", dirty)), 0, 5)
	washed = clampi(int(state.get("washed", washed)), 0, 5)
	_show_dishes()


# Pantry

func _make_pantry() -> void:
	var foods: Array = FOOD.FOODS.keys()
	for i: int in foods.size():
		var food: String = foods[i]
		var entry: Array = FOOD.FOODS[food]
		var at := Vector3(2.45 + (0.16 if i % 2 == 1 else -0.16), 1.72 - (i / 2) * 0.29, 0.335)
		var drawer := pivot(at)
		rounded(Vector3(0.295, 0.265, 0.03), 0.008, Vector3.ZERO, "#e9ebe5 r0.45", drawer)
		rounded(Vector3(0.12, 0.018, 0.025), 0.007, Vector3(0, -0.075, 0.024), "#d2571e r0.45", drawer)
		box(Vector3(0.2, 0.05, 0.002), Vector3(0, 0.055, 0.016), String(entry[3]) + " r0.7", drawer)
		words(String(entry[0]).to_upper(), 0.0165, Vector3(0, 0.0, 0.0165), Color("23282a"), "sign", drawer)
		var wants := String(entry[2]).to_upper()
		words((wants + " WATER") if not wants.is_empty() else ("OVEN" if food == "dinner" else "AS IT COMES"), 0.0125, Vector3(0, -0.028, 0.0165), Color("a8481c"), "sign_light", drawer)
		MoonLivingKit.Squash.parts(drawer)
		var name_low := String(entry[0]).to_lower().replace("king", "King")
		handle("Take " + ("a " if food == "dinner" else "") + name_low, Vector3(0.29, 0.26, 0.05), at, func(player: Player) -> void:
			sound("drawer_open", at, -12.0, 1.3)
			var out := create_tween()
			out.tween_property(drawer, "position:z", at.z + 0.2, 0.22).set_trans(Tween.TRANS_SINE)
			out.tween_property(drawer, "position:z", at.z, 0.35).set_trans(Tween.TRANS_SINE)
			Hands.of(player).take(FOOD.new(food)))


# Water

func _make_gun() -> void:
	rounded(Vector3(0.62, 0.46, 0.12), 0.03, Vector3(GUN.x, 1.24, -0.265), "#8fa392 r0.5")
	words("WATER", 0.034, Vector3(GUN.x, 1.41, -0.203), Color("22302a"), "sign")
	words("It comes out slowly. Let it.", 0.02, Vector3(GUN.x, 1.045, -0.203), Color("22302a"), "hand")
	for i: int in 2:
		var hot := i == 1
		var x := GUN.x + (0.15 if hot else -0.15)
		var tint := "#d2571e r0.4" if hot else "#dfe2dc r0.35"
		cylinder(0.03, 0.03, Vector3(x, GUN.y, -0.19), "#b4b9bb r0.3 m0.8").rotation.x = PI / 2.0
		tube([Vector3(x, GUN.y, -0.18), Vector3(x, GUN.y + 0.015, -0.1), Vector3(x, GUN.y, GUN.z), Vector3(x, GUN.y - 0.05, GUN.z)], 0.011, "#b4b9bb r0.3 m0.8")
		rounded(Vector3(0.05, 0.022, 0.07), 0.009, Vector3(x, GUN.y + 0.045, -0.13), tint)
		words("HOT" if hot else "COLD", 0.028, Vector3(x, GUN.y + 0.045, -0.2), Color("22302a"), "sign")
		var drops := MoonLivingDrops.new(Color(0.82, 0.88, 0.88, 0.75), Vector3(x, GUN.y - 0.055, GUN.z), TOP - GUN.y + 0.07)
		drops.landed = func() -> void: sound("moon_living_blob", Vector3(x, TOP, 0), -15.0, randf_range(0.85, 1.3))
		add_child(drops)
		_gun_drops.append(drops)
		handle("%s water" % ("Hot" if hot else "Cold"), Vector3(0.18, 0.2, 0.26), Vector3(x, GUN.y, -0.1), func(_player: Player) -> void: _squirt(i))
	# A tray to catch it.
	rounded(Vector3(0.56, 0.012, 0.24), 0.005, Vector3(GUN.x, TOP + 0.006, -0.02), "#b4b9bb r0.3 m0.8")
	for i: int in 6:
		box(Vector3(0.5, 0.003, 0.012), Vector3(GUN.x, TOP + 0.0135, -0.11 + i * 0.036), "#2a2d2e r0.6")


func _squirt(which: int) -> void:
	var drops := _gun_drops[which]
	if drops.pouring:
		return
	drops.pour(true)
	sound("moon_living_hiss", drops.position, -10.0, 0.95 if which == 1 else 1.1)
	var held := Hands.carried(self) as FOOD
	if held != null and held.needs_water():
		held.add_water("hot" if which == 1 else "cold")
		Captions.say(self, "It swells like something waking up. Now knead it.")
	elif held != null and held.kind == FOOD.Kind.POUCH:
		Captions.say(self, "It has had enough water.")
	await get_tree().create_timer(1.3).timeout
	drops.pour(false)


# Sink

func _make_sink() -> void:
	tube([Vector3(0, TOP, -0.24), Vector3(0, 1.2, -0.24), Vector3(0, 1.27, -0.2), Vector3(0, 1.28, -0.11), Vector3(0, 1.25, -0.04), TAP], 0.013, "#b4b9bb r0.25 m0.85")
	cylinder(0.03, 0.02, Vector3(0, TOP + 0.01, -0.24), "#b4b9bb r0.25 m0.85")
	_tap_drops = MoonLivingDrops.new(Color(0.82, 0.88, 0.88, 0.75), TAP, TOP - 0.13 - TAP.y)
	_tap_drops.blob = 0.011
	_tap_drops.spread = 0.007
	_tap_drops.landed = func() -> void: sound("moon_living_blob", Vector3(0, TOP, 0), -14.0, randf_range(0.7, 1.1))
	add_child(_tap_drops)
	for i: int in 5:
		var plate := pivot(Vector3(0.05, TOP - 0.13 + i * 0.014, 0.0))
		lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.095, 0.014), Vector2(0.093, 0.017), Vector2(0.058, 0.005), Vector2(0, 0.004)], Vector3.ZERO, "#e2c98c r0.45" if i % 2 == 0 else "#e9ebe5 r0.4", plate)
		plate.rotation = Vector3(0.05 * (i % 3 - 1), i * 1.3, 0.04 * (i % 2))
		_plates.append(plate)
		var clean := pivot(Vector3(-0.5 - i * 0.032, TOP + 0.105, -0.12))
		lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.095, 0.014), Vector2(0.093, 0.017), Vector2(0.058, 0.005), Vector2(0, 0.004)], Vector3.ZERO, "#e2c98c r0.45" if i % 2 == 0 else "#e9ebe5 r0.4", clean)
		clean.rotation.z = PI / 2.0 + 0.15
		_rack.append(clean)
	for z: float in [-0.2, -0.04]:
		tube([Vector3(-0.45, TOP + 0.035, z), Vector3(-0.7, TOP + 0.035, z)], 0.004, "#b4b9bb r0.3 m0.8")
	for i: int in 7:
		tube([Vector3(-0.46 - i * 0.036, TOP + 0.01, -0.21), Vector3(-0.46 - i * 0.036, TOP + 0.075, -0.2)], 0.003, "#b4b9bb r0.3 m0.8")
	_sink = handle("", Vector3(0.62, 0.5, 0.42), Vector3(0, TOP + 0.12, 0.02), func(player: Player) -> void: _wash(player))


func _show_dishes() -> void:
	for i: int in 5:
		_plates[i].visible = i < dirty
		_rack[i].visible = i < washed
	_sink.prompt = "Wash a plate" if dirty > 0 else "Rinse your hands"


func _wash(player: Player) -> void:
	if _tap_drops.pouring:
		return
	_tap_drops.pour(true)
	sound("moon_living_hiss", TAP, -14.0, 0.7)
	if Hands.has(self, "moon_dish"):
		Hands.of(player).discard()
		sound("clink", Vector3(0, TOP, 0), -10.0)
		Captions.say(self, "Washed, and back with the others.")
	elif dirty > 0:
		dirty -= 1
		washed += 1
		_plates[dirty].hide()
		await get_tree().create_timer(0.9).timeout
		sound("clink", Vector3(-0.55, TOP, 0), -9.0, 1.1)
		_show_dishes()
		if dirty == 0:
			Captions.say(self, "That's the washing up. It was Mr. Lamb's turn.")
	await get_tree().create_timer(0.7).timeout
	_tap_drops.pour(false)


# Coffee and orange drink

func _make_drinks() -> void:
	var x := SPOUT.x
	rounded(Vector3(0.34, 0.5, 0.2), 0.05, Vector3(x, TOP + 0.26, -0.21), "#b4b9bb r0.34 m0.7")
	rounded(Vector3(0.36, 0.08, 0.37), 0.03, Vector3(x, TOP + 0.47, -0.11), "#d2571e r0.45")
	rounded(Vector3(0.3, 0.018, 0.3), 0.007, Vector3(x, TOP + 0.009, -0.02), "#2a2d2e r0.6")
	cylinder(0.02, 0.05, Vector3(x, SPOUT.y + 0.035, SPOUT.z), "#2a2d2e r0.5")
	words("COFFEE", 0.03, Vector3(x, TOP + 0.47, 0.077), Color("f4ead8"), "sign")
	words("NOT AFTER 9 PM", 0.017, Vector3(x, TOP + 0.36, -0.107), Color("22262a"), "typed")
	words("ha", 0.026, Vector3(x + 0.09, TOP + 0.325, -0.107), Color("a03028"), "hand").rotation.z = 0.12
	ball(0.008, Vector3(x - 0.12, TOP + 0.4, -0.108), "#ffb060 g2")
	_coffee_drops = MoonLivingDrops.new(Color("3a2416"), SPOUT, TOP + 0.045 - SPOUT.y)
	_coffee_drops.rate = 34.0
	_coffee_drops.blob = 0.0062
	_coffee_drops.spread = 0.0016
	add_child(_coffee_drops)
	_pour = loop("loop_moon_living_pour", SPOUT, -13.0, 8.0)
	_coffee_cup = pivot(Vector3(x, TOP + 0.018, SPOUT.z))
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.037, 0.085), Vector2(0.039, 0.087), Vector2(0.036, 0.088), Vector2(0.03, 0.01), Vector2(0, 0.008)], Vector3.ZERO, "#e9ebe5 r0.4", _coffee_cup)
	_coffee_level = lathe([Vector2(0.034, 0.0), Vector2(0.02, 0.003), Vector2(0, 0.005)], Vector3(0, 0.012, 0), "#3a2416 r0.12", _coffee_cup)
	_coffee_level.hide()
	_pot = handle("Pour coffee", Vector3(0.36, 0.52, 0.36), Vector3(x, TOP + 0.26, -0.02), func(player: Player) -> void: _on_coffee(player))
	# A stack of cups beside it.
	for i: int in 4:
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.037, 0.085), Vector2(0.039, 0.087), Vector2(0.036, 0.088)], Vector3(x - 0.28, TOP + i * 0.022, -0.14), "#e9ebe5 r0.4")
	# Sunup, the orange powder.
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.064, 0.008), Vector2(0.064, 0.12), Vector2(0.05, 0.14), Vector2(0, 0.14)], ORANGE_AT + Vector3(0, 0, -0.08), "#e8862a r0.35")
	cylinder(0.054, 0.03, ORANGE_AT + Vector3(0, 0.152, -0.08), "#e9ebe5 r0.4")
	box(Vector3(0.088, 0.062, 0.002), ORANGE_AT + Vector3(0, 0.07, -0.0148), "#f2ead2 r0.7")
	words("SUNUP!", 0.026, ORANGE_AT + Vector3(0, 0.078, -0.013), Color("c8441a"), "sign")
	words("orange-type drink", 0.0115, ORANGE_AT + Vector3(0, 0.053, -0.013), Color("22262a"), "sign_light")
	tube([ORANGE_AT + Vector3(0.09, 0.004, 0.0), ORANGE_AT + Vector3(0.16, 0.008, 0.07)], 0.004, "#b4b9bb r0.25 m0.85")
	handle("Stir up some Sunup", Vector3(0.2, 0.24, 0.2), ORANGE_AT + Vector3(0, 0.1, -0.06), func(player: Player) -> void:
		sound("moon_living_stir", ORANGE_AT, -8.0)
		var lines: Array[String] = JUICE
		Hands.of(player).take(FOOD.new("sunup", FOOD.Kind.CUP, "Sunup", "#e88a24", lines)))


func _on_coffee(player: Player) -> void:
	if _filling:
		return
	if _coffee_level.visible:
		_coffee_level.hide()
		_coffee_cup.hide()
		_pot.prompt = "Pour coffee"
		var lines: Array[String] = COFFEE
		Hands.of(player).take(FOOD.new("coffee", FOOD.Kind.CUP, "Coffee", "#3a2416", lines))
		await get_tree().create_timer(1.0).timeout
		_coffee_cup.show()
		return
	_filling = true
	_pot.prompt = "Wait for it"
	_coffee_drops.pour(true)
	_pour.play()
	await get_tree().create_timer(0.6).timeout
	_coffee_level.position.y = 0.012
	_coffee_level.show()
	var fill := create_tween()
	fill.tween_property(_coffee_level, "position:y", 0.074, 4.2)
	await fill.finished
	_coffee_drops.pour(false)
	_pour.stop()
	# It goes on rocking for a while after the last blob.
	var rock := create_tween()
	for i: int in 6:
		rock.tween_property(_coffee_level, "rotation:x", (0.2 if i % 2 == 0 else -0.2) * (1.0 - i / 6.0), 0.28).set_trans(Tween.TRANS_SINE)
	_filling = false
	_pot.prompt = "Take the coffee"


# Oven

func _make_oven() -> void:
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.05, 0.44, 0.4), 0.012, Vector3(OVEN.x + side * 0.245, 1.18, -0.1), "#e9ebe5 r0.45")
	rounded(Vector3(0.54, 0.05, 0.4), 0.012, Vector3(OVEN.x, 1.4, -0.1), "#e9ebe5 r0.45")
	rounded(Vector3(0.54, 0.16, 0.4), 0.012, Vector3(OVEN.x, 1.0, -0.1), "#e9ebe5 r0.45")
	box(Vector3(0.46, 0.32, 0.02), Vector3(OVEN.x, 1.23, -0.28), "#2a2d2e r0.7")
	for i: int in 8:
		tube([Vector3(OVEN.x - 0.21 + i * 0.06, 1.13, -0.26), Vector3(OVEN.x - 0.21 + i * 0.06, 1.13, 0.07)], 0.003, "#b4b9bb r0.3 m0.8")
	_glow = box(Vector3(0.42, 0.008, 0.01), Vector3(OVEN.x, 1.36, -0.24), "#ff6a24 g4")
	_glow.hide()
	_oven_door = pivot(Vector3(OVEN.x, 1.09, 0.11))
	rounded(Vector3(0.44, 0.28, 0.022), 0.01, Vector3(0, 0.14, 0), "#4f6256 r0.5", _oven_door)
	rounded(Vector3(0.28, 0.13, 0.024), 0.01, Vector3(0, 0.12, 0), "#15110e r0.12", _oven_door)
	rounded(Vector3(0.32, 0.02, 0.024), 0.008, Vector3(0, 0.25, 0.026), "#b4b9bb r0.25 m0.85", _oven_door)
	MoonLivingKit.Squash.parts(_oven_door)
	_oven_handle = handle("Open the oven", Vector3(0.44, 0.28, 0.05), Vector3(0, 0.14, 0.005), func(_player: Player) -> void: _open_oven(not _oven_open), _oven_door)
	_knob = pivot(Vector3(OVEN.x + 0.13, 0.99, 0.105))
	cylinder(0.034, 0.026, Vector3.ZERO, "#2a2d2e r0.4", _knob).rotation.x = PI / 2.0
	box(Vector3(0.006, 0.03, 0.004), Vector3(0, 0.015, 0.0145), "#d2571e r0.4", _knob)
	words("OFF      SUPPER", 0.02, Vector3(OVEN.x - 0.05, 0.99, 0.1025), Color("22262a"), "sign")
	_oven_dial = handle("Turn the oven on", Vector3(0.12, 0.11, 0.06), Vector3(OVEN.x + 0.13, 0.99, 0.11), func(_player: Player) -> void: _cook())
	_dinner = part(Blocks.rounded_mesh(Vector3(0.23, 0.02, 0.17), 0.008, "#c9cdd0 r0.25 m0.8"), Vector3(OVEN.x, 1.145, -0.06))
	_dinner.hide()
	_dinner_take = handle("Take the dinner", Vector3(0.3, 0.14, 0.24), Vector3(OVEN.x, 1.2, 0.0), func(player: Player) -> void: _inside(player))
	MoonLivingKit.allow(_dinner_take, false)
	_hum = loop("loop_moon_living_oven", OVEN, -16.0, 7.0)


func _open_oven(on: bool) -> void:
	_oven_open = on
	sound("fridge_open" if on else "fridge_close", OVEN, -14.0, 1.2)
	MoonLivingKit.swing(_oven_door, "x", 1.45 if on else 0.0, 0.5)
	_oven_handle.prompt = "Close the oven" if on else "Open the oven"
	_dinner_take.prompt = "Take the dinner" if _dinner.visible else "Put the dinner in"
	MoonLivingKit.allow(_dinner_take, on)


func _inside(player: Player) -> void:
	if _dinner.visible:
		if _cooking:
			Captions.say(self, "Not yet. It hasn't rung.")
			return
		var dinner := FOOD.new("dinner")
		if _dinner_cooked:
			dinner.cook()
		_dinner.hide()
		Hands.of(player).take(dinner)
	elif Hands.has(self, "moon_food:dinner"):
		_dinner_cooked = (Hands.of(player).item as FOOD).cooked
		Hands.of(player).discard()
		_dinner.show()
		sound("clink", OVEN, -10.0, 0.7)
	else:
		Captions.say(self, "There are frozen dinners in the pantry.")
		return
	_dinner_take.prompt = "Take the dinner" if _dinner.visible else "Put the dinner in"


func _cook() -> void:
	if _cooking:
		return
	_cooking = true
	sound("click", OVEN, -8.0)
	_glow.show()
	_hum.play()
	MoonLivingKit.swing(_knob, "z", -1.9, 0.3)
	var back := create_tween()
	back.tween_interval(0.35)
	back.tween_property(_knob, "rotation:z", 0.0, COOK_SECONDS - 0.4)
	await get_tree().create_timer(COOK_SECONDS).timeout
	_cooking = false
	_glow.hide()
	_hum.stop()
	sound("moon_living_ding", OVEN, -6.0)
	if _dinner.visible and not _oven_open:
		_dinner_cooked = true
	elif _dinner.visible:
		Captions.say(self, "It might do better with the door shut.")


# Below the counter

func _make_doors() -> void:
	var width := 0.694
	for i: int in 7:
		var hinge := pivot(Vector3(-2.78 + i * width, 0.485, 0.315))
		part(Blocks.rounded_mesh(Vector3(width - 0.012, 0.74, 0.022), 0.008, "office80_walnut"), Vector3(width / 2.0, 0, 0), hinge)
		rounded(Vector3(0.02, 0.16, 0.022), 0.007, Vector3(width - 0.05, 0.18, 0.022), "#b4b9bb r0.25 m0.85", hinge)
		var knob := handle("Open the cupboard", Vector3(width - 0.02, 0.74, 0.04), Vector3(width / 2.0, 0, 0), func(_player: Player) -> void: pass, hinge)
		var open := [false]
		knob.used.connect(func(_player: Player) -> void:
			open[0] = not open[0]
			sound("cupboard_open" if open[0] else "cupboard_close", hinge.position, -10.0)
			knob.prompt = "Close the cupboard" if open[0] else "Open the cupboard"
			MoonLivingKit.swing(hinge, "y", -1.85 if open[0] else 0.0, 0.5))
