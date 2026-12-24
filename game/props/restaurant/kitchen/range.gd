class_name RestKitchenRange
extends Prop
## The great range, called the piano. Six ovens open, a stock pot has been on since the
## house opened, and there are cloths on the rail.

const TOP := 0.9
const STOCK := Vector3(-1.35, 0.935, -0.34)
const KETTLE := Vector3(1.35, 0.935, -0.34)
## What each oven has in it, front row first, from the left.
const INSIDE: Array[String] = ["Bones, roasting. They have been told it is for a good cause.", "Bread for the staff. Another hour.", "Plates, warming. All of them for one guest.", "Odile's other shoes. Dry, and at a gentle heat.", "Empty, and very hot. It is being saved for something.", "A brick in a towel. For the walk home."]

var open: Array[bool] = [false, false, false, false, false, false]
## Everything that has gone in the stock pot tonight.
var fed := 0
var kettle_lit := false

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _glow: OmniLight3D
var _lid: Node3D
var _stock: Interactable
var _swirl: Node3D
var _busy := false
var _kettle_flame: MeshInstance3D
var _kettle_heat := 0.0
var _kettle_steam: CPUParticles3D
var _knob: Interactable
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for i: int in 6:
		_add_oven(i)
	await FloorManager.breathe(self)
	_add_stock()
	_add_kettle()
	handle("Take a cloth", Vector3(0.32, 0.4, 0.09), Vector3(0.62, 0.68, 0.8), _take_cloth)
	handle("Take a cloth", Vector3(0.32, 0.4, 0.09), Vector3(-0.62, 0.68, -0.8), _take_cloth)
	handle("The hot plate", Vector3(0.6, 0.12, 0.3), Vector3(0.0, 0.97, 0.12), func(_player: Player) -> void:
		sound("restaurant_kitchen_baste", Vector3(0, 0.95, 0.1), -10.0, 1.3)
		Captions.say(self, ["A drop of water dances and is gone. Four seconds. Ready.", "Hot in the middle, kind at the edge. Like most chefs."].pick_random()))
	_glow = lamp(Vector3(0, 0.45, 1.0), Color("ff8c3a"), 0.8, 1.8)
	_glow.hide()
	_hum = loop("loop_restaurant_kitchen_hearth", Vector3(0, 0.8, 0), -16.0, 9.0)
	RestKitchen.rest_when_far(self)
	Blocks.light_from_probes(self)
	_show(true)


func capture() -> Variant:
	return {"open": open, "fed": fed, "kettle": kettle_lit}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	for i: int in 6:
		open[i] = bool((was.get("open", open) as Array)[i])
	fed = int(was.get("fed", 0))
	kettle_lit = bool(was.get("kettle", false))
	_show(true)


# --- Ovens


func _add_oven(i: int) -> void:
	var side := 1.0 if i < 3 else -1.0
	var x := (i % 3 - 1) * 1.185
	var wide := 0.94 if i % 3 == 1 else 0.83
	var frame := pivot(Vector3(x, 0, 0.0))
	frame.rotation.y = 0.0 if side > 0.0 else PI
	_fill_oven(i, pivot(Vector3(0, 0.16, 0.36), frame))
	var door := pivot(Vector3(0, 0.165, 0.685), frame)
	part(RestKitchen.kept("oven_door", func() -> Mesh:
		var parts: Array = [[RestKitchen.block(Vector3(0.93, 0.5, 0.035), "#1d1e21 r0.4 m0.55", 0.01), Vector3(0, 0.255, 0)], [RestKitchen.block(Vector3(0.78, 0.36, 0.012), "#25262a r0.35 m0.6", 0.005), Vector3(0, 0.24, 0.02)],
			[RestKitchen.bar([Vector3(-0.3, 0.45, 0.02), Vector3(-0.3, 0.45, 0.06), Vector3(0.3, 0.45, 0.06), Vector3(0.3, 0.45, 0.02)], 0.011, RestKitchen.BRASS, 8), Vector3.ZERO],
			[RestKitchen.bar([Vector3(-0.32, 0.1, 0.028), Vector3(-0.34, 0.26, 0.028), Vector3(-0.18, 0.37, 0.028), Vector3(0, 0.3, 0.028), Vector3(0.18, 0.37, 0.028), Vector3(0.34, 0.26, 0.028), Vector3(0.32, 0.1, 0.028)], 0.006, RestKitchen.BRASS), Vector3.ZERO]]
		for k: int in 3:
			parts.append([RestKitchen.block(Vector3(0.022, 0.12, 0.008), RestKitchen.BRASS, 0.003), RestKitchen.turn(Vector3(0, 0, -22 * (k - 1)), Vector3(0.024 * (k - 1), 0.2 - 0.008 * absf(k - 1.0), 0.028))])
		return RestKitchen.join(parts)), Vector3.ZERO, door).scale.x = wide / 0.94
	_doors.append(door)
	_handles.append(handle("", Vector3(wide, 0.48, 0.08), Vector3(0, 0.25, 0.02), func(_player: Player) -> void: _swing(i), door))


