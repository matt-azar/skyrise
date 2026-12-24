class_name PenthouseRange
extends PenthouseKitchenProp
## Four gas burners and an oven. The kettle starts on one burner and the pan on
## another. Dough in the oven turns into buns.

const TOP := 0.945
const BURNERS: Array[Vector3] = [Vector3(-0.42, TOP, -0.14), Vector3(-0.42, TOP, 0.15), Vector3(0.02, TOP, -0.14), Vector3(0.02, TOP, 0.15)]
const PAN := 3
const BOIL_SECONDS := 16.0
const BAKE_SECONDS := 25.0

var lit: Array[bool] = [false, false, false, false]
var kettle: Held
## Which burner the kettle stands on, or -1 while it is somewhere else.
var kettle_on := 0
## How long the egg has cooked, where 1 is just right. Below 0 there is no egg.
var egg := -1.0
var oven_lit := false
var oven_open := false
## 0 is dough and 1 is done.
var baked := 0.0
var buns := 6

var _flames: Array[MeshInstance3D] = []
var _knobs: Array[Interactable] = []
var _spots: Array[Interactable] = []
var _dials: Array[Node3D] = []
var _glow: OmniLight3D
var _hiss: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _sizzle: AudioStreamPlayer3D
var _steam: CPUParticles3D
var _smoke: CPUParticles3D
var _egg: Node3D
var _egg_parts: Array[MeshInstance3D] = []
var _door: Node3D
var _door_handle: Interactable
var _tray_handle: Interactable
var _buns: Array[MeshInstance3D] = []
var _dough: StandardMaterial3D
var _element: MeshInstance3D
var _oven_lamp: OmniLight3D
var _time := 0.0


func _ready() -> void:
	remember()
	for i: int in BURNERS.size():
		var flame := show_mesh(PenthouseLarder.cached("gas", _gas_ring), BURNERS[i] - Vector3(0, 0.021, 0))
		flame.hide()
		_flames.append(flame)
		_knobs.append(_add_knob(Vector3(-0.56 + i * 0.16, 0.865, 0.335), _turn_burner.bind(i)))
		_spots.append(handle("", Vector3(0.24, 0.1, 0.24), BURNERS[i] + Vector3(0, 0.05, 0), _use_spot.bind(i)))
	_knobs.append(_add_knob(Vector3(0.52, 0.865, 0.335), _turn_oven))
	_glow = lamp(Vector3(-0.2, 1.05, 0.1), Color("7da4ff"), 0.35, 1.8)
	_glow.hide()
	_hiss = loop("loop_penthouse_kitchen_gas", Vector3(-0.2, 1, 0), -16.0, 9.0)
	_whistle = loop("loop_penthouse_kitchen_whistle", BURNERS[0], -8.0, 30.0)
	_sizzle = loop("loop_sizzle", BURNERS[PAN], -14.0, 10.0)
	_steam = PenthouseLarder.steam(self, BURNERS[0])
	_smoke = PenthouseLarder.steam(self, BURNERS[PAN] + Vector3(0, 0.05, 0), Color(0.35, 0.33, 0.3, 0.25))
	_add_oven()
	_new_kettle(0.0, 0.0)
	set_process(false)
	keep_fresh()
	mind_visits()
	_refresh()


func capture() -> Variant:
	var here := kettle_on >= 0
	return {"lit": lit.duplicate(), "kettle": maxi(kettle_on, 0), "water": kettle.data.water if here else 0.0, "heat": kettle.data.heat if here else 0.0,
			"egg": egg, "oven": oven_lit, "open": oven_open, "baked": baked, "buns": buns}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	for i: int in 4:
		lit[i] = bool(was.lit[i])
	kettle_on = int(was.kettle)
	_new_kettle(float(was.water), float(was.heat))
	egg = float(was.egg)
	oven_lit = bool(was.oven)
	baked = float(was.baked)
	buns = int(was.buns)
	oven_open = bool(was.open)
	_door.rotation.x = 1.45 if oven_open else 0.0
	_show_all()