func _fill_oven(i: int, at: Node3D) -> void:
	box(Vector3(0.8, 0.015, 0.56), Vector3(0, 0.02, 0), "#2a2a2c r0.6 m0.5", at)
	match i:
		0:
			part(RestKitchen.block(Vector3(0.56, 0.05, 0.36), "#3a3b3e r0.5 m0.6", 0.01), Vector3(0, 0.055, 0), at)
			for k: int in 6:
				part(RestKitchen.join([[RestKitchen.bar([Vector3(-0.08, 0, 0), Vector3(0.08, 0, 0)], 0.016, "#b98a58 r0.6"), Vector3.ZERO], [RestKitchen.orb(Vector3(0.05, 0.04, 0.05), "#c79a66 r0.6"), Vector3(-0.09, 0, 0)], [RestKitchen.orb(Vector3(0.05, 0.04, 0.05), "#c79a66 r0.6"), Vector3(0.09, 0, 0)]]), Vector3(-0.15 + 0.15 * (k % 3), 0.1 + 0.02 * (k / 3), -0.08 + 0.15 * int(k / 3.0)), at).rotation.y = k * 1.1
		1:
			for k: int in 3:
				part(RestKitchen.orb(Vector3(0.2, 0.12, 0.3), "#b9783a r0.8", 14), Vector3(-0.25 + 0.25 * k, 0.07, 0), at)
		2:
			for k: int in 12:
				part(RestKitchen.kept("plate", RestKitchenSink.plate_mesh), Vector3(-0.18 if k < 6 else 0.18, 0.03 + 0.02 * (k % 6), 0.05), at)
		3:
			for k: int in 2:
				part(RestKitchen.block(Vector3(0.085, 0.05, 0.25), "#1a1716 r0.3", 0.022), Vector3(-0.06 + 0.12 * k, 0.055, 0.05), at)
				part(RestKitchen.block(Vector3(0.08, 0.08, 0.11), "#1a1716 r0.3", 0.025), Vector3(-0.06 + 0.12 * k, 0.075, -0.02), at)
		5:
			part(RestKitchen.block(Vector3(0.26, 0.1, 0.15), "#e8dfc8 r0.95", 0.03), Vector3(0, 0.08, 0.05), at)
			box(Vector3(0.262, 0.012, 0.152), Vector3(0, 0.1, 0.05), "#2a6166 r0.95", at)


func _swing(i: int) -> void:
	open[i] = not open[i]
	sound("door_open" if open[i] else "door_close", _doors[i].get_parent_node_3d().position + Vector3(0, 0.4, 0.7 if i < 3 else -0.7), -12.0, 0.7)
	if open[i]:
		Captions.say(self, INSIDE[i])
	_show(false)


func _show(at_once: bool) -> void:
	var hot := -1
	for i: int in 6:
		_handles[i].prompt = "Close the oven" if open[i] else "Open the oven"
		var turned := 1.5 if open[i] else 0.0
		if open[i]:
			hot = i
		if at_once:
			_doors[i].rotation.x = turned
		elif not is_equal_approx(_doors[i].rotation.x, turned):
			create_tween().tween_property(_doors[i], "rotation:x", turned, 0.5).set_trans(Tween.TRANS_SINE)
	if _glow != null:
		_glow.visible = hot >= 0
		_glow.position = Vector3((maxi(hot, 0) % 3 - 1) * 1.185, 0.45, 0.95 if hot < 3 else -0.95)
	if _kettle_flame != null:
		_kettle_flame.visible = kettle_lit
		_knob.prompt = "Turn off the kettle" if kettle_lit else "Light under the kettle"


# --- On top


func _add_stock() -> void:
	part(RestKitchen.kept("stock_pot", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.19, 0, 0.198, 0.01, 0.198, 0.34, 0.206, 0.346], RestKitchen.COPPER, 30), Vector3.ZERO], [RestKitchen.turned([0.204, 0.346, 0.19, 0.336, 0.19, 0.01, 0, 0.01], RestKitchen.TIN, 30), Vector3.ZERO],
			[RestKitchen.bar([Vector3(-0.196, 0.24, -0.06), Vector3(-0.25, 0.25, -0.04), Vector3(-0.25, 0.25, 0.04), Vector3(-0.196, 0.24, 0.06)], 0.009, RestKitchen.BRASS), Vector3.ZERO], [RestKitchen.bar([Vector3(0.196, 0.24, -0.06), Vector3(0.25, 0.25, -0.04), Vector3(0.25, 0.25, 0.04), Vector3(0.196, 0.24, 0.06)], 0.009, RestKitchen.BRASS), Vector3.ZERO]])), STOCK)
	var flame := part(RestKitchen.flames(), STOCK - Vector3(0, 0.025, 0))
	flame.scale.y = 0.6
	_swirl = pivot(STOCK + Vector3(0, 0.27, 0))
	cylinder(0.188, 0.004, Vector3.ZERO, "#8a5a28 r0.12", _swirl)
	for i: int in 14:
		part(RestKitchen.orb(Vector3(0.05, 0.016, 0.03), ["#d9722a r0.5", "#e4e0bc r0.5", "#5a7a38 r0.7", "#c9ac78 r0.6"][i % 4], 8), Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.045 * sqrt(float(i)) + Vector3(0, 0.003, 0), _swirl).rotation.y = i
	_lid = pivot(STOCK + Vector3(0, 0.345, 0))
	part(RestKitchen.join([[RestKitchen.turned([0.206, 0, 0.208, 0.008, 0.18, 0.02, 0.08, 0.034, 0, 0.036], RestKitchen.COPPER, 30), Vector3.ZERO], [RestKitchen.bar([Vector3(-0.05, 0.034, 0), Vector3(-0.04, 0.065, 0), Vector3(0.04, 0.065, 0), Vector3(0.05, 0.034, 0)], 0.008, RestKitchen.BRASS), Vector3.ZERO]]), Vector3.ZERO, _lid)
	RestKitchen.steam(self, STOCK + Vector3(0.12, 0.36, 0), 0.04, 8, 0.2)
	_stock = handle("Lift the lid of the stock pot", Vector3(0.44, 0.42, 0.4), STOCK + Vector3(0, 0.21, 0), _use_stock)