func _add_knob(at: Vector3, action: Callable) -> Interactable:
	var dial := pivot(at)
	show_mesh(PenthouseLarder.cached("knob", func() -> Mesh:
		return PenthouseLarder.gather([
			[PenthouseLarder.disc(0.027, 0.012, "pent_brass"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0, 0.006))],
			[PenthouseLarder.disc(0.02, 0.026, "#e8dfc8 r0.3"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0, 0.02))],
			[Blocks.box_mesh(Vector3(0.005, 0.03, 0.012), "pent_brass"), Vector3(0, 0, 0.034)]])), Vector3.ZERO, dial)
	_dials.append(dial)
	return handle("", Vector3(0.1, 0.09, 0.08), at + Vector3(0, 0, 0.03), action)


static func _gas_ring() -> Mesh:
	var parts: Array = []
	for i: int in 14:
		var angle := TAU * i / 14.0
		parts.append([PenthouseLarder.turned([Vector2(0, 0), Vector2(0.007, 0.006), Vector2(0.005, 0.018), Vector2(0, 0.036)], "#3a76ff r1 g2.6 a0.75", 6),
				Transform3D(Basis(Vector3(-sin(angle), 0, cos(angle)), -0.5), Vector3(cos(angle) * 0.062, 0, sin(angle) * 0.062))])
	return PenthouseLarder.gather(parts)


## A brass kettle with a tall handle and a whistle in its spout.
static func kettle_mesh() -> Mesh:
	return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.088, 0), Vector2(0.098, 0.008), Vector2(0.1, 0.03), Vector2(0.092, 0.07), Vector2(0.074, 0.105), Vector2(0.05, 0.126), Vector2(0.045, 0.128), Vector2(0.045, 0.134), Vector2(0.03, 0.142), Vector2(0, 0.146)], PenthouseLarder.BRASS, 32), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0.1006, 0.028), Vector2(0.1015, 0.031), Vector2(0.1, 0.034)], "#6c4a24 r0.35 m0.9", 32), Vector3.ZERO],
		[PenthouseLarder.orb(Vector3(0.026, 0.024, 0.026), "#2a1a10 r0.35", 14), Vector3(0, 0.158, 0)],
		[PenthouseLarder.bent([Vector3(0.08, 0.05, 0), Vector3(0.112, 0.064, 0), Vector3(0.128, 0.094, 0), Vector3(0.14, 0.12, 0)], 0.0125, PenthouseLarder.BRASS, 12), Vector3.ZERO],
		[PenthouseLarder.disc(0.0155, 0.012, "#6c4a24 r0.35 m0.9"), PenthouseLarder.tilted(Vector3(0, 0, -0.42), Vector3(0.143, 0.125, 0))],
		[PenthouseLarder.bent([Vector3(-0.066, 0.108, 0), Vector3(-0.078, 0.16, 0), Vector3(-0.06, 0.212, 0)], 0.0045, PenthouseLarder.BRASS), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0.066, 0.108, 0), Vector3(0.078, 0.16, 0), Vector3(0.06, 0.212, 0)], 0.0045, PenthouseLarder.BRASS), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(-0.07, 0.212, 0), Vector3(-0.03, 0.22, 0), Vector3(0.03, 0.22, 0), Vector3(0.07, 0.212, 0)], 0.0105, "#2a1a10 r0.35", 12), Vector3.ZERO]])


func _new_kettle(water: float, heat: float) -> void:
	if kettle != null and is_instance_valid(kettle) and kettle.get_parent() == self:
		kettle.free()
	kettle = Held.new(&"kettle", "Kettle", Vector3(0.2, 0.22, 0.2))
	kettle.data = {"water": water, "heat": heat}
	kettle.pose = Transform3D(Basis(Vector3.UP, 0.9), Vector3(0.22, -0.4, -0.55))
	kettle.mass = 1.0
	PenthouseLarder.show_mesh(PenthouseLarder.cached("kettle", kettle_mesh), Vector3.ZERO, kettle)
	_stand_kettle()