func _use_stock(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var gift := Hands.has(self, "chopped")
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(_lid, "position", STOCK + Vector3(-0.22, 0.5, 0), 0.4)
	lift.parallel().tween_property(_lid, "rotation:z", 0.7, 0.4)
	sound("hotel_cloche", STOCK, -14.0, 0.6)
	if gift:
		Hands.of(player).discard()
		fed += 1
		sound("hotel_slosh", STOCK, -8.0)
		Captions.say(self, ["In they go. The pot has been on since 1900. It has opinions about carrots.", "In they go. Whatever went in first is still in there.", "In they go. The pot makes a small contented noise."][(fed - 1) % 3], 5.0)
	else:
		Captions.say(self, ["Veal, leek, patience. It has never been empty.", "It has never been off. They moved the pot here lit.", "You could float a cork on the smell."].pick_random())
	lift.parallel().tween_property(_swirl, "rotation:y", _swirl.rotation.y + 4.0, 2.4)
	lift.tween_property(_lid, "position", STOCK + Vector3(0, 0.345, 0), 0.4)
	lift.parallel().tween_property(_lid, "rotation:z", 0.0, 0.4)
	lift.tween_callback(func() -> void:
		sound("hotel_cloche", STOCK, -14.0, 0.5)
		_busy = false)


func _add_kettle() -> void:
	part(RestKitchen.kept("big_kettle", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.13, 0, 0.145, 0.015, 0.145, 0.08, 0.12, 0.15, 0.07, 0.185, 0.066, 0.192, 0.03, 0.205, 0, 0.207], RestKitchen.COPPER, 28), Vector3.ZERO], [RestKitchen.orb(Vector3(0.03, 0.03, 0.03), RestKitchen.BRASS), Vector3(0, 0.218, 0)],
			[RestKitchen.bar([Vector3(0.12, 0.07, 0), Vector3(0.18, 0.1, 0), Vector3(0.2, 0.17, 0), Vector3(0.235, 0.19, 0)], 0.015, RestKitchen.COPPER, 8), Vector3.ZERO], [RestKitchen.bar([Vector3(-0.1, 0.16, 0), Vector3(-0.09, 0.27, 0), Vector3(0, 0.31, 0), Vector3(0.09, 0.27, 0), Vector3(0.09, 0.16, 0)], 0.009, RestKitchen.IRON), Vector3.ZERO]])), KETTLE)
	_kettle_flame = part(RestKitchen.flames(), KETTLE - Vector3(0, 0.025, 0))
	_kettle_steam = RestKitchen.steam(self, KETTLE + Vector3(0.24, 0.21, 0), 0.02, 12, 0.35)
	_kettle_steam.emitting = false
	_knob = handle("", Vector3(0.36, 0.36, 0.34), KETTLE + Vector3(0, 0.16, 0), func(_player: Player) -> void:
		kettle_lit = not kettle_lit
		sound("hotel_gas_on" if kettle_lit else "click", KETTLE, -10.0)
		_show(false))


func _take_cloth(player: Player) -> void:
	var held := Held.new(&"cloth", "Kitchen cloth", Vector3(0.2, 0.05, 0.14))
	var cloth := MeshInstance3D.new()
	cloth.mesh = RestKitchen.join([[RestKitchen.block(Vector3(0.2, 0.022, 0.14), "rest_linen", 0.01), Vector3(0, 0.011, 0)], [RestKitchen.block(Vector3(0.19, 0.02, 0.132), "rest_linen", 0.009), Vector3(0.004, 0.032, 0)], [RestKitchen.block(Vector3(0.012, 0.046, 0.142), "#2a6166 r0.95"), Vector3(0.06, 0.021, 0)]])
	held.add_child(cloth)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.16, -0.27, -0.46))
	held.verb = "Wipe your hands"
	held.on_use = func(_by: Player) -> void:
		Sounds.play(held, "hotel_wipe", Vector3.ZERO, -16.0)
		Captions.say(held, ["Clean. The cloth is less so.", "Folded in thirds, over the shoulder. Now you look as if you know."].pick_random())
	sound("restaurant_kitchen_rub", Vector3(0.6, 0.8, 0.8), -16.0)
	Hands.of(player).take(held)


func _process(delta: float) -> void:
	if _hum != null and not _hum.playing:
		_hum.play()
	_kettle_heat = clampf(_kettle_heat + (delta / 14.0 if kettle_lit else -delta / 40.0), 0.0, 1.0)
	if _kettle_steam != null:
		_kettle_steam.emitting = _kettle_heat > 0.8
	if _swirl != null:
		_swirl.rotation.y += delta * 0.03