func _stand_kettle() -> void:
	add_child(kettle)
	kettle.transform = Transform3D(Basis(Vector3.UP, -0.5 + kettle_on * 0.3), BURNERS[kettle_on])
	_steam.position = BURNERS[kettle_on] + kettle.basis * Vector3(0.15, 0.14, 0)
	_whistle.position = BURNERS[kettle_on]


func _refresh() -> void:
	var held := Hands.carried(self)
	var carries_kettle := held != null and held.id == &"kettle" and kettle_on < 0
	for i: int in 4:
		_knobs[i].prompt = "Turn off the burner" if lit[i] else "Light the burner"
		var words := ""
		if i == kettle_on:
			words = "Take the kettle"
		elif i == PAN:
			if egg >= 0.0:
				words = "Lift out the egg"
			elif held != null and held.id == &"egg":
				words = "Crack the egg"
			else:
				words = "Look in the pan"
		elif carries_kettle:
			words = "Put the kettle on"
		_spots[i].prompt = words
		_spots[i].enabled = not words.is_empty()
	_knobs[4].prompt = "Turn off the oven" if oven_lit else "Light the oven"
	_door_handle.prompt = "Close the oven" if oven_open else "Open the oven"
	_tray_handle.enabled = oven_open and buns > 0
	_tray_handle.prompt = "Take a bun" if baked >= 0.8 else "Look at the dough"


func _use_spot(player: Player, which: int) -> void:
	if which == kettle_on:
		remove_child(kettle)
		kettle_on = -1
		_whistle.stop()
		_steam.emitting = false
		sound("penthouse_kitchen_pot", BURNERS[which], -14.0, 1.1)
		Hands.of(player).take(kettle)
	elif which == PAN:
		_use_pan(player)
	elif Hands.has(self, "kettle"):
		kettle = Hands.of(player).give()
		kettle_on = which
		_stand_kettle()
		Blocks.light_from_probes(kettle)
		sound("penthouse_kitchen_pot", BURNERS[which], -10.0)
		if float(kettle.data.water) <= 0.0:
			Captions.say(self, "It is empty.")
	_wake()
	_refresh()


func _use_pan(player: Player) -> void:
	var held := Hands.of(player).item
	if egg >= 0.0:
		if egg < 0.35:
			Captions.say(self, "The egg needs another minute." if lit[PAN] else "The burner is not lit.")
			return
		Hands.of(player).take(PenthouseLarder.fried_egg(egg))
		egg = -1.0
		sound("penthouse_kitchen_china", BURNERS[PAN], -12.0)
		_show_egg()
	elif held != null and held.id == &"egg":
		Hands.of(player).discard()
		egg = 0.0
		sound("crack", BURNERS[PAN], -10.0, 1.5)
		sound("splat", BURNERS[PAN], -14.0, 1.2)
		_show_egg()
	else:
		Captions.say(self, "The pan is buttered. The eggs are on the counter.")


func _turn_burner(_player: Player, which: int) -> void:
	lit[which] = not lit[which]
	sound("penthouse_kitchen_ignite" if lit[which] else "click", BURNERS[which], -10.0, randf_range(0.95, 1.05))
	_show_all()


func _turn_oven(_player: Player) -> void:
	oven_lit = not oven_lit
	sound("penthouse_kitchen_ignite" if oven_lit else "click", Vector3(0, 0.4, 0.2), -12.0, 0.8)
	_show_all()


func _show_all() -> void:
	for i: int in 4:
		_flames[i].visible = lit[i]
		create_tween().tween_property(_dials[i], "rotation:z", -1.6 if lit[i] else 0.0, 0.15)
	create_tween().tween_property(_dials[4], "rotation:z", -1.6 if oven_lit else 0.0, 0.15)
	_glow.visible = lit.has(true)
	_oven_lamp.visible = oven_lit and oven_open
	_element.visible = oven_lit
	_show_egg()
	_show_buns()
	_wake()
	_refresh()


func _wake() -> void:
	var busy := lit.has(true) or oven_lit
	set_process(busy)
	if lit.has(true) != _hiss.playing and is_inside_tree():
		if _hiss.playing:
			_hiss.stop()
		else:
			_hiss.play()
	if not busy:
		_settle()


## Everything a cold stove does not do.
func _settle() -> void:
	_whistle.stop()
	_sizzle.stop()
	_steam.emitting = false
	_smoke.emitting = false


func _process(delta: float) -> void:
	_time += delta
	for i: int in 4:
		if lit[i]:
			_flames[i].scale = Vector3(1, 1.0 + 0.16 * sin(_time * 23.0 + i * 2.0) * sin(_time * 9.0 + i), 1)
	_heat_kettle(delta)
	_cook_egg(delta)
	if oven_lit and buns > 0 and baked < 2.0:
		baked += delta / BAKE_SECONDS * (0.4 if oven_open else 1.0)
		_show_buns()


func _heat_kettle(delta: float) -> void:
	var whistles := false
	if kettle_on >= 0:
		var water := float(kettle.data.water)
		var heat := float(kettle.data.heat)
		if lit[kettle_on]:
			heat = minf(heat + delta / (BOIL_SECONDS * (0.35 + 0.65 * water)), 1.0)
			if heat >= 1.0 and water > 0.0:
				water = maxf(water - delta * 0.004, 0.0)
				whistles = water > 0.0
				if water <= 0.0:
					Captions.say(self, "The kettle has boiled dry.")
		else:
			heat = maxf(heat - delta * 0.01, 0.0)
		kettle.data["water"] = water
		kettle.data["heat"] = heat
		_steam.emitting = water > 0.0 and heat > 0.75
	if whistles and not _whistle.playing:
		_whistle.play()
	elif not whistles and _whistle.playing:
		_whistle.stop()


func _cook_egg(delta: float) -> void:
	var cooking := egg >= 0.0 and lit[PAN]
	if cooking:
		egg = minf(egg + delta / 14.0, 3.0)
		for piece: MeshInstance3D in _egg_parts:
			PenthouseLarder.color_egg(piece, egg)
	_smoke.emitting = cooking and egg > 1.8
	if cooking and not _sizzle.playing:
		_sizzle.play()
	elif not cooking and _sizzle.playing:
		_sizzle.stop()


func _show_egg() -> void:
	if egg < 0.0:
		if _egg != null:
			_egg.queue_free()
			_egg = null
			_egg_parts.clear()
		return
	if _egg == null:
		_egg = pivot(BURNERS[PAN] + Vector3(0.006, 0.0075, 0.0))
		_egg_parts = PenthouseLarder.egg_in_pan(_egg)
	for piece: MeshInstance3D in _egg_parts:
		PenthouseLarder.color_egg(piece, egg)


func _add_oven() -> void:
	_door = pivot(Vector3(-0.2, 0.2, 0.312))
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.94, 0.54, 0.03), 0.01, "#efe6cf r0.2"), Vector3(0, 0.27, 0.015)],
		[PenthouseLarder.slab(Vector3(0.7, 0.3, 0.014), 0.006, "#efe6cf r0.2"), Vector3(0, 0.23, 0.032)],
		[PenthouseLarder.slab(Vector3(0.6, 0.014, 0.014), 0.006, "pent_brass"), Vector3(0, 0.47, 0.068)],
		[PenthouseLarder.slab(Vector3(0.02, 0.02, 0.05), 0.005, "pent_brass"), Vector3(-0.27, 0.47, 0.045)],
		[PenthouseLarder.slab(Vector3(0.02, 0.02, 0.05), 0.005, "pent_brass"), Vector3(0.27, 0.47, 0.045)],
		[Blocks.box_mesh(Vector3(0.7, 0.004, 0.003), "pent_brass"), Vector3(0, 0.4, 0.03)],
		[Shapes.prism(PenthouseTable.fan(0.075), 0.006, Blocks.material("pent_brass")), Vector3(0, 0.19, 0.041)]]), Vector3.ZERO, _door)
	_door_handle = handle("Open the oven", Vector3(0.94, 0.54, 0.09), Vector3(0, 0.27, 0.05), func(_player: Player) -> void:
		oven_open = not oven_open
		sound("door_open" if oven_open else "door_close", Vector3(-0.2, 0.4, 0.3), -12.0, 0.8)
		create_tween().tween_property(_door, "rotation:x", 1.45 if oven_open else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		_oven_lamp.visible = oven_lit and oven_open
		_refresh(), _door)
	_element = tube([Vector3(-0.55, 0.23, -0.1), Vector3(0.15, 0.23, -0.1), Vector3(0.15, 0.23, 0.1), Vector3(-0.55, 0.23, 0.1)], 0.007, "#ff5a18 r1 g2.5")
	_element.hide()
	_oven_lamp = lamp(Vector3(-0.2, 0.5, 0.15), Color("ff9040"), 0.8, 1.3)
	_oven_lamp.hide()
	var tray := pivot(Vector3(-0.2, 0.4, 0.05))
	show_mesh(PenthouseLarder.cached("oven_tray", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.62, 0.006, 0.36), 0.002, "#4a4a4c r0.45 m0.7"), Vector3.ZERO],
		[PenthouseLarder.slab(Vector3(0.62, 0.02, 0.008), 0.003, "#4a4a4c r0.45 m0.7"), Vector3(0, 0.008, 0.18)]])), Vector3.ZERO, tray)
	_dough = StandardMaterial3D.new()
	_dough.roughness = 0.6
	for i: int in 6:
		var bun := show_mesh(PenthouseLarder.cached("dough", func() -> Mesh: return PenthouseLarder.turned([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.038, 0.01), Vector2(0.036, 0.024), Vector2(0.024, 0.037), Vector2(0, 0.043)], "#e8d6a8 r0.6")), Vector3((i % 3 - 1) * 0.18, 0.004, (i / 3 - 0.5) * 0.16), tray)
		bun.material_override = _dough
		_buns.append(bun)
	_tray_handle = handle("Take a bun", Vector3(0.6, 0.09, 0.34), Vector3(0, 0.03, 0), func(player: Player) -> void:
		if baked < 0.8:
			Captions.say(self, "Six rounds of dough, set out to rise." if not oven_lit else "The buns are rising. They need a little longer.")
			return
		buns -= 1
		Hands.of(player).take(PenthouseLarder.bun(baked))
		_show_buns()
		_refresh(), tray)
	_show_buns()


func _show_buns() -> void:
	_dough.albedo_color = Color("e8d6a8").lerp(Color("c07c34"), clampf(baked, 0.0, 1.0)).lerp(Color("1c100a"), clampf(baked - 1.1, 0.0, 1.0))
	for i: int in 6:
		_buns[i].visible = i < buns
		_buns[i].scale = Vector3.ONE * (0.75 + 0.35 * clampf(baked * 1.4, 0.0, 1.0))


## Somebody sets out more dough once the tray is empty, and turns off what was
## left burning.
func _left_alone() -> void:
	if buns <= 0 or baked >= 1.9:
		buns = 6
		baked = 0.0
	if kettle_on < 0 and Hands.carried(self) != kettle and (not is_instance_valid(kettle) or not kettle.is_inside_tree()):
		kettle_on = 0
		_new_kettle(0.0, 0.0)
	if kettle_on >= 0 and float(kettle.data.water) <= 0.0:
		lit[kettle_on] = false
	_show_all()
